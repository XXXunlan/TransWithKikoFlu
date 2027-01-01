"""Package one unsigned Flutter build for two installation targets."""
import hashlib
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile

IDS = {
    "Standalone": "io.github.xxxunlan.transwithkikoflu",
    "Overwrite": "com.meteor.kikoeruflutter",
}
ROOT = "Payload/Runner.app/"
PLIST = ROOT + "Info.plist"


def check(condition, message):
    if not condition:
        raise ValueError(message)


def package(app, dest):
    source = plistlib.loads((app / "Info.plist").read_bytes())
    check(source["CFBundleIdentifier"] == IDS["Standalone"], "Unexpected source ID")
    check(source["CFBundleDisplayName"] == "TransWithKikoFlu", "Wrong app name")
    check(not (app / "embedded.mobileprovision").exists(), "Use --no-codesign")
    check(not (app / "_CodeSignature").exists(), "Use an unsigned Runner")
    dest.mkdir(parents=True, exist_ok=True)
    sums = []
    baseline = None
    with TemporaryDirectory() as work:
        copy = Path(work) / ROOT
        shutil.copytree(app, copy, symlinks=True)
        for variant, bundle_id in IDS.items():
            expected = dict(source, CFBundleIdentifier=bundle_id)
            (copy / "Info.plist").write_bytes(
                plistlib.dumps(expected, fmt=plistlib.FMT_BINARY, sort_keys=False)
            )
            ipa = dest.resolve() / f"TransWithKikoFlu-{variant}.ipa"
            ipa.unlink(missing_ok=True)
            subprocess.run(["zip", "-qry", str(ipa), "Payload"], cwd=work, check=True)
            with ZipFile(ipa) as archive:
                actual = plistlib.loads(archive.read(PLIST))
                check(actual == expected, f"Package metadata mismatch in {ipa.name}")
                exe = archive.getinfo(ROOT + source["CFBundleExecutable"])
                check((exe.external_attr >> 16) & 0o111, "Runner not executable")
                manifest = {
                    p.filename: (p.external_attr, hashlib.sha256(archive.read(p)).digest())
                    for p in archive.infolist() if p.filename != PLIST
                }
                if baseline is None:
                    baseline = manifest
                check(manifest == baseline, "Different payload outside Info.plist")
            sums.append(f"{hashlib.sha256(ipa.read_bytes()).hexdigest()}  {ipa.name}\n")
            print(ipa.name, bundle_id, source["CFBundleShortVersionString"], source["CFBundleVersion"])
    (dest / "SHA256SUMS.txt").write_text("".join(sums), encoding="utf-8")


if __name__ == "__main__":
    package(Path(sys.argv[1]), Path(sys.argv[2]))
