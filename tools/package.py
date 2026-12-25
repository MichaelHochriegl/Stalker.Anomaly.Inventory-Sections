"""Check the mod, build a tagged release, or advance the local alpha build."""
import argparse
import hashlib
from io import BytesIO
from pathlib import Path
import re
import subprocess
import xml.etree.ElementTree as ET
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT.parent / "10_Artifacts"
PREFIX = "Inventory-Sections-v1.0.0-alpha."
MAIN = "gamedata/scripts/inventory_sections.script"
VERSION = re.compile(rb'^local VERSION = "([^"]+)"\r?$', re.MULTILINE)
RUNTIME = {
    MAIN,
    "gamedata/scripts/inventory_sections_controls.script",
    "gamedata/scripts/inventory_sections_layout.script",
    "gamedata/scripts/inventory_sections_mcm.script",
    "gamedata/scripts/inventory_sections_rules.script",
    "gamedata/configs/text/eng/st_inventory_sections.xml",
    "gamedata/configs/ui/inventory_sections.xml",
}


def sources():
    found = {p.relative_to(ROOT).as_posix() for p in (ROOT / "gamedata").rglob("*")
             if p.is_file() and p.suffix.lower() in {".ltx", ".script", ".xml", ".dds"}}
    if found != RUNTIME:
        raise ValueError(f"Missing files: {sorted(RUNTIME - found)}, "
                         f"unexpected files: {sorted(found - RUNTIME)}")
    files = {name: (ROOT / name).read_bytes() for name in ["README.md", "LICENSE", *sorted(RUNTIME)]}
    if not files["LICENSE"].startswith(b"Inventory Sections License 1.0"):
        raise ValueError("Expected Inventory Sections License 1.0 in LICENSE")
    return files


def next_alpha(current):
    match = re.fullmatch(r"1\.0\.0-alpha\.(\d+)", current)
    if not match:
        raise ValueError("Local numbering expects 1.0.0-alpha.N. Use --release TAG instead.")
    pattern = re.compile(re.escape(PREFIX) + r"(\d+)\.zip")
    existing = [int(m[1]) for path in OUT.glob("*.zip") if (m := pattern.fullmatch(path.name))]
    number = max(int(match[1]), max(existing, default=0) + 1)
    return f"1.0.0-alpha.{number}", OUT / f"{PREFIX}{number}.zip"


def verify(files):
    for name, data in files.items():
        if name.endswith(".xml"):
            ET.fromstring(data)
        elif name.endswith(".script"):
            compile_lua = f"assert(loadstring(io.read('*a'), '@{name}'))"
            subprocess.run(["luajit", "-e", compile_lua], input=data, check=True)
    for suite in ("tests/layout.lua", "tests/rules.lua"):
        subprocess.run(["luajit", suite], cwd=ROOT, check=True)

    buf = BytesIO()
    with ZipFile(buf, "w", compression=ZIP_DEFLATED, compresslevel=9) as package:
        for name, data in files.items():
            package.writestr(name, data)
    with ZipFile(buf) as package:
        if (package.namelist() != list(files) or package.testzip()
                or any(package.read(k) != v for k, v in files.items())):
            raise RuntimeError("Archive verification failed")
    return buf.getvalue()


def build():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--check", action="store_true", help="test without writing any files")
    mode.add_argument("--release", metavar="TAG", help="build a tagged ZIP under dist/")
    args = parser.parse_args()
    files = sources()
    marker = VERSION.search(files[MAIN])
    if not marker:
        parser.error(f"Missing VERSION in {MAIN}")
    current = marker[1].decode("ascii")

    if args.check:
        verify(files)
        print("PASS  scripts, XML and ZIP contents")
        return

    if args.release is not None:
        tag = args.release.replace("/", "-")
        if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._+-]*", tag):
            parser.error("Start the tag with a letter or digit. "
                         "Allowed characters are A-Z, a-z, 0-9, . _ + / -")
        version = re.sub(r"^v(?=\d)", "", tag)
        target = ROOT / "dist" / f"Inventory-Sections-{tag}.zip"
    else:
        version, target = next_alpha(current)

    # Stamp only the version value, preserving line endings and the rest of the script.
    start, end = marker.span(1)
    files[MAIN] = files[MAIN][:start] + version.encode("ascii") + files[MAIN][end:]
    archive = verify(files)
    target.parent.mkdir(exist_ok=True)
    with target.open("xb") as output:
        output.write(archive)
    if args.release is None and version != current:
        (ROOT / MAIN).write_bytes(files[MAIN])
    print(target)
    print("SHA256", hashlib.sha256(archive).hexdigest())


if __name__ == "__main__":
    build()
