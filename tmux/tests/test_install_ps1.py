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
        shutil.copyfile(ROOT / "tmux" / "tmux.cmd", self.bin / "tmux.cmd")
        helper = (ROOT / "tmux" / "tmux-launch.sh").read_text(encoding="utf-8")
        (self.bin / "tmux-launch.sh").write_bytes(helper.encode())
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
    def test_launcher_forwards_arguments_and_exit_code_without_leaking_environment(self):
        # Stand in for tmux.exe with a program that can print its child environment.
        launcher = self.target / ".tmux" / "bin"
        launcher.mkdir(parents=True)
        shutil.copyfile(self.bin / "tmux.cmd", launcher / "tmux.cmd")
        shutil.copyfile(self.bin / "tmux-launch.sh", launcher / "tmux-launch.sh")
        (self.target / "bin").mkdir()
        shutil.copyfile(os.environ["COMSPEC"], self.target / "bin" / "tmux.exe")
        self.env["PATH"] = str(launcher) + os.pathsep + self.env["PATH"]
        # The substitute is a native Windows program and needs literal /d /c flags.
        self.env["MSYS2_ARG_CONV_EXCL"] = "*"
        self.env["TERM"] = "dumb"
        result = self.run_powershell("-Command", r"""
            $originalPath = $env:PATH
            tmux /d /c set DOTFILES_TMUX_POWERSHELL
            tmux /d /c set TERM
            tmux /d /c echo "two words"
            tmux /d /c exit 27
            if ($LASTEXITCODE -ne 27 -or $env:TERM -ne 'dumb' -or $env:PATH -ne $originalPath) {
                throw 'Unexpected exit code or environment change'
            }
            exit 0
        """)
        self.assertIn(b"DOTFILES_TMUX_POWERSHELL=1", result.stdout)
        self.assertIn(b"TERM=xterm-256color", result.stdout)
        self.assertIn(b"two words", result.stdout)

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
