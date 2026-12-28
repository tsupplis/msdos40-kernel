"""Own a private scratch directory for one integration test or subcase."""
from contextlib import contextmanager
import os
from pathlib import Path
import shutil
import sys
import tempfile

if not __debug__:
    raise SystemExit("Integration tests require Python assertions enabled")


@contextmanager
def scratch(parent=None):
    """Keep failed guests under the runner's TEST_WORK or tests/work for direct runs."""
    if parent is None:
        parent = os.environ.get("TEST_WORK", Path(__file__).resolve().parents[1] / "work")
    parent = Path(parent).resolve()
    parent.mkdir(parents=True, exist_ok=True)
    folder = Path(tempfile.mkdtemp(dir=parent))
    try:
        yield str(folder)
    except BaseException as error:
        # Some successful probes exit immediately after the final check.
        if isinstance(error, SystemExit) and error.code in (None, 0):
            shutil.rmtree(folder)
        else:
            print(f"Test diagnostics in {folder}", file=sys.stderr)
            # Retain floppies, logs, serial output and configuration. Discard
            # large generated hard disks and padding without masking a failure.
            for path in folder.rglob("*"):
                try:
                    if path.suffix in (".img", ".bin") and path.stat().st_size > 4 * 1024 * 1024:
                        path.unlink()
                except OSError as exc:
                    print(f"Could not discard {path}: {exc}", file=sys.stderr)
        raise
    else:
        shutil.rmtree(folder)
