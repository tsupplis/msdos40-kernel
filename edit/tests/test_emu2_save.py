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
        assert set(wd.iterdir()) == {wd / 'BASE.DAT', drive}, (mode, list(wd.iterdir()))
        assert (wd / 'BASE.DAT').read_bytes() == b'DEFAULT DRIVE'
        # The guest checks each recovery path. Check the entire drive here
        # without assuming how fs_create numbers the remaining siblings.
        files = {f.name.upper(): f.read_bytes() for f in drive.iterdir()}
        assert files.get('FS0000.TMP') == b'OCCUPIED', (mode, files)
        destination = [b'NEW', b'OLD', b'OLD', None][mode]
        assert files.get('BASE.DAT') == destination, (mode, files)
        # Success consumes the edit. Every failure preserves both versions.
        versions = [data for name, data in files.items() if name != 'FS0000.TMP']
        assert sorted(versions) == ([b'NEW', b'OLD'] if mode else [b'NEW']), (mode, files)
print('Replacement: success, rename failures, rollback failure and collision PASS')
