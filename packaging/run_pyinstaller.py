from __future__ import annotations

import sys

from PyInstaller import __main__ as pyinstaller_main
from PyInstaller.utils.win32 import winutils


def _skip_locked_exe_metadata_update(*_args, **_kwargs) -> None:
    """Skip optional Windows PE metadata writes that can be blocked by AV."""


winutils.set_exe_build_timestamp = _skip_locked_exe_metadata_update
winutils.update_exe_pe_checksum = _skip_locked_exe_metadata_update


if __name__ == "__main__":
    sys.argv = ["pyinstaller", *sys.argv[1:]]
    pyinstaller_main.run()
