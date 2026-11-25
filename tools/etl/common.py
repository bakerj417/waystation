"""Shared paths, JSON I/O and geometry for the ETL."""
import json
import math
from pathlib import Path
from typing import Any

REPO = Path(__file__).resolve().parents[2]
DATA = REPO / "data"
RAW = DATA / "raw"
NORMALIZED = DATA / "normalized"
VALIDATION = DATA / "validation"
CURATED = DATA / "curated"
GENERATED_LUA = REPO / "src" / "Data"

WORLD_INSTANCES = {0: "Eastern Kingdoms", 1: "Kalimdor"}
BATTLEGROUND_MAPS = {30: "Alterac Valley", 489: "Warsong Gulch", 529: "Arathi Basin"}
PROFESSION_SKILL_LINES = [164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 393, 129]
TRAINER_REQUIRED_SKILL_LINES = [164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 393]


def read_json(path: Path) -> Any:
    return json.loads(path.read_text(encoding="utf-8"))


def write_json(path: Path, value: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    text = json.dumps(value, indent=1, ensure_ascii=False, sort_keys=True)
    path.write_text(text + "\n", encoding="utf-8", newline="\n")


def distance(ax: float, ay: float, bx: float, by: float) -> float:
    return math.hypot(ax - bx, ay - by)


class Grid:
    """Buckets points by (instance, cell) so radius queries stay cheap."""

    def __init__(self, cell: float = 100.0) -> None:
        self.cell = cell
        self.buckets: dict[tuple[int, int, int], list[Any]] = {}

    def _key(self, instance: int, x: float, y: float) -> tuple[int, int, int]:
        return instance, int(math.floor(x / self.cell)), int(math.floor(y / self.cell))

    def add(self, instance: int, x: float, y: float, item: Any) -> None:
        self.buckets.setdefault(self._key(instance, x, y), []).append((x, y, item))

    def near(self, instance: int, x: float, y: float, radius: float) -> list[tuple[float, Any]]:
        _, cx, cy = self._key(instance, x, y)
        reach = int(math.ceil(radius / self.cell))
        found = []
        for dx in range(-reach, reach + 1):
            for dy in range(-reach, reach + 1):
                for px, py, item in self.buckets.get((instance, cx + dx, cy + dy), []):
                    gap = distance(x, y, px, py)
                    if gap <= radius:
                        found.append((gap, item))
        found.sort(key=lambda pair: pair[0])
        return found
