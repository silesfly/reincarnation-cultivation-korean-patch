#!/usr/bin/env python3
"""Extract the 18 original game JSON tables (read only) for tools/build_merge_index.py.

Reads the game's StreamingAssets/json asset bundle with UnityPy and writes the
TextAsset bytes unchanged. Run it on a machine that has the game installed:

    PYTHONPATH=<unitypy dir> python3 tests/extract_original_json.py \
        --game-data "/path/to/Re-xiuxian Legend_Data" --out <scratch dir>
"""
import argparse
import os
import sys

NAMES = (
    "AchievementInfo AlchemyInfo AttributeInfo BirthInfo BuffBaseInfo DialogueInfo EndingInfo "
    "EnemyInfo EventInfo ItemInfo NameInfo RealmInfo RefineInfo SceneInfo Sheet1 ShopInfo "
    "SkillInfo TalentInfo"
).split()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--game-data", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    import UnityPy  # imported late so --help works without the dependency

    bundle = os.path.join(args.game_data, "StreamingAssets", "json")
    if not os.path.isdir(args.out):
        os.makedirs(args.out)

    env = UnityPy.load(bundle)
    found = {}
    for obj in env.objects:
        if obj.type.name != "TextAsset":
            continue
        data = obj.read()
        name = getattr(data, "m_Name", None)
        raw = getattr(data, "m_Script", b"")
        if isinstance(raw, str):
            raw = raw.encode("utf-8")
        if name in NAMES and name not in found:
            found[name] = raw

    for name, raw in sorted(found.items()):
        with open(os.path.join(args.out, name + ".json"), "wb") as fh:
            fh.write(raw)

    missing = [name for name in NAMES if name not in found]
    print("extracted=%d missing=%s" % (len(found), missing))
    return 0 if not missing else 1


if __name__ == "__main__":
    sys.exit(main())
