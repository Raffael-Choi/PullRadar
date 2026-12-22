"""Turns a PullRadar export ("/pr export") into the built-in samples in Defaults.lua.

    python tools/import_defaults.py "PR1:0,12.5,10.0,15.0;...|0,10.0;..."

Only pulls are used (non-pulls stay personal), and only from 3 yd on (closer ones are no real
pulls; the model skips them too). Existing built-in samples are replaced.
"""

import re
import sys
import zlib
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DEFAULTS = ROOT / "Defaults.lua"
BEGIN, END = "-- BEGIN BUILT-IN SAMPLES", "-- END BUILT-IN SAMPLES"
# numbers always have exactly one decimal in an export, so a cut-off entry ("15.") fails
PULL = re.compile(r"^(-?\d+),(\d+\.\d),(\d+\.\d),(\d+\.\d)$")
MIN_PULL_DISTANCE = 3  # as in Learning.lua


def parse(export: str):
    """Returns the pulls of an export as (ld, d, lo, hi) tuples."""
    export = "".join(export.split())
    if export.startswith("PR2:"):
        _, checksum, body = export.split(":", 2)
        if f"{zlib.adler32(body.encode()):08x}" != checksum or len(body.split("|")) != 11:
            raise ValueError("invalid PR2 data")
        # Carry forward ordinary outdoor pulls only. Instance/elite observations
        # are not a population-wide prior.
        entries = [item.split(",") for item in body.split("|")[0].split(";") if item]
        export = "PR1:" + ";".join(
            f"{int(ld)},{float(d):.1f},{float(lo):.1f},{float(hi):.1f}"
            for ld, d, lo, hi, cls, legacy in entries
            if bytes.fromhex(cls) in (b"", b"normal") and legacy == "0"
        )
    if not export.startswith("PR1:"):
        raise ValueError("not a PullRadar export (expected PR1 or PR2)")
    pulls_part = export[4:].split("|", 1)[0]
    samples = []
    for entry in filter(None, pulls_part.split(";")):
        match = PULL.match(entry)
        if not match:
            continue
        ld, d, lo, hi = int(match[1]), float(match[2]), float(match[3]), float(match[4])
        if -60 <= ld <= 60 and 0 <= lo <= d <= hi <= 45 and d >= MIN_PULL_DISTANCE:
            samples.append((ld, d, lo, hi))
    if not samples:
        raise ValueError("no pulls found in the export")
    return samples


def update(text: str, samples) -> str:
    """Replaces the lines between the BEGIN and END markers of Defaults.lua."""
    lines = "\n".join(f"  {{ ld = {ld}, d = {d:.1f}, lo = {lo:.1f}, hi = {hi:.1f} }}," for ld, d, lo, hi in samples)
    start = text.index(BEGIN) + len(BEGIN)
    end = text.index(END)
    return text[:start] + "\n" + lines + "\n  " + text[end:]


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(2)
    samples = parse(sys.argv[1])
    DEFAULTS.write_text(update(DEFAULTS.read_text(encoding="utf-8"), samples), encoding="utf-8", newline="\n")
    print(f"wrote {len(samples)} built-in pulls to {DEFAULTS}")


if __name__ == "__main__":
    main()
