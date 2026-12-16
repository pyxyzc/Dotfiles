"""Offline Windows checks for tmux-install.ps1."""

import os
from pathlib import Path
import shutil
import subprocess
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tests"))
from installer_support import InstallerCase, ROOT

POWERSHELL = shutil.which("powershell.exe")


@unittest.skipUnless(os.name == "nt" and POWERSHELL, "Requires Windows PowerShell")
class TmuxPowerShellTests(InstallerCase):
    def setUp(self):
        super().setUp()
        # Keep PowerShell 7 modules from shadowing the Windows PowerShell cmdlets.
        self.env.pop("PSMODULEPATH", None)
        self.env["USERPROFILE"] = self.env["HOME"]
        self.target = self.work / "new home [test]"
        self.config = self.target / ".tmux.conf"
        self.script = self.bin / "tmux-install.ps1"
        shutil.copyfile(ROOT / "tmux" / self.script.name, self.script)
        shutil.copyfile(ROOT / "tmux" / "tmux.ps1", self.bin / "tmux.ps1")
        self.expected = (ROOT / "tmux" / ".tmux.conf").read_text(encoding="utf-8").encode()
        (self.bin / ".tmux.conf").write_bytes(self.expected.replace(b"\n", b"\r\n"))

    def run_powershell(self, *args, success=True):
        result = subprocess.run(
            [POWERSHELL, "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "RemoteSigned",
             *args],
            cwd=self.work, env=self.env, capture_output=True, timeout=30,
        )
        self.assertEqual(result.returncode == 0, success, result.stdout + result.stderr)
        return result

    def install(self, success=True):
        self.run_powershell("-File", self.script, "-ConfigOnly", "-TargetDir", self.target,
                            success=success)

    def test_config_only_creates_just_utf8_lf_config(self):
        self.install()
        self.assertEqual(list(self.target.iterdir()), [self.config])
        self.assertEqual(self.config.read_bytes(), self.expected)

    @unittest.skipUnless(shutil.which("git.exe"), "Requires Git for Windows")
    def test_full_install_retires_old_launchers_once(self):
        launcher = self.target / ".tmux" / "bin"
        launcher.mkdir(parents=True)
        for name in ("tmux.cmd", "tmux-launch.sh"):
            (launcher / name).write_bytes(b"old launcher")
        # Satisfy the offline installer's version check and skip all downloads.
        git_exec = subprocess.check_output(["git.exe", "--exec-path"], text=True).strip()
        (self.target / "bin").mkdir()
        shutil.copyfile(Path(git_exec).parents[2] / "usr/bin/grep.exe",
                        self.target / "bin/tmux.exe")
        (self.target / ".tmux/script.exe").touch()
        (self.bin / ".tmux.conf").write_bytes(b"set -g mouse on\n")
        for _ in range(2):
            self.run_powershell("-File", self.script, "-TargetDir", self.target)
        self.assertEqual((launcher / "tmux.ps1").read_bytes(), (self.bin / "tmux.ps1").read_bytes())
        for name in ("tmux.cmd", "tmux-launch.sh"):
            self.assertFalse((launcher / name).exists())
            backups = list(launcher.glob(name + ".bak.*"))
            self.assertEqual(len(backups), 1)
            self.assertEqual(backups[0].read_bytes(), b"old launcher")

    @unittest.skipUnless(shutil.which("git.exe"), "Requires Git for Windows")
    def test_launcher_forwards_arguments_and_exit_code_without_leaking_environment(self):
        launcher = self.target / ".tmux" / "bin"
        launcher.mkdir(parents=True)
        shutil.copyfile(self.bin / "tmux.ps1", launcher / "tmux.ps1")
        (self.target / "bin").mkdir()
        # Capture the exact arguments received by tmux, even without a UTF-8 locale.
        (self.target / "bin" / "tmux.exe").write_bytes(
            b'#!/usr/bin/bash\nprintf "%s\\n" "$DOTFILES_TMUX_POWERSHELL" "$TERM" "$@"\nexit 27\n'
        )
        self.env["PATH"] = str(launcher) + os.pathsep + self.env["PATH"]
        for name in ("LC_ALL", "LC_CTYPE", "LANG", "DOTFILES_TMUX_POWERSHELL"):
            self.env.pop(name, None)
        self.env["TERM"] = "dumb"
        result = self.run_powershell("-Command", r"""
            if ((Get-Command tmux).CommandType -ne 'ExternalScript') { throw 'Wrong launcher' }
            $originalPath, $originalHome = $env:PATH, $env:HOME
            tmux attach -t "two words" '#{session_name}' "it's" 'say "hi"' '' '$(echo oops)'
            if ($LASTEXITCODE -ne 27 -or $env:TERM -ne 'dumb' -or $env:PATH -ne $originalPath -or
                $env:HOME -ne $originalHome -or (Test-Path Env:DOTFILES_TMUX_POWERSHELL)) {
                throw 'Unexpected exit code or environment change'
            }
            exit 0
        """)
        self.assertEqual(result.stdout.splitlines(), [
            b"1", b"xterm-256color", b"-u", b"attach", b"-t", b"two words",
            b"#{session_name}", b"it's", b'say "hi"', b"", b"$(echo oops)",
        ])
        # Check the raw bytes so the console's output code page cannot mask data loss.
        (self.target / "bin" / "tmux.exe").write_bytes(b"#!/usr/bin/bash\nod -An -tx1\n")
        piped = self.run_powershell("-Command", "'中文' | tmux load-buffer -")
        self.assertEqual(bytes.fromhex(piped.stdout.decode()).rstrip(b"\r\n"), "中文".encode())

    def test_changed_config_backed_up_once_and_unchanged_config_untouched(self):
        self.target.mkdir()
        self.config.write_bytes(b"old config\r\n")
        self.install()
        self.assertEqual(self.config.read_bytes(), self.expected)
        os.utime(self.config, (1000000000, 1000000000))
        modified = self.config.stat().st_mtime_ns
        self.install()
        self.assertEqual(self.config.stat().st_mtime_ns, modified)
        backups = list(self.target.glob(".tmux.conf.bak.*"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_bytes(), b"old config\r\n")

    def test_rejects_target_file(self):
        self.target.write_bytes(b"keep")
        self.install(success=False)
        self.assertEqual(self.target.read_bytes(), b"keep")

    def test_rejects_config_directory(self):
        self.config.mkdir(parents=True)
        self.install(success=False)
        self.assertTrue(self.config.is_dir())
        self.assertEqual(list(self.config.iterdir()), [])

    def test_rejects_source_as_target(self):
        self.target = self.bin
        self.install(success=False)
        self.assertEqual((self.bin / ".tmux.conf").read_bytes(), self.expected.replace(b"\n", b"\r\n"))

    def test_corrupt_download_keeps_previous_config(self):
        # Supply only a fake Git layout and an invalid response, with no external commands.
        self.env["PATH"] = str(self.bin)
        (self.bin / "git.exe").touch()
        runtime = self.work / "usr" / "bin"
        runtime.mkdir(parents=True)
        for filename in ("bash.exe", "msys-2.0.dll", "msys-ncursesw6.dll", "msys-intl-8.dll"):
            (runtime / filename).touch()
        home = Path(self.env["HOME"])
        (home / ".tmux.conf").write_bytes(b"keep")
        result = self.run_powershell("-Command", r"""
            function git.exe {
                if ($args[0] -ne '--exec-path') { throw 'Unexpected Git operation' }
                $global:LASTEXITCODE = 0
                "$pwd/mingw64/libexec/git-core"
            }
            function Invoke-WebRequest {
                [pscustomobject]@{ RawContentStream = [IO.MemoryStream]::new() }
            }
            & .\bin\tmux-install.ps1
        """, success=False)
        self.assertIn(b"SHA256 mismatch", result.stderr)
        self.assertEqual((home / ".tmux.conf").read_bytes(), b"keep")
        self.assertEqual(list((home / "bin").iterdir()), [])
        self.assertFalse((home / ".tmux").exists())
