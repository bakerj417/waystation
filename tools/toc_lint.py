"""Lints the addon TOC.

Usage: python3 -I tools/toc_lint.py Waystation.toc <interface> [--max-lines 200]
Checks: `## Interface:` equals the target, every listed file exists, every src/**/*.lua is listed,
and no hand-written Lua file under src/ or Locale/ exceeds the line limit (*.generated.lua exempt).
"""
import sys
from pathlib import Path

DEFAULT_MAX_LINES = 200


def listed_files(toc_lines: list[str]) -> list[str]:
    return [line.strip() for line in toc_lines if line.strip() and not line.startswith("#")]


def interface_of(toc_lines: list[str]) -> str | None:
    for line in toc_lines:
        if line.startswith("## Interface:"):
            return line.split(":", 1)[1].strip()
    return None


def lint(toc: Path, target: str, max_lines: int = DEFAULT_MAX_LINES) -> list[str]:
    root = toc.parent
    lines = toc.read_text(encoding="utf-8").splitlines()
    errors: list[str] = []

    interface = interface_of(lines)
    if interface != target:
        errors.append(f"## Interface is {interface!r}, expected {target!r}")

    listed = listed_files(lines)
    listed_normalized = {entry.replace("\\", "/") for entry in listed}
    for entry in listed:
        if not (root / entry.replace("\\", "/")).is_file():
            errors.append(f"listed file is missing: {entry}")

    for lua in sorted((root / "src").rglob("*.lua")):
        relative = lua.relative_to(root).as_posix()
        if relative not in listed_normalized:
            errors.append(f"not listed in TOC: {relative}")

    for folder in ("src", "Locale"):
        for lua in sorted((root / folder).rglob("*.lua")):
            if lua.name.endswith(".generated.lua"):
                continue
            count = len(lua.read_text(encoding="utf-8").splitlines())
            if count > max_lines:
                errors.append(f"{lua.relative_to(root).as_posix()} has {count} lines (limit {max_lines})")
    return errors


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        print(__doc__)
        return 2
    max_lines = int(argv[argv.index("--max-lines") + 1]) if "--max-lines" in argv else DEFAULT_MAX_LINES
    errors = lint(Path(argv[0]), argv[1], max_lines)
    for error in errors:
        print(f"toc_lint: {error}")
    if not errors:
        print("toc_lint: OK")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
