"""Runs PullRadar against a simulated WoW API.

Each scenario gets a fresh Lua state: wow_stubs.lua first, then the addon files in the
order listed in PullRadar.toc, then the scenario. Exits with 1 if anything fails.

    pip install -r tests/requirements.txt
    python tests/run.py
"""

import re
import sys
from pathlib import Path

from lupa import luajit21

TESTS = Path(__file__).resolve().parent
ROOT = TESTS.parent
TOC = ROOT / "PullRadar.toc"

# client languages with a translation (esMX uses esES.lua)
LOCALES = ["deDE", "frFR", "esES", "esMX", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW"]

SCENARIOS = [
    ("test_pullradar.lua", None),
    ("test_features.lua", None),
    ("test_links.lua", None),
    ("test_patrol.lua", None),
    ("test_dungeon.lua", None),
    ("test_regressions.lua", None),
    ("test_startup.lua", "learned"),
    ("test_startup.lua", "custombase"),
    ("test_startup.lua", "brokenpanel"),
    ("test_startup.lua", "brokenminimap"),
    ("test_startup.lua", "builtin"),
    ("test_startup.lua", "shipped"),
    ("test_startup.lua", "version"),
    ("test_startup.lua", "devversion"),
] + [("test_locales.lua", code) for code in LOCALES]


def toc_files():
    files = []
    for line in TOC.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            files.append(ROOT / line.replace("\\", "/"))
    return files


def check_toc(files):
    """Static checks on the TOC: files exist, interface version, icon present."""
    problems = []
    toc = TOC.read_text(encoding="utf-8")
    for path in files:
        if not path.is_file():
            problems.append(f"listed in TOC but missing: {path.relative_to(ROOT)}")
    if not re.search(r"^## Interface: .*\b16001\b", toc, re.M):
        problems.append("TOC does not list interface 16001 (WoW Forever)")
    icon = re.search(r"^## IconTexture: Interface\\AddOns\\PullRadar\\(.+)$", toc, re.M)
    if not icon or not (ROOT / (icon.group(1).replace("\\", "/") + ".tga")).is_file():
        problems.append("IconTexture does not point to an existing .tga")
    if not (ROOT / "Media" / "Chain.tga").is_file():
        problems.append("missing dungeon pack icon")
    listed = {p.name for p in files}
    for path in sorted((ROOT / "Locales").glob("*.lua")):
        if path.name not in listed:
            problems.append(f"Locales/{path.name} exists but is not listed in the TOC")
    for code in LOCALES:
        if f"## Notes-{code}:" not in toc:
            problems.append(f"TOC has no Notes-{code}")
    return problems


def check_import_defaults():
    """tools/import_defaults.py turns an export into Lua that the game can load."""
    sys.path.insert(0, str(ROOT / "tools"))
    import import_defaults as tool

    problems = []
    samples = tool.parse("PR1:0,12.5,10.0,15.0;2,9.0,5.0,10.0;999,1,1,1;1,2.0,0.5,5.0|0,8.0")
    if samples != [(0, 12.5, 10.0, 15.0), (2, 9.0, 5.0, 10.0)]:
        problems.append(f"import_defaults.parse returned {samples}")
    lua = luajit21.LuaRuntime()
    ns = lua.table()
    chunk = lua.eval("loadstring")(tool.update((ROOT / "Defaults.lua").read_text(encoding="utf-8"), samples))
    if chunk is None:
        problems.append("import_defaults.update produced Lua that does not load")
    else:
        chunk("PullRadar", ns)
        if len(ns.BUILTIN_SAMPLES) != 2 or ns.BUILTIN_SAMPLES[2].hi != 10.0:
            problems.append("import_defaults.update produced the wrong samples")
        if not ns.BUILTIN_PACKS or not list(ns.BUILTIN_PACKS.items()):
            problems.append("import_defaults.update lost the dungeon pack presets")
    try:
        tool.parse("hello")
        problems.append("import_defaults.parse accepted an invalid export")
    except ValueError:
        pass
    return problems


def run(test_file, scenario, files, seed=None):
    lua = luajit21.LuaRuntime()
    g = lua.globals()
    g.ADDON_NAME = "PullRadar"
    g.ADDON_FILES = lua.table_from([str(p).replace("\\", "/") for p in files])
    g.SCENARIO = scenario
    g.TEST_SEED = seed
    lua.execute((TESTS / "wow_stubs.lua").read_text(encoding="utf-8"))
    lua.execute((TESTS / test_file).read_text(encoding="utf-8"))
    return list(g.RESULTS.values())


def main():
    files = toc_files()
    failed = False
    for problem in check_toc(files) + check_import_defaults():
        print("FAIL:", problem)
        failed = True
    for test_file, scenario in SCENARIOS:
        try:
            lines = run(test_file, scenario, files)
        except Exception as error:  # a Lua error is a failed scenario
            print(f"FAIL: {test_file} {scenario or ''}: {error}")
            failed = True
            continue
        for line in lines:
            print(line)
            if line.startswith("FAIL"):
                failed = True
    if "--seeds" in sys.argv:
        for name in ("test_pullradar.lua", "test_features.lua", "test_links.lua", "test_patrol.lua", "test_dungeon.lua"):
            failures = 0
            for seed in range(1, 26):
                for line in run(name, None, files, seed):
                    if line.startswith("FAIL"):
                        print(f"{name} seed {seed}: {line}")
                        failures += 1
            print(f"{name}: 25 seeds, {failures} failures")
            failed |= failures > 0
    print("ALL PASSED" if not failed else "SOME TESTS FAILED")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
