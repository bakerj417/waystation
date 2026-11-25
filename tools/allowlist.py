"""Parses tools/api-allowlist.txt into its named sections."""
from pathlib import Path

DEFAULT_PATH = Path(__file__).resolve().parent / "api-allowlist.txt"


def read_sections(path: Path = DEFAULT_PATH) -> dict[str, list[str]]:
    sections: dict[str, list[str]] = {}
    current = None
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.split("#", 1)[0].strip()
        if not line:
            continue
        if line.startswith("[") and line.endswith("]"):
            current = line[1:-1]
            sections.setdefault(current, [])
        elif current is None:
            raise ValueError(f"{path}: symbol '{line}' appears before any [section]")
        elif line not in sections[current]:
            sections[current].append(line)
    return sections
