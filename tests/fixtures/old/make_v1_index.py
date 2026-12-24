#!/usr/bin/env python3
"""Rewrite a merge index v2 into the v1 shape the previous plugin used.

The fixture is only used to prove the old code fails the new tests: v1 has no
property names, so it translates every string whose source hash is known.
"""
import argparse
import json


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--in", dest="src", required=True)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()
    with open(args.src, "r", encoding="utf-8") as fh:
        index = json.load(fh)
    files = {}
    for name, table in index["files"].items():
        files[name] = {
            "length": table["length"],
            "sha256": table["sha256"],
            "texts": table["texts"],
        }
    payload = json.dumps({"format": "rexiuxian-json-merge/1", "files": files},
                         ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    with open(args.out, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(payload + "\n")
    print("v1 index texts=%d" % sum(len(t["texts"]) for t in files.values()))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
