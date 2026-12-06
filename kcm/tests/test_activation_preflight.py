#!/usr/bin/env python3
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


SOURCE = Path(__file__).resolve().parents[2] / "installa.sh"


class ActivationPreflightTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        shutil.copy(SOURCE, self.root / "installa.sh")
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        self.bin_dir = bin_dir

        def mock(name, body):
            path = bin_dir / name
            path.write_text("#!/bin/bash\nset -eu\n" + body + "\n")
            path.chmod(0o755)

        mock("dpkg", 'echo "$TEST_ARCH"')
        mock("dpkg-query", 'echo installed')
        mock("loginctl", 'echo yes')
        mock("systemctl", 'exit 0')
        mock("id", 'echo "tester sudo"')
        mock("ldd", 'exit 0')
        mock(
            "sudo",
            '''if [[ $1 == -v ]]; then exit 0; fi
if [[ $1 == test && ( $2 == -e || $2 == -L ) ]]; then
    if [[ $2 == -L && $3 == "${TEST_SYMLINK_PATH:-}" ]]; then exit 0; fi
    [[ $2 == -e && $3 == "${TEST_EXISTING_PATH:-}" ]]
    exit
fi
echo "MOCK_INSTALL_REACHED"
exit 42''',
        )
        release = self.root / "target/release"
        release.mkdir(parents=True)
        for binary in ("libpam_sentinel.so", "sentinel-polkit-agent", "sentinel-helper-kde", "sentinel-broker"):
            (release / binary).touch()

    def run_installer(self, arch, existing="", symlink=""):
        env = os.environ.copy()
        env.update(
            PATH=f"{self.bin_dir}:{env['PATH']}",
            TEST_ARCH=arch,
            TEST_EXISTING_PATH=existing,
            TEST_SYMLINK_PATH=symlink,
            XDG_SESSION_TYPE="wayland",
            XDG_CURRENT_DESKTOP="KDE",
            XDG_SESSION_ID="test",
        )
        return subprocess.run(
            ["script", "-q", "-e", "-c", "bash installa.sh", "/dev/null"],
            cwd=self.root, env=env, input="CONFERMO\n", text=True,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, check=False,
        )

    def test_supported_architectures_reach_installer_without_host_changes(self):
        for arch in ("amd64", "arm64"):
            with self.subTest(arch=arch):
                result = self.run_installer(arch)
                self.assertEqual(result.returncode, 42, result.stdout)
                self.assertIn("MOCK_INSTALL_REACHED", result.stdout)

    def test_existing_architecture_specific_pam_module_is_not_overwritten(self):
        for arch, triplet in (("amd64", "x86_64-linux-gnu"), ("arm64", "aarch64-linux-gnu")):
            with self.subTest(arch=arch):
                path = f"/usr/lib/{triplet}/security/pam_sentinel.so"
                result = self.run_installer(arch, path)
                self.assertNotEqual(result.returncode, 0)
                self.assertIn(path, result.stdout)
                self.assertNotIn("MOCK_INSTALL_REACHED", result.stdout)

    def test_other_architectures_are_rejected(self):
        result = self.run_installer("i386")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Architettura non supportata", result.stdout)
        self.assertNotIn("MOCK_INSTALL_REACHED", result.stdout)

    def test_existing_pam_symlink_is_not_overwritten(self):
        path = "/usr/lib/aarch64-linux-gnu/security/pam_sentinel.so"
        result = self.run_installer("arm64", symlink=path)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(path, result.stdout)
        self.assertNotIn("MOCK_INSTALL_REACHED", result.stdout)


if __name__ == "__main__":
    unittest.main()
