#!/usr/bin/env python3
"""Run the explicit porting command with a verified Chiasmus toolchain."""

from __future__ import annotations

import os
from pathlib import Path
import subprocess
import sys

from resolve_toolchain import PORTING_CAPABILITY, ResolutionError, host_platform, platform_details


def main() -> int:
    try:
        platform = host_platform()
        _, _, executable = platform_details(platform)
        resolver = Path(__file__).resolve().with_name("resolve_toolchain.py")
        resolved = subprocess.run(
            [sys.executable, str(resolver), "--platform", platform, "--require-capability", PORTING_CAPABILITY],
            stdout=subprocess.PIPE,
            text=True,
            check=False,
        )
        if resolved.returncode:
            return resolved.returncode
        binary = Path(resolved.stdout.rstrip("\n")) / f"chiasmus-porting{executable}"
        command = [str(binary), *sys.argv[1:]]
        if os.name == "nt":
            return subprocess.run(command, check=False).returncode
        os.execv(binary, command)
    except (ResolutionError, OSError) as error:
        print(f"Chiasmus porting workflow: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
