#!/usr/bin/env python3
"""Independent checker for the T7 merge results.

The merge rule is re-implemented here from merge/index.json only, so a bug in
the C# merge shows up as a field difference. Two modes:

  --mode source   : input is the untouched original table. Expected = the
                    patch's Korean table (field by field). The fast path output
                    must additionally be byte-identical to the Korean file.
  --mode modified : input is make_modified.py output. Expected = the rule
                    applied to that input. The fast path must produce the same
                    bytes as the forced path, and the assertions from the
                    modification metadata must hold: the new item keeps its game
                    text, the new identifier field and the reworded sentence are
                    not translated.
"""
import argparse
import hashlib
import json
import os


def hash16(text):
    return hashlib.sha256(text.encode("utf-8")).hexdigest()[:16]


def load(path):
    with open(path, "r", encoding="utf-8-sig") as fh:
        return json.loads(fh.read(), strict=False)


def translate(value, texts):
    if isinstance(value, str):
        return texts.get(hash16(value), value) if value else value
    if isinstance(value, list):
        return [translate(item, texts) for item in value]
    return value


def merge_rule(node, texts, props):
    """The rule the plugin applies: only fields the translation touched, and
    only when the source text is exactly the text that was translated."""
    if isinstance(node, dict):
        for key, value in node.items():
            node[key] = translate(value, texts) if key in props else merge_rule(value, texts, props)
        return node
    if isinstance(node, list):
        for i, value in enumerate(node):
            node[i] = merge_rule(value, texts, props)
        return node
    return node


def same(a, b):
    if isinstance(a, bool) or isinstance(b, bool):
        return a is b
    if isinstance(a, (int, float)) and isinstance(b, (int, float)):
        return float(a) == float(b)
    if isinstance(a, str) and isinstance(b, str):
        return a == b
    if a is None and b is None:
        return True
    if isinstance(a, dict) and isinstance(b, dict):
        return set(a) == set(b) and all(same(a[k], b[k]) for k in a)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(same(x, y) for x, y in zip(a, b))
    return False


def diff(exp, act, path, out, limit=400):
    if len(out) >= limit:
        return
    if isinstance(exp, dict) and isinstance(act, dict):
        for key in exp:
            if key not in act:
                out.append((path + "/" + key, "missing", exp[key], None))
            else:
                diff(exp[key], act[key], path + "/" + key, out, limit)
        for key in act:
            if key not in exp:
                out.append((path + "/" + key, "extra", None, act[key]))
        return
    if isinstance(exp, list) and isinstance(act, list):
        if len(exp) != len(act):
            out.append((path, "length", len(exp), len(act)))
        for i in range(min(len(exp), len(act))):
            diff(exp[i], act[i], path + "/" + str(i), out, limit)
        return
    if not same(exp, act):
        out.append((path, "value", exp, act))


