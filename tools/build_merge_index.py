#!/usr/bin/env python3
"""Build the per-field JSON merge index used by ReXiuxianKoreanPatch.

The plugin no longer overwrites the 18 game JSON tables wholesale. It keeps the
game's own JSON and replaces only string fields whose *source* text matches the
text the Korean translation was made from, and only when the field's property
name is one the translation actually touched. This script produces that lookup
data: per file a SHA-256 of the original table text (fast path, whole-file
override), the list of translated property names, and a "source text hash ->
Korean text" table.

Inputs are never redistributed: only truncated hashes and the patch's own
Korean strings end up in the index. The original game JSON is only read to
build the table.

    python3 tools/build_merge_index.py \
        --originals <dir with original 18 json> \
        --korean    <dir with the patch's 18 korean json> \
        --out       ReXiuxianKoreanPatch/merge/index.json

Exit code 0 on success, 1 when the two inputs are not a pure string-field
translation of each other (the index would then not reproduce the Korean files).
"""
import argparse
import hashlib
import json
import os
import sys

FORMAT = "rexiuxian-json-merge/2"
HASH_HEX = 16


def hash16(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:HASH_HEX]


def utf16_len(text):
    return len(text.encode("utf-16-le")) // 2


def esc(key):
    return key.replace("~", "~0").replace("/", "~1")


def unesc(key):
    return key.replace("~1", "/").replace("~0", "~")


def prop_of(path):
    """Property name that owns the string at this JSON pointer.

    A string that is a value gets its own key; a string inside an array gets the
    name of the property holding the array. Row numbers and full paths are not
    used, because a game update that inserts a row would shift them.
    """
    parts = [unesc(p) for p in path.split("/") if p]
    if not parts:
        return None
    if not parts[-1].isdigit():
        return parts[-1]
    for part in reversed(parts[:-1]):
        if not part.isdigit():
            return part
    return None


def collect(a, b, path, string_diffs, other_diffs):
    if type(a) is not type(b):
        other_diffs.append((path, type(a).__name__, type(b).__name__))
        return
    if isinstance(a, dict):
        for key in b:
            if key not in a:
                other_diffs.append((path + "/" + esc(key), "absent", "object-key"))
        for key in a:
            if key not in b:
                other_diffs.append((path + "/" + esc(key), "object-key", "absent"))
        for key in a:
            if key in b:
                collect(a[key], b[key], path + "/" + esc(key), string_diffs, other_diffs)
    elif isinstance(a, list):
        if len(a) != len(b):
            other_diffs.append((path, "len %d" % len(a), "len %d" % len(b)))
        for i in range(min(len(a), len(b))):
            collect(a[i], b[i], path + "/" + str(i), string_diffs, other_diffs)
    elif a != b:
        if isinstance(a, str) and isinstance(b, str):
            string_diffs.append((path, a, b))
        else:
            other_diffs.append((path, repr(a)[:60], repr(b)[:60]))


def build_file(orig_path, ko_path):
    with open(orig_path, "rb") as fh:
        text = fh.read().decode("utf-8-sig")
    orig = json.loads(text, strict=False)
    with open(ko_path, "r", encoding="utf-8") as fh:
        korean = json.loads(fh.read(), strict=False)

    string_diffs = []
    other_diffs = []
    collect(orig, korean, "", string_diffs, other_diffs)

    texts = {}
    conflicts = []
    props = set()
    for path, source, translated in string_diffs:
        prop = prop_of(path)
        if prop is None:
            conflicts.append((path, source, "no property name", translated))
            continue
        props.add(prop)
        h = hash16(source)
        known = texts.get(h)
        if known is not None and known != translated:
            conflicts.append((path, source, known, translated))
            continue
        texts[h] = translated

    entry = {
        "sha256": hashlib.sha256(text.encode("utf-8")).hexdigest(),
        "length": utf16_len(text),
        "props": sorted(props),
        "texts": texts,
    }
    if not check_rule(orig, korean, entry):
        other_diffs.append(("", "merged result", "korean file"))
    return entry, len(string_diffs), other_diffs, conflicts


def apply_rule(node, texts, props):
    """The exact rule the plugin applies, re-implemented for the build check."""
    if isinstance(node, dict):
        out = {}
        for key, value in node.items():
            if key in props:
                out[key] = translate(value, texts)
            else:
                out[key] = apply_rule(value, texts, props)
        return out
    if isinstance(node, list):
        return [apply_rule(value, texts, props) for value in node]
    return node


def translate(value, texts):
    if isinstance(value, str):
        return texts.get(hash16(value), value) if value else value
    if isinstance(value, list):
        return [translate(item, texts) for item in value]
    return value


def check_rule(orig, korean, entry):
    if set(orig) != set(korean):
        return False
    return apply_rule(orig, entry["texts"], set(entry["props"])) == korean


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--originals", required=True)
    ap.add_argument("--korean", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()

    names = sorted(
        os.path.splitext(f)[0] for f in os.listdir(args.korean) if f.lower().endswith(".json")
    )
    if not names:
        print("no korean json found in " + args.korean, file=sys.stderr)
        return 1

    problems = []
    index = {"format": FORMAT, "files": {}}
    total_diffs = 0
    for name in names:
        orig_path = os.path.join(args.originals, name + ".json")
        ko_path = os.path.join(args.korean, name + ".json")
        if not os.path.exists(orig_path):
            problems.append("%s: original json not found" % name)
            continue
        entry, diff_count, other_diffs, conflicts = build_file(orig_path, ko_path)
        if other_diffs:
            problems.append(
                "%s: %d difference(s) are not string fields, first: %s"
                % (name, len(other_diffs), other_diffs[0])
            )
        if conflicts:
            # Two fields of one table share the source text but were translated
            # differently; a hash table cannot carry both, so the index would
            # silently drop one of them.
            problems.append(
                "%s: %d source text(s) map to two translations, first: %s"
                % (name, len(conflicts), conflicts[0])
            )
        if not entry["texts"]:
            problems.append("%s: no translated string field found" % name)
        if not entry["props"]:
            problems.append("%s: no translated property name found" % name)
        index["files"][name] = entry
        total_diffs += diff_count

    if problems:
        for problem in problems:
            print("error: " + problem, file=sys.stderr)
        return 1

    out_dir = os.path.dirname(os.path.abspath(args.out))
    if not os.path.isdir(out_dir):
        os.makedirs(out_dir)
    payload = json.dumps(index, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(payload + "\n")

    print(
        "files=%d string_diffs=%d props=%d texts=%d bytes=%d"
        % (
            len(index["files"]),
            total_diffs,
            sum(len(v["props"]) for v in index["files"].values()),
            sum(len(v["texts"]) for v in index["files"].values()),
            os.path.getsize(args.out),
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
