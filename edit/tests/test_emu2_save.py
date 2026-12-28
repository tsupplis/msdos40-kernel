"""Validate replacement and rollback on separate DOS drives."""
import os
from pathlib import Path
import subprocess
import sys

root = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(root.parent / "tests"))
from common.work import scratch

for mode in range(4):
    with scratch(root / "tests/work") as folder:
        wd = Path(folder)
        drive = wd / 'b'
        drive.mkdir()
        (wd / 'BASE.DAT').write_bytes(b'DEFAULT DRIVE')
        (drive / 'BASE.DAT').write_bytes(b'OLD')
        (drive / 'FS0000.TMP').write_bytes(b'OCCUPIED')
        env = dict(os.environ, EMU2_DRIVE_B=str(drive), EMU2_DRIVE_C=folder)
        p = subprocess.run([os.environ.get('EMU2', 'emu2'), str(root / 'tests/work/testsave.exe'), str(mode)],
                           cwd=wd, env=env, stdin=subprocess.DEVNULL,
                           capture_output=True, start_new_session=True, timeout=10)
        text = (p.stdout+p.stderr).decode('latin1')
        assert p.returncode == 0 and 'SAVE PASS' in text and 'FAIL:' not in text, text
        assert (wd / 'BASE.DAT').read_bytes() == b'DEFAULT DRIVE'
        assert (drive / 'FS0000.TMP').read_bytes() == b'OCCUPIED'
        contents = [f.read_bytes().rstrip(b'\0\x1a') for f in drive.iterdir()]
        if mode:
            assert b'OLD' in contents, (mode, contents)
        assert b'NEW' in contents, (mode, contents)
print('Replacement: success, rename failures, rollback failure and collision PASS')