def short(value):
    text = json.dumps(value, ensure_ascii=False)
    return text if len(text) <= 40 else text[:40] + "..."


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--index", required=True)
    ap.add_argument("--korean", required=True)
    ap.add_argument("--input", required=True)
    ap.add_argument("--merged", required=True)
    ap.add_argument("--mode", required=True, choices=["source", "modified", "failure"])
    args = ap.parse_args()

    with open(args.index, "r", encoding="utf-8") as fh:
        index = json.load(fh)
    files = index["files"]
    if index.get("format") != "rexiuxian-json-merge/2":
        print("FAIL merge index format is %r" % index.get("format"))
        return 1

    if args.mode == "failure":
        kept = 0
        for name in sorted(files):
            with open(os.path.join(args.merged, name + ".fail.in.json"), "rb") as fh:
                broken = fh.read()
            with open(os.path.join(args.merged, name + ".fail.json"), "rb") as fh:
                if fh.read() == broken:
                    kept += 1
                else:
                    print("FAIL %s: broken table was rewritten instead of kept as is" % name)
        print("mode=failure tables=%d kept_game_text=%d/%d" % (len(files), kept, len(files)))
        print("RESULT " + ("PASS" if kept == len(files) else "FAIL"))
        return 0 if kept == len(files) else 1

    failures = []
    total_fields = 0
    total_diffs = 0
    fast_identical = 0
    fast_checked = 0
    for name in sorted(files):
        texts = files[name]["texts"]
        props = set(files[name]["props"])
        game_text = load(os.path.join(args.input, name + ".json"))
        merged = load(os.path.join(args.merged, name + ".merge.json"))
        fast_path = os.path.join(args.merged, name + ".fast.json")
        merge_path = os.path.join(args.merged, name + ".merge.json")

        if args.mode == "source":
            expected = load(os.path.join(args.korean, name + ".json"))
            with open(os.path.join(args.korean, name + ".json"), "rb") as fh:
                expected_bytes = fh.read()
            with open(fast_path, "rb") as fh:
                actual_bytes = fh.read()
            fast_checked += 1
            if actual_bytes == expected_bytes:
                fast_identical += 1
            else:
                print("FAIL %s: fast path is not byte-identical to the Korean table" % name)
        else:
            expected = merge_rule(game_text, texts, props)
            # the input no longer matches the original hash, so the non-forced
            # call has to take the merge path and land on the same bytes
            with open(fast_path, "rb") as fh:
                fast_bytes = fh.read()
            with open(merge_path, "rb") as fh:
                merge_bytes = fh.read()
            fast_checked += 1
            if fast_bytes == merge_bytes:
                fast_identical += 1
            else:
                print("FAIL %s: fast path differs from the forced merge" % name)

        problems = []
        diff(expected, merged, "", problems)
        total_diffs += len(problems)
        if problems:
            failures.append((name, problems))

        def count_fields(node):
            if isinstance(node, dict):
                return sum(count_fields(v) for v in node.values())
            if isinstance(node, list):
                return sum(count_fields(v) for v in node)
            return 1

        total_fields += count_fields(expected)

    if fast_identical != fast_checked:
        failures.append(("fast-path", []))
    print("mode=%s tables=%d fields=%d field_diffs=%d fast_byte_identical=%d/%d"
          % (args.mode, len(files), total_fields, total_diffs, fast_identical, fast_checked))
    for name, problems in failures:
        print("FAIL %s: %d field difference(s)" % (name, len(problems)))
        for path, kind, exp, act in problems[:6]:
            print("   %s %s expected=%s actual=%s" % (kind, path, short(exp), short(act)))

    if args.mode == "modified":
        # structural assertions from make_modified.py
        meta_path = os.path.join(args.input, "meta.json")
        with open(meta_path, "r", encoding="utf-8") as fh:
            meta = json.load(fh)
        assert_failures = 0
        for name, info in sorted(meta.items()):
            merged = load(os.path.join(args.merged, name + ".merge.json"))
            given = load(os.path.join(args.input, name + ".json"))
            items = merged[info["table"]]
            given_items = given[info["table"]]
            if info["new_field"] not in items[0]:
                print("FAIL %s: new field %s vanished" % (name, info["new_field"]))
                assert_failures += 1
            new_id = items[0].get(info["new_id_field"])
            if new_id != info["new_id_value"]:
                print("FAIL %s: identifier field %s was translated: %r != %r"
                      % (name, info["new_id_field"], new_id, info["new_id_value"]))
                assert_failures += 1
            if len(items) < info["new_item"] + 1:
                print("FAIL %s: new item vanished (items=%d)" % (name, len(items)))
                assert_failures += 1
                continue
            # every field of the new item must still be the game's own text
            problems = []
            diff(given_items[info["new_item"]], items[info["new_item"]], "", problems)
            if problems:
                print("FAIL %s: new item text changed (%d field(s), first: %s)"
                      % (name, len(problems), problems[0][0]))
                assert_failures += 1
            changed = items[0][info["changed_field"]]
            if changed != info["changed_value"]:
                print("FAIL %s: reworded sentence was replaced: %r" % (name, changed))
                assert_failures += 1
        print("structural assertions: %d failure(s)" % assert_failures)
        if assert_failures:
            failures.append(("structural", []))

    print("RESULT " + ("PASS" if not failures else "FAIL"))
    return 0 if not failures else 1


if __name__ == "__main__":
    raise SystemExit(main())
