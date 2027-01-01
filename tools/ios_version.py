"""Pick a three-component build name and a short public release tag."""
import json
import re
import sys
from pathlib import Path


def next_version(base, releases, commit):
    floor = tuple(map(int, base.split(".")))
    latest = None
    for release in releases:
        if release["draft"] or release["prerelease"]:
            continue
        tag = release["tag_name"]
        match = re.fullmatch(r"v(\d+)\.(\d+)(?:\.(\d+))?", tag)
        if not match:
            continue
        version = tuple(map(int, match.groups("0")))
        if release.get("target_commitish") == commit and version >= floor:
            return version
        if latest is None or version > latest:
            latest = version
    if latest is None or latest < floor:
        return floor
    major, minor, patch = latest
    return major, minor, patch + 1


if __name__ == "__main__":
    base = re.search(r"^version: (\d+\.\d+\.\d+)", Path("pubspec.yaml").read_text(), re.M)[1]
    major, minor, patch = next_version(base, json.load(sys.stdin), sys.argv[1])
    print(f"version={major}.{minor}.{patch}")
    print(f"tag=v{major}.{minor}" + (f".{patch}" if patch else ""))
