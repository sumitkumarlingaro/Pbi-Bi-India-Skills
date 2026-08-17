"""describe-measures.py - measure description generator for PBIP / TMDL models.

Pipeline (run the subcommands in this order):

    scan     read every tables/*.tmdl, classify each measure, write work.json
    review   render work.json as a human-readable markdown file for approval
    apply    write the approved descriptions back into the TMDL files
    backfill stamp hashes onto measures that are already described
    verify   re-scan and assert full coverage

The agent fills in the "proposed" field of work.json between `scan` and
`review`. Nothing is written to the model until `apply`.

Status values produced by `scan`:

    missing     no /// description at all
    stale       description exists, DAX changed since it was written
    unhashed    description exists but predates this skill (no hash to check)
    ok          description exists and its hash matches the current DAX

Requires: Python 3.8+, standard library only.
"""

import argparse
import glob
import hashlib
import json
import os
import re
import sys

ANNOTATION = "DescriptionHash"

MEASURE_RE = re.compile(r"^(\t+)measure\s+(?:'((?:[^']|'')*)'|([^=\s]+))\s*=(.*)$")
ANNOT_RE = re.compile(r"^\t+annotation\s+" + ANNOTATION + r"\s*=\s*(\S+)\s*$")


# ---------------------------------------------------------------- file io

def read_text(path):
    """Read a TMDL file, refusing a UTF-8 BOM (fatal to PBIP)."""
    with open(path, "rb") as fh:
        raw = fh.read()
    if raw.startswith(b"\xef\xbb\xbf"):
        raise SystemExit("BOM found in %s - strip it before running" % path)
    text = raw.decode("utf-8")
    eol = "\r\n" if "\r\n" in text else "\n"
    return text, eol


def write_text(path, lines, eol):
    """Write TMDL back as UTF-8 with NO BOM."""
    data = eol.join(lines).encode("utf-8")
    with open(path, "wb") as fh:
        fh.write(data)


def tables_dir(model):
    """Accept either the .SemanticModel folder or its definition/tables folder."""
    for cand in (os.path.join(model, "definition", "tables"),
                 os.path.join(model, "tables"),
                 model):
        if os.path.isdir(cand) and glob.glob(os.path.join(cand, "*.tmdl")):
            return cand
    raise SystemExit("no tables/*.tmdl found under %s" % model)


# ---------------------------------------------------------------- parsing

def indent_of(line):
    n = 0
    while n < len(line) and line[n] == "\t":
        n += 1
    return n


def dax_hash(expression):
    """Hash the DAX ignoring pure formatting, so re-indenting is not 'drift'."""
    norm = "\n".join(s.strip() for s in expression.split("\n") if s.strip())
    return hashlib.sha1(norm.encode("utf-8")).hexdigest()[:12]


def parse_measures(lines):
    """Yield one dict per measure found in a TMDL file's lines."""
    out = []
    i = 0
    while i < len(lines):
        m = MEASURE_RE.match(lines[i])
        if not m:
            i += 1
            continue

        ind = len(m.group(1))
        name = (m.group(2) or m.group(3) or "").replace("''", "'")
        rest = m.group(4)

        # --- block extent: up to the next non-blank line at or above `ind`
        j = i + 1
        while j < len(lines):
            if lines[j].strip() and indent_of(lines[j]) <= ind:
                break
            j += 1
        end = j
        while end > i + 1 and not lines[end - 1].strip():
            end -= 1

        # --- expression
        if rest.strip() == "```":
            expr_lines = []
            k = i + 1
            while k < end and lines[k].strip() != "```":
                expr_lines.append(lines[k])
                k += 1
            expression = "\n".join(expr_lines)
        elif rest.strip():
            expression = rest.strip()
        else:
            expr_lines = []
            k = i + 1
            while k < end and (not lines[k].strip() or indent_of(lines[k]) >= ind + 2):
                expr_lines.append(lines[k])
                k += 1
            expression = "\n".join(expr_lines)

        # --- existing /// description immediately above
        desc_start = i
        desc = []
        k = i - 1
        while k >= 0 and lines[k].strip().startswith("///"):
            desc.insert(0, lines[k].strip()[3:].strip())
            desc_start = k
            k -= 1

        # --- properties and stored hash
        stored = None
        annot_line = None
        hidden = False
        folder = ""
        for k in range(i + 1, end):
            a = ANNOT_RE.match(lines[k])
            if a:
                stored = a.group(1)
                annot_line = k
            s = lines[k].strip()
            if s == "isHidden":
                hidden = True
            elif s.startswith("displayFolder:"):
                folder = s.split(":", 1)[1].strip()

        current = " ".join(desc).strip()
        h = dax_hash(expression)
        if not current:
            status = "missing"
        elif stored is None:
            status = "unhashed"
        elif stored != h:
            status = "stale"
        else:
            status = "ok"

        out.append({
            "name": name,
            "hidden": hidden,
            "folder": folder,
            "expression": expression.strip(),
            "current": current,
            "hash": h,
            "stored_hash": stored,
            "status": status,
            "desc_start": desc_start,   # first /// line, or the measure line
            "line": i,                  # the measure line
            "end": end,                 # one past the last content line
            "annot_line": annot_line,
        })
        i = j
    return out


