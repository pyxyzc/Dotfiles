"""Drive an actual client against the isolated installation made by smoke.sh."""
import fcntl
import os
from pathlib import Path
import pty
import select
import shutil
import struct
import subprocess
import sys
import termios
import time


def exercise(work):
    root = work / "projects"
    project = root / "demo #1"
    project.mkdir(parents=True)
    (project / "some file.c").write_text("one\ntwo\nthree\n")
    saved = work / "snapshots"
    base = ["tmux", "-S", str(work / "integration.sock")]
    env = dict(os.environ, SHELL=shutil.which("bash"), TERM="xterm-256color",
               TMUX_PROJECT_ROOTS=str(root), TMUX_RESURRECT_DIR=str(saved))
    master, slave = pty.openpty()
    fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack("HHHH", 36, 120, 0, 0))
    # A minimal container or SSH login may not advertise a UTF-8 locale.
    client = subprocess.Popen(base + ["new-session", "-s", "base", "-c", str(work)],
                              stdin=slave, stdout=slave, stderr=slave, env=dict(env, LC_ALL="C"))
    output = bytearray()

    def tm(*args):
        return subprocess.check_output(base + list(args), env=env, timeout=5,
                                       text=True, stderr=subprocess.PIPE).rstrip("\n")

    def send(keys):
        output.clear()
        os.write(master, keys)

    def wait(check, action):
        deadline = time.monotonic() + 10
        while time.monotonic() < deadline:
            if select.select([master], [], [], 0.05)[0]:
                output.extend(os.read(master, 65536))
            try:
                if check():
                    return
            except subprocess.CalledProcessError:
                pass
        raise AssertionError(f"{action} timed out. Terminal tail {output[-600:]!r}")

    def current(fmt):
        return tm("display-message", "-p", fmt)

    def popup(keys, prompt, choice):
        # Give tmux time to remove the previous overlay after the selection.
        time.sleep(0.2)
        send(keys)
        wait(lambda: prompt in output, "popup " + repr(prompt))
        send(choice[:-1])
        time.sleep(0.2)  # fzf filters the list asynchronously.
        os.write(master, choice[-1:])

    try:
        wait(lambda: "popup projects" in tm("list-keys", "-T", "root", "M-p"), "startup")
        assert tm("list-clients", "-F", "#{client_utf8}") == "1", "non-UTF-8 tmux client"
        # Capture what reaches the terminal. capture-pane still has the original
        # glyphs even when the client substitutes underscores on output.
        sample = "中文\U000f0902\ue795"
        tm("display-message", sample)
        wait(lambda: sample.encode("utf-8") in output, "Chinese text and Tokyo Night icons")
        tm("source-file", str(Path.home() / ".tmux.conf"))
        assert tm("show-options", "-gv", "@dotfiles-save-timer") == "1"
        popup(b"\x1bp", b"Project", b"demo\r")
        wait(lambda: tm("list-clients", "-F", "#{client_session}") != "base", "project")
        assert tm("list-windows", "-F", "#{window_name}").splitlines() == ["Code", "Build", "Debug"]
        assert current("#{pane_current_path}") == str(project)
        wait(lambda: current("#{pane_current_command}") == "vim", "Vim startup")
        pane = current("#{pane_id}")
        tm("send-keys", ":edit first.txt", "Enter", ":edit second.txt", "Enter")
        wait(lambda: "second.txt" in tm("capture-pane", "-p"), "Vim buffers")
        for key, name in [(b"o", "first.txt"), (b"i", "second.txt")]:
            send(b"\x1b" + key + b":echo 'active-' . expand('%:t')\r")
            wait(lambda: "active-" + name in tm("capture-pane", "-p"), "Alt buffer navigation")
        # A tmux resize can erase a transient :echo message before capture-pane.
        # Wait for Vim to finish its split before resizing the containing pane.
        tm("send-keys", ":vsplit", "Enter", ":wincmd h", "Enter",
           ":call writefile([string(winnr('$'))], '.split-ready')", "Enter")
        ready = project / ".split-ready"
        wait(lambda: ready.exists() and ready.read_text().strip() == "2", "Vim split")
        send(b"\x01|")
        wait(lambda: current("#{window_panes}") == "2", "horizontal split")
        assert current("#{pane_current_path}") == str(project)
        tm("select-pane", "-t", pane)
        send(b"\x0c:call writefile([string(winnr())], '.focus')\r")
        focus = project / ".focus"
        wait(lambda: focus.exists() and focus.read_text().strip() == "2", "Vim navigation")
        assert current("#{pane_id}") == pane
        for key, index in [(b"h", "1"), (b"l", "2")]:
            send(b"\x1b" + key + b":echo 'split-' . winnr()\r")
            wait(lambda: "split-" + index in tm("capture-pane", "-p"), "Alt inside Vim")
        send(b"\x0c")
        wait(lambda: current("#{pane_id}") != pane, "Vim to tmux")
        send(b"\x08")
        wait(lambda: current("#{pane_id}") == pane, "tmux to Vim")

        send(b"\x01-")
        wait(lambda: current("#{window_panes}") == "3", "vertical split")
        assert current("#{pane_current_path}") == str(project)
        height = int(current("#{pane_height}"))
        send(b"\x01K")
        wait(lambda: int(current("#{pane_height}")) == height + 5, "resize up")
        send(b"J")  # Repeatable key, no prefix needed.
        wait(lambda: int(current("#{pane_height}")) == height, "resize down")
        send(b"\x1bw")
        wait(lambda: b"Close pane" in output, "confirm close")
        send(b"y")
        wait(lambda: current("#{window_panes}") == "2", "only close active pane")
        tm("select-pane", "-t", pane)
        tm("send-keys", ":inoremap <buffer> <C-l> completeOK", "Enter")
        send(b"i\x0c")
        wait(lambda: "completeOK" in tm("capture-pane", "-pt", pane), "insert mode key")
        assert current("#{pane_id}") == pane
        tm("send-keys", "-t", pane, "Escape")
        tm("select-window", "-t", ":2")
        tm("send-keys", "echo 'some file.c:2:3: token42'", "Enter")
        wait(lambda: "\nsome file.c:2:3: token42" in tm("capture-pane", "-p"), "output")
        popup(b"\x01/", b"History", b"token42\r")
        wait(lambda: tm("show-buffer") == "some file.c:2:3: token42", "copy selection")
        popup(b"\x01/", b"History", b"token42\x05")
        wait(lambda: current("#{window_name}") == "Error", "open diagnostic")
        tm("send-keys", ":echo 'line' . line('.')", "Enter")
        wait(lambda: "line2" in tm("capture-pane", "-p"), "diagnostic line")

        send(b"\x1bt")
        wait(lambda: b"bash" in output or b"$ " in output or b"# " in output, "terminal")
        send(b"pwd > .popup-path; exit\r")
        marker = project / ".popup-path"
        wait(lambda: marker.exists() and marker.read_text().strip() == str(project), "popup cwd")
        popup(b"\x1bp", b"Project", b"base\r")
        wait(lambda: tm("list-clients", "-F", "#{client_session}") == "base", "switch back")
        assert len(tm("list-sessions").splitlines()) == 2
        send(b"\x01d")
        wait(lambda: (saved / "last").is_file(), "save on detach")
        snapshot = (saved / "last").read_text()
        assert str(root) in snapshot and ":Build\t" in snapshot
        print("tmux keyboard, popups, Vim, history and automatic snapshot passed.")
    finally:
        subprocess.run(base + ["kill-server"], env=env, stderr=subprocess.DEVNULL, timeout=5)
        client.wait(timeout=5)
        os.close(master)
        os.close(slave)


if __name__ == "__main__":
    exercise(Path(sys.argv[1]))
