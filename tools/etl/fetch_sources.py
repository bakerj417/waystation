"""Downloads every ETL input pinned in data/sources.lock.json, each into its own folder.

Usage: python3 -I tools/etl/fetch_sources.py <sources-root>
Layout: <root>/pfquest (git checkout), <root>/classic-db/<file>.sql.gz, <root>/wago/<build>/<Table>.csv.
Nothing downloaded is ever executed; the ETL scripts only parse it as text.
"""
import json
import subprocess
import sys
import urllib.request
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
LOCK = REPO / "data" / "sources.lock.json"
USER_AGENT = "waystation-etl"


def download(url: str, target: Path) -> None:
    if target.exists() and target.stat().st_size > 0:
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=120) as response:
        target.write_bytes(response.read())
    print(f"downloaded {url} -> {target}")


def git(*args: str, cwd: Path) -> str:
    return subprocess.run(["git", *args], cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()


def checkout(repo_url: str, commit: str, target: Path) -> None:
    if (target / ".git").exists() and git("rev-parse", "HEAD", cwd=target) == commit:
        return
    target.mkdir(parents=True, exist_ok=True)
    git("init", "-q", cwd=target)
    git("fetch", "-q", "--depth", "1", repo_url, commit, cwd=target)
    git("checkout", "-q", "FETCH_HEAD", cwd=target)
    print(f"checked out {repo_url}@{commit[:7]} -> {target}")


def fetch_all(root: Path, lock: dict) -> None:
    checkout(lock["pfquest"]["repo"], lock["pfquest"]["commit"], root / "pfquest")

    db = lock["classicDb"]
    raw = db["repo"].replace("https://github.com/", "https://raw.githubusercontent.com/")
    download(f"{raw}/{db['commit']}/{db['file']}", root / "classic-db" / Path(db["file"]).name)

    wago = lock["wago"]
    for table in wago["tables"]:
        url = f"https://wago.tools/db2/{table}/csv?build={wago['build']}"
        download(url, root / "wago" / wago["build"] / f"{table}.csv")


def main(argv: list[str]) -> int:
    if not argv:
        print(__doc__)
        return 2
    fetch_all(Path(argv[0]).expanduser().resolve(), json.loads(LOCK.read_text(encoding="utf-8")))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