def scan_model(model):
    tdir = tables_dir(model)
    files = []
    for path in sorted(glob.glob(os.path.join(tdir, "*.tmdl"))):
        text, eol = read_text(path)
        lines = text.split(eol)
        ms = parse_measures(lines)
        if ms:
            files.append({"path": path,
                          "table": os.path.splitext(os.path.basename(path))[0],
                          "eol": eol,
                          "lines": lines,
                          "measures": ms})
    return tdir, files


# ---------------------------------------------------------------- commands

def cmd_scan(args):
    _, files = scan_model(args.model)
    items, counts = [], {"missing": 0, "stale": 0, "unhashed": 0, "ok": 0}
    for f in files:
        for m in f["measures"]:
            counts[m["status"]] += 1
            if m["status"] == "ok" and not args.all:
                continue
            items.append({
                "table": f["table"],
                "measure": m["name"],
                "status": m["status"],
                "hidden": m["hidden"],
                "folder": m["folder"],
                "expression": m["expression"],
                "current": m["current"],
                "proposed": "",
            })

    payload = {"model": os.path.abspath(args.model), "counts": counts, "items": items}
    with open(args.out, "w", encoding="utf-8") as fh:
        json.dump(payload, fh, indent=2, ensure_ascii=False)

    total = sum(counts.values())
    print("measures: %d total" % total)
    for k in ("ok", "missing", "stale", "unhashed"):
        print("  %-9s %d" % (k, counts[k]))
    print("wrote %s (%d needing a description)" % (args.out, len(items)))
    return 0


def cmd_review(args):
    with open(args.json, encoding="utf-8") as fh:
        payload = json.load(fh)

    rows, blank = [], 0
    rows.append("# Measure description review")
    rows.append("")
    rows.append("Model: `%s`" % payload["model"])
    c = payload["counts"]
    rows.append("")
    rows.append("| Status | Count |")
    rows.append("|---|---|")
    for k in ("ok", "missing", "stale", "unhashed"):
        rows.append("| %s | %d |" % (k, c.get(k, 0)))
    rows.append("")
    rows.append("Edit any wording you disagree with in the JSON, then apply.")
    rows.append("")

    for it in payload["items"]:
        if not it["proposed"].strip():
            blank += 1
        rows.append("### %s[%s]%s" % (it["table"], it["measure"],
                                      "  (hidden)" if it["hidden"] else ""))
        rows.append("")
        rows.append("- status: **%s**" % it["status"])
        if it["current"]:
            rows.append("- current: %s" % it["current"])
        rows.append("- proposed: %s" % (it["proposed"] or "_(not written yet)_"))
        rows.append("")
        rows.append("```dax")
        rows.append(it["expression"])
        rows.append("```")
        rows.append("")

    with open(args.out, "w", encoding="utf-8") as fh:
        fh.write("\n".join(rows))
    print("wrote %s (%d items, %d still blank)" % (args.out, len(payload["items"]), blank))
    return 1 if blank else 0


def cmd_apply(args):
    with open(args.json, encoding="utf-8") as fh:
        payload = json.load(fh)

    wanted = {}
    for it in payload["items"]:
        text = it["proposed"].strip()
        if text:
            wanted[(it["table"], it["measure"])] = text
    if not wanted:
        raise SystemExit("no proposed descriptions in %s - nothing to apply" % args.json)

    # Smart quotes / dashes are what LLM-authored text smuggles in. They are legal
    # UTF-8, but they render badly in the field list and break a plain-ASCII diff.
    suspect = {"\u2018": "'", "\u2019": "'", "\u201c": '"', "\u201d": '"',
               "\u2013": "-", "\u2014": "-", "\u2026": "...", "\u00a0": " "}
    for key, text in list(wanted.items()):
        hits = [c for c in suspect if c in text]
        if hits:
            if args.keep_unicode:
                print("WARNING: %s[%s] contains %s" % (key[0], key[1],
                                                       " ".join(repr(h) for h in hits)))
            else:
                for c in hits:
                    text = text.replace(c, suspect[c])
                wanted[key] = text
                print("normalized punctuation in %s[%s]" % key)
        nonascii = sorted({c for c in wanted[key] if ord(c) > 127})
        if nonascii:
            print("WARNING: %s[%s] still has non-ASCII: %s"
                  % (key[0], key[1], " ".join(repr(c) for c in nonascii)))

    _, files = scan_model(args.model)
    changed = 0
    for f in files:
        lines = f["lines"]
        edits = 0
        # reverse order keeps earlier line numbers valid
        for m in sorted(f["measures"], key=lambda x: x["line"], reverse=True):
            text = wanted.get((f["table"], m["name"]))
            if text is None:
                continue
            ind = "\t" * indent_of(lines[m["line"]])
            annot = "%s\tannotation %s = %s" % (ind, ANNOTATION, m["hash"])

            # 1. hash annotation: replace in place, or append to the block
            if m["annot_line"] is not None:
                lines[m["annot_line"]] = annot
            else:
                lines[m["end"]:m["end"]] = ["", annot]

            # 2. description: replace any existing /// lines above the measure
            block = ["%s/// %s" % (ind, s.strip()) for s in text.split("\n") if s.strip()]
            lines[m["desc_start"]:m["line"]] = block
            edits += 1

        if edits:
            if args.dry_run:
                print("[dry-run] %s: %d measure(s)" % (os.path.basename(f["path"]), edits))
            else:
                write_text(f["path"], lines, f["eol"])
                print("%s: %d measure(s)" % (os.path.basename(f["path"]), edits))
            changed += edits

    print("%s%d description(s)" % ("[dry-run] " if args.dry_run else "applied ", changed))
    missed = len(wanted) - changed
    if missed:
        print("WARNING: %d proposed name(s) matched no measure in the model" % missed)
        return 1
    return 0


