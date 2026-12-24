#!/usr/bin/env python3
"""Create test game-side tables that simulate a game update (T7).

For every table it appends one new item (with new source strings), adds one new
field to the first item, adds one new identifier field whose value is exactly a
sentence the patch translates, and rewrites one translated source sentence. The
expected result therefore keeps the new item/fields as game text, leaves the
identifier and the rewritten sentence in the game language and translates
everything else.
"""
import argparse
import hashlib
import json
import os


def hash16(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:16]


def table_key(doc):
    for key, value in doc.items():
        if isinstance(value, list) and value and isinstance(value[0], dict):
            return key
    return None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--orig", required=True)
    ap.add_argument("--index", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    with open(args.index, "r", encoding="utf-8") as fh:
        index = json.load(fh)["files"]
    if not os.path.isdir(args.out):
        os.makedirs(args.out)

    meta = {}
    for name in sorted(index):
        with open(os.path.join(args.orig, name + ".json"), "r", encoding="utf-8") as fh:
            doc = json.loads(fh.read(), strict=False)
        key = table_key(doc)
        if key is None:
            raise SystemExit("%s: no array table found" % name)
        items = doc[key]
        texts = index[name]["texts"]

        # 1. a new item the game added later, with text the patch never saw
        clone = json.loads(json.dumps(items[0]))
        for field, value in list(clone.items()):
            if isinstance(value, str) and value:
                clone[field] = "新" + value
        clone["Id"] = 900001
        items.append(clone)
        new_index = len(items) - 1

        # 2. a new field on an existing item
        new_field = "HyupNewField"
        items[0][new_field] = "游戏新增字段"

        # 3. one sentence the game reworded; its translation must not apply
        changed_field = None
        changed_value = None
        for field, value in items[0].items():
            if isinstance(value, str) and value and hash16(value) in texts:
                changed_value = value
                items[0][field] = "改" + value
                changed_field = field
                break
        if changed_field is None:
            raise SystemExit("%s: no translated string field on the first item" % name)

        # 4. a new identifier field the game added, with a value that happens to
        #    equal a sentence the patch translates. Its property name is not a
        #    translated field, so the value must stay game text.
        new_id_field = "HyupNewId"
        items[0][new_id_field] = changed_value

        meta[name] = {
            "table": key,
            "new_item": new_index,
            "new_field": new_field,
            "changed_field": changed_field,
            "changed_value": "改" + changed_value,
            "new_id_field": new_id_field,
            "new_id_value": changed_value,
        }
        with open(os.path.join(args.out, name + ".json"), "w", encoding="utf-8", newline="\n") as fh:
            json.dump(doc, fh, ensure_ascii=False, separators=(",", ":"))

    with open(os.path.join(args.out, "meta.json"), "w", encoding="utf-8", newline="\n") as fh:
        json.dump(meta, fh, ensure_ascii=False, indent=1)
    print("modified tables=%d" % len(meta))


if __name__ == "__main__":
    main()
