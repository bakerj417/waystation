"""Streams rows out of a MySQL dump's `INSERT INTO ... VALUES (...),(...);` statements.

The dump is untrusted text: values are tokenized, never evaluated.
"""
import gzip
from pathlib import Path
from typing import Iterator

SqlValue = int | float | str | None


def _number(token: str) -> int | float:
    try:
        return int(token)
    except ValueError:
        return float(token)


def parse_values(text: str, start: int) -> Iterator[tuple[SqlValue, ...]]:
    """Yields each parenthesized tuple in `text` from `start` up to the closing ';'."""
    row: list[SqlValue] = []
    i, n = start, len(text)
    while i < n:
        ch = text[i]
        if ch == "(":
            row = []
            i += 1
        elif ch == "'":
            i += 1
            chunk = []
            while i < n and text[i] != "'":
                if text[i] == "\\" and i + 1 < n:
                    chunk.append({"n": "\n", "r": "\r", "t": "\t", "0": "\0"}.get(text[i + 1], text[i + 1]))
                    i += 2
                else:
                    chunk.append(text[i])
                    i += 1
            row.append("".join(chunk))
            i += 1
        elif ch in ",\n\r\t ":
            i += 1
        elif ch == ")":
            yield tuple(row)
            i += 1
        elif ch == ";":
            return
        else:
            j = i
            while j < n and text[j] not in ",)":
                j += 1
            token = text[i:j].strip()
            row.append(None if token.upper() == "NULL" else _number(token))
            i = j


def iter_rows(path: Path, tables: set[str]) -> Iterator[tuple[str, tuple[SqlValue, ...]]]:
    opener = gzip.open if path.suffix == ".gz" else open
    with opener(path, "rt", encoding="utf-8", errors="replace") as handle:
        for line in handle:
            if not line.startswith("INSERT INTO `"):
                continue
            table = line[len("INSERT INTO `"):line.index("`", len("INSERT INTO `"))]
            if table not in tables:
                continue
            values_at = line.index(" VALUES ") + len(" VALUES ")
            for row in parse_values(line, values_at):
                yield table, row