def cmd_backfill(args):
    """Stamp a hash onto measures that are already described but unhashed.

    Descriptions written by hand (or shipped by another skill) are trusted as
    correct for the DAX as it stands today; this only adds the annotation that
    makes future drift detectable. No description text is changed.
    """
    _, files = scan_model(args.model)
    changed = 0
    for f in files:
        lines = f["lines"]
        edits = 0
        for m in sorted(f["measures"], key=lambda x: x["line"], reverse=True):
            if m["status"] != "unhashed":
                continue
            ind = "\t" * indent_of(lines[m["line"]])
            annot = "%s\tannotation %s = %s" % (ind, ANNOTATION, m["hash"])
            if m["annot_line"] is not None:
                lines[m["annot_line"]] = annot
            else:
                lines[m["end"]:m["end"]] = ["", annot]
            edits += 1
        if edits:
            if args.dry_run:
                print("[dry-run] %s: %d measure(s)" % (os.path.basename(f["path"]), edits))
            else:
                write_text(f["path"], lines, f["eol"])
                print("%s: %d measure(s)" % (os.path.basename(f["path"]), edits))
            changed += edits
    print("%s%d hash(es)" % ("[dry-run] " if args.dry_run else "stamped ", changed))
    return 0


def cmd_verify(args):
    _, files = scan_model(args.model)
    counts = {"missing": 0, "stale": 0, "unhashed": 0, "ok": 0}
    bad = []
    for f in files:
        for m in f["measures"]:
            counts[m["status"]] += 1
            if m["status"] in ("missing", "stale"):
                bad.append("%s[%s] %s" % (f["table"], m["name"], m["status"]))

    total = sum(counts.values())
    print("measures: %d total" % total)
    for k in ("ok", "missing", "stale", "unhashed"):
        print("  %-9s %d" % (k, counts[k]))
    for b in bad:
        print("  ! " + b)

    for f in files:
        with open(f["path"], "rb") as fh:
            if fh.read(3) == b"\xef\xbb\xbf":
                print("  ! BOM in %s" % f["path"])
                bad.append("bom")
    if not bad:
        print("OK - every measure has a description matching its current DAX")
    return 1 if bad else 0


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd")

    p = sub.add_parser("scan", help="classify measures, write the work file")
    p.add_argument("--model", required=True)
    p.add_argument("--out", default="work.json")
    p.add_argument("--all", action="store_true", help="include already-ok measures")
    p.set_defaults(func=cmd_scan)

    p = sub.add_parser("review", help="render the work file for human approval")
    p.add_argument("--json", default="work.json")
    p.add_argument("--out", default="description-review.md")
    p.set_defaults(func=cmd_review)

    p = sub.add_parser("apply", help="write descriptions into the TMDL files")
    p.add_argument("--model", required=True)
    p.add_argument("--json", default="work.json")
    p.add_argument("--dry-run", action="store_true")
    p.add_argument("--keep-unicode", action="store_true",
                   help="warn about smart quotes instead of normalizing them")
    p.set_defaults(func=cmd_apply)

    p = sub.add_parser("backfill", help="stamp hashes onto already-described measures")
    p.add_argument("--model", required=True)
    p.add_argument("--dry-run", action="store_true")
    p.set_defaults(func=cmd_backfill)

    p = sub.add_parser("verify", help="re-scan and assert coverage")
    p.add_argument("--model", required=True)
    p.set_defaults(func=cmd_verify)

    args = ap.parse_args()
    if not getattr(args, "func", None):
        ap.print_help()
        return 2
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
