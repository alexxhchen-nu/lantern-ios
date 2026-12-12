#!/usr/bin/env bash
# Pull the UI-test screenshots out of the xcresult bundle and
# write them to screenshots/ with stable names.
set -euo pipefail

cd "$(dirname "$0")/.."

SRC="${1:-TestResults.xcresult}"
DEST="${2:-screenshots}"
RAW="${DEST}/raw"

if [[ ! -d "${SRC}" ]]; then
  echo "No result bundle at ${SRC}"
  exit 1
fi

rm -rf "${DEST}"
mkdir -p "${RAW}"

echo "Exporting attachments from ${SRC}"
if ! xcrun xcresulttool export attachments --path "${SRC}" --output-path "${RAW}"; then
  echo "xcresulttool export attachments failed"
  xcrun xcresulttool help >/dev/null 2>&1 || true
  xcrun xcresulttool help export >/dev/null 2>&1 || true
  echo "--- xcresulttool help ---"
  xcrun xcresulttool help || true
fi

python3 - "${RAW}" "${DEST}" "${SRC}" <<'PY'
import json
import os
import shutil
import sys

raw, dest, bundle = sys.argv[1:]
expected = [
    "01-feed-list",
    "02-article-list",
    "03-reader",
    "04-add-feed",
    "05-starred",
    "06-search",
]

def is_png(path):
    if path.lower().endswith(".png"):
        return True
    try:
        with open(path, "rb") as handle:
            return handle.read(8) == b"\x89PNG\r\n\x1a\n"
    except OSError:
        return False

def walk_files(root):
    found = []
    if not os.path.isdir(root):
        return found
    for dirpath, _, filenames in os.walk(root):
        for name in filenames:
            path = os.path.join(dirpath, name)
            if os.path.isfile(path):
                found.append(path)
    return found

def load_json(path):
    try:
        with open(path, "r", encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, json.JSONDecodeError):
        return None

def harvest_names(node, found):
    if isinstance(node, dict):
        name = None
        for key in ("suggestedHumanReadableName", "name", "attachmentName"):
            value = node.get(key)
            if isinstance(value, str) and value:
                name = value
                break
        filename = None
        for key in ("exportedFileName", "filename", "fileName", "path"):
            value = node.get(key)
            if isinstance(value, str) and value:
                filename = os.path.basename(value)
                break
        if name and filename:
            found[filename] = os.path.splitext(name)[0]
        for value in node.values():
            harvest_names(value, found)
    elif isinstance(node, list):
        for value in node:
            harvest_names(value, found)

name_by_file = {}
for path in walk_files(raw) + walk_files(bundle):
    if path.endswith("manifest.json") or path.endswith(".json"):
        payload = load_json(path)
        if payload is not None:
            harvest_names(payload, name_by_file)

print("Attachment name map:")
print(json.dumps(name_by_file, indent=2, sort_keys=True))
if not name_by_file:
    for path in walk_files(raw):
        if path.endswith(".json"):
            print(f"--- {path} ---")
            try:
                with open(path, "r", encoding="utf-8") as handle:
                    print(handle.read()[:4000])
            except OSError as error:
                print(error)

pngs = []
seen = set()
for root in (raw, bundle):
    for path in walk_files(root):
        if not is_png(path):
            continue
        key = os.path.realpath(path)
        if key in seen:
            continue
        seen.add(key)
        pngs.append(path)

print(f"Found {len(pngs)} PNG payloads")
for path in pngs:
    print(f"  {path}")

copied = {}
for path in pngs:
    base = os.path.basename(path)
    stem = name_by_file.get(base) or name_by_file.get(os.path.splitext(base)[0]) or os.path.splitext(base)[0]
    stem = os.path.splitext(stem)[0]
    if stem not in expected and not any(token in stem for token in expected):
        # Keep unnamed exports only when the filename itself carries a screen name.
        matched = next((token for token in expected if token in base or token in stem), None)
        if matched is None:
            continue
        stem = matched
    else:
        stem = next((token for token in expected if token in stem or token in base), stem)
    target = os.path.join(dest, f"{stem}.png")
    if stem in copied:
        continue
    shutil.copy2(path, target)
    copied[stem] = target
    print(f"Wrote {target}")

missing = [name for name in expected if name not in copied]
if missing:
    print("Missing screenshots: " + ", ".join(missing))
    print("Raw export tree:")
    for path in sorted(walk_files(raw)):
        print(f"  {path}")
    sys.exit(1)

print("Screenshot export complete")
PY
