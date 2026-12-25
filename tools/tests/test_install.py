"""Exercise installers with small offline bundles, including both CPU layouts."""

import hashlib
import os
from pathlib import Path
import re
import subprocess
import sys
import tarfile
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
VERSIONS = dict(re.findall(r"^(\w+)=([\w.-]+)$",
                           (ROOT / "tools/versions.conf").read_text(), re.M))
OUTPUT = {
    "fd": "fd " + VERSIONS["fd"],
    "rg": "ripgrep " + VERSIONS["rg"] + " (rev abc)",
    "gawk": "GNU Awk " + VERSIONS["gawk"],
    "fzf": VERSIONS["fzf"] + " (abc)",
    "lazygit": "build source=binaryRelease, version=" + VERSIONS["lazygit"] + ", os=linux",
    "bat": "bat " + VERSIONS["bat"],
    "jq": "jq-" + VERSIONS["jq"],
    "delta": "delta " + VERSIONS["delta"],
    "bash": "GNU bash, version " + VERSIONS["bash"] + ".0(1)-release",
    "vim": "VIM - Vi IMproved {} (test)\nIncluded patches: 1-{}\nTest".format(
        *VERSIONS["vim"].rsplit(".", 1)),
    "tmux": "tmux " + VERSIONS["tmux"],
}


def executable(path, body):
    path.write_text("#!/bin/sh\n" + body + "\n")
    path.chmod(0o755)


@unittest.skipUnless(sys.platform.startswith("linux"), "Linux installer")
class ToolsInstallTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="dotfiles tools ")
        self.addCleanup(temp.cleanup)
        self.work = Path(temp.name)
        self.dest = self.work / "shared bin"
        self.dest.mkdir()
        self.shims = self.work / "shims"
        self.shims.mkdir()
        self.log = self.work / "requests"
        self.env = dict(os.environ, HOME=str(self.work), MACHINE="x86_64",
                        PATH=f"{self.shims}:/usr/bin:/bin", LOG=str(self.log))
        executable(self.shims / "uname",
                   'if [ "$1" = -s ]; then echo Linux; else echo "$MACHINE"; fi')
        for command in ("curl", "wget", "sudo", "apt", "apt-get"):
            executable(self.shims / command, 'echo "$0" >> "$LOG"; exit 1')

    def bundle(self, arch="x86_64", wrong=None, incomplete=False):
        asset = self.work / f"tools-linux-{arch}.tar.gz"
        with tarfile.open(asset, "w:gz") as archive:
            for name, version in OUTPUT.items():
                if arch == "arm64" and name == "delta":
                    continue
                path = self.work / name
                flag = "-V" if name == "tmux" else "--version"
                executable(path, "exit 1" if name == wrong else
                           f'''[ "$1" = "{flag}" ] || exit 2
echo '{version}' ''')
                archive.add(path, "bin/" + name)
            runtime = f"bin/.dotfiles-{VERSIONS['release']}-{arch}"
            for name in ["vim", "tmux", "runtime/doc/tags", "runtime/syntax/vim.vim",
                         "terminfo/s/screen-256color", "terminfo/x/xterm-256color",
                         "plugins/tpm/tpm", "plugins/tmux-sensible/sensible.tmux",
                         "plugins/tmux-resurrect/resurrect.tmux",
                         "plugins/tokyo-night-tmux/tokyo-night.tmux"]:
                if incomplete and name == "runtime/doc/tags":
                    continue
                archive.add(self.work / "vim", runtime + "/" + name)
        digest = hashlib.sha256(asset.read_bytes()).hexdigest()
        (self.work / "SHA256SUMS").write_text(f"{digest}  {asset.name}\n")
        return asset

    def install(self, *options, success=True):
        result = subprocess.run(
            ["bash", str(ROOT / "install.sh"), "--bin-dir", self.dest, *options],
            cwd=self.work, env=self.env, capture_output=True, text=True, timeout=15)
        self.assertEqual(result.returncode == 0, success, result.stderr + result.stdout)
        self.assertFalse(list(self.dest.glob(".tools.*")))
        return result

    def test_offline_reuse_and_backups(self):
        self.bundle()
        old = self.dest / "rg"
        executable(old, "echo old")
        self.install("--offline", self.work)
        self.assertEqual(set(OUTPUT), {p.name for p in self.dest.iterdir() if p.is_file()})
        self.assertIn("echo old", next(self.dest.glob(".tools-backup.*/rg")).read_text())
        before = {p: p.stat().st_ino for p in self.dest.iterdir()}
        self.install()
        self.assertEqual(before, {p: p.stat().st_ino for p in self.dest.iterdir()})
        self.assertFalse(self.log.exists())

    def test_untrusted_or_incomplete_bundle_never_replaces_existing_tools(self):
        old = self.dest / "fd"
        old.write_text("old")
        asset = self.bundle()
        manifest = self.work / "SHA256SUMS"
        valid = manifest.read_text()
        for bad in ("", valid + valid, valid.replace(asset.name, "other.tar.gz"),
                    "0" * 64 + "  " + asset.name + "\n"):
            manifest.write_text(bad)
            self.install("--offline", self.work, success=False)
        manifest.unlink()
        self.install("--offline", self.work, success=False)
        self.bundle(wrong="gawk")
        self.install("--offline", self.work, success=False)
        self.bundle(incomplete=True)
        self.install("--offline", self.work, success=False)
        self.assertEqual(old.read_text(), "old")
        self.assertEqual(list(self.dest.iterdir()), [old])
        self.assertFalse(self.log.exists())

    def test_runtime_repair(self):
        self.bundle()
        self.install("--offline", self.work)
        tags = next(self.dest.glob(".dotfiles-*/runtime/doc/tags"))
        tags.unlink()
        self.install("--offline", self.work)
        self.assertTrue(tags.exists())
        self.assertFalse(self.log.exists())

    def test_arm64_and_unsupported_machine(self):
        self.env["MACHINE"] = "aarch64"
        self.bundle("arm64")
        self.install("--offline", self.work)
        self.assertTrue((self.dest / "gawk").exists())
        self.assertFalse((self.dest / "delta").exists())
        self.env["MACHINE"] = "mips"
        self.install(success=False)
        self.assertFalse(self.log.exists())

    def test_download_uses_pinned_release_and_checks_hash(self):
        asset = self.bundle()
        executable(self.shims / "curl", r'''
[ "$1" = -q ] || exit 10
while [ "$1" != -o ]; do shift; done
echo "$3" >> "$LOG"
cp "$HOME/${3##*/}" "$2"
''')
        asset.write_bytes(b"corrupt")
        self.assertIn("SHA-256", self.install(success=False).stderr)
        self.assertEqual(list(self.dest.iterdir()), [])
        self.bundle()
        self.install()
        base = "https://github.com/pyxyzc/Dotfiles/releases/download/" + VERSIONS["release"]
        self.assertEqual(self.log.read_text().splitlines(),
                         [base + "/SHA256SUMS", base + "/" + asset.name] * 2)
