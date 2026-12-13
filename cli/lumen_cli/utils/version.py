import shutil
import subprocess
import sys
from pathlib import Path

PKGS = ("lumen-cli", "quickshell")
INDENT = "    "


def _header(text: str, suffix: str = "") -> None:
    suffix = f" {suffix}" if suffix else ""
    if sys.stdout.isatty():
        print(f"\033[1;36m{text}\033[0m{suffix}")
    else:
        print(f"{text}{suffix}")


def _rows(pairs: list[tuple[str, str]]) -> None:
    width = max((len(key) for key, _ in pairs), default=0)
    dim = sys.stdout.isatty()
    for key, value in pairs:
        if dim:
            value = f"\033[2m{value}\033[0m"
        print(f"{INDENT}{key.ljust(width)}  {value}")


def print_version() -> None:
    _header("CLI:")
    _rows([("Lumen", "installed")])

    print()
    try:
        shell_ver = subprocess.check_output(["/usr/lib/lumen/version", "-s"], text=True).strip()
        _header("Shell:")
        print(f"{INDENT}{shell_ver}")
    except (FileNotFoundError, subprocess.CalledProcessError):
        _header("Shell:", "version helper not available")

    print()
    if shutil.which("qs"):
        qs_ver = subprocess.check_output(["qs", "--version"], text=True).strip()
        _header("Quickshell:")
        print(f"{INDENT}{qs_ver}")
    else:
        _header("Quickshell:", "not installed")
