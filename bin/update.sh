#!/usr/bin/env bash
# Moves bucket/echoclip.json to Echo's newest Stable: the fixed release vX.Y.Z and its SHA256SUMS.txt.
# Prints the new version, or nothing when it's already current.
set -euo pipefail
cd "$(dirname "$0")/.."
# with the workflow's token: without one, GitHub refuses the API on shared runners now and then (403)
auth=()
[ -n "${GH_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GH_TOKEN")
tag=$(curl -fsSL "${auth[@]}" "https://api.github.com/repos/Resister0/echoclip/releases?per_page=30" |
  python3 -c "import json,re,sys; print(next((r['tag_name'] for r in json.load(sys.stdin) if re.fullmatch(r'v[0-9]+(\.[0-9]+)+', r['tag_name']) and not r['prerelease'] and not r['draft']), ''))")
[ -n "$tag" ] || { echo "no fixed release found" >&2; exit 1; }
v=${tag#v}
cur=$(python3 -c "import json; print(json.load(open('bucket/echoclip.json'))['version'])")
[ "$v" = "$cur" ] && exit 0
sum=$(curl -fsSL "https://github.com/Resister0/echoclip/releases/download/$tag/SHA256SUMS.txt" | awk '$2 == "Echo-Windows-portable.zip" {print $1}')
[ -n "$sum" ] || { echo "no checksum for the portable zip in $tag" >&2; exit 1; }
python3 - "$v" "$sum" <<'P'
import json, sys
v, s = sys.argv[1], sys.argv[2]
m = json.load(open("bucket/echoclip.json"))
m["version"] = v
a = m["architecture"]["64bit"]
a["url"] = f"https://github.com/Resister0/echoclip/releases/download/v{v}/Echo-Windows-portable.zip"
a["hash"] = s
open("bucket/echoclip.json", "w").write(json.dumps(m, indent=4) + "\n")
P
echo "$v"
