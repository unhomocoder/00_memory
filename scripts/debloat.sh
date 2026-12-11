#!/usr/bin/env bash
# Report, and optionally remove, what takes space in an iclaw project without being
# worth keeping.
#
# Usage: debloat.sh <project_dir>            report only, changes nothing
#        debloat.sh <project_dir> --apply    remove the rebuildable folders listed
#
# Scans output/ and work/ only. _memory/, _canon/ and input/ are never read or touched.
# --apply removes only folders that can be rebuilt by reinstalling or rerunning
# (virtual environments, caches, package folders). Superseded versions are listed for
# information and never deleted here: they are the user's revert points.
set -u
D="${1:?usage: debloat.sh <project_dir> [--apply]}"
APPLY=0; [ "${2:-}" = "--apply" ] && APPLY=1
[ -f "$D/CLAUDE.md" ] || { echo "not an iclaw project (no CLAUDE.md): $D"; exit 1; }

kb() { du -sk "$1" 2>/dev/null | cut -f1; }
mb() { awk -v k="$1" 'BEGIN { printf "%.1f MB", k/1024 }'; }

roots=()
[ -d "$D/output" ] && roots+=("$D/output")
[ -d "$D/work" ]   && roots+=("$D/work")
[ "${#roots[@]}" -gt 0 ] || { echo "nothing to scan: no output/ or work/ in $D"; exit 0; }

# --- 1. rebuildable folders ---------------------------------------------------
# -prune stops at the first match, so a cache inside a .venv is not listed twice.
echo "== Rebuildable folders (removed by --apply)"
total=0; n=0
while IFS= read -r p; do
  [ -n "$p" ] || continue
  k=$(kb "$p"); total=$((total + k)); n=$((n + 1))
  printf "  %10s  %s\n" "$(mb "$k")" "${p#$D/}"
  if [ "$APPLY" -eq 1 ]; then rm -rf -- "$p" && echo "              removed"; fi
done < <(find "${roots[@]}" -type d \( -name .venv -o -name venv -o -name __pycache__ \
           -o -name node_modules -o -name .pytest_cache -o -name .mypy_cache \
           -o -name .ruff_cache -o -name .ipynb_checkpoints \) -prune -print 2>/dev/null)
if [ "$n" -eq 0 ]; then echo "  none"; else echo "  total: $(mb "$total") in $n folder(s)"; fi

# --- 2. superseded versions (information only) --------------------------------
echo "== Superseded versions (kept; listed for information)"
find "$D/output" -mindepth 2 -maxdepth 2 2>/dev/null | awk -F/ '
  { name = $NF
    if (match(name, /_v[0-9]+(_draft|_final)?(\.[A-Za-z0-9]+)?$/)) {
      slug = substr(name, 1, RSTART - 1); sub(/^[0-9][0-9]_/, "", slug)
      rest = substr(name, RSTART + 2); v = rest + 0
      ext = name; if (!sub(/^.*\./, ".", ext)) ext = ""
      key = slug ext
      cnt[key]++; if (v > top[key]) top[key] = v
    } }
  END { c = 0; f = 0
        for (k in cnt) if (cnt[k] > 1) { c++; f += cnt[k] - 1 }
        if (c == 0) print "  none"
        else printf "  %d artifact(s) have earlier versions: %d superseded file(s) or folder(s)\n", c, f }'

# --- 3. where the space is -----------------------------------------------------
echo "== Largest folders"
for r in "${roots[@]}"; do
  find "$r" -mindepth 1 -maxdepth 2 -type d 2>/dev/null | while IFS= read -r p; do
    printf "%s\t%s\n" "$(kb "$p")" "${p#$D/}"
  done
done | sort -rn | head -6 | while IFS=$'\t' read -r k p; do
  [ "$k" -ge 1024 ] && printf "  %10s  %s\n" "$(mb "$k")" "$p"
done

if [ "$APPLY" -eq 1 ]; then
  echo "Applied: removed $n rebuildable folder(s), $(mb "$total")."
else
  echo "Report only. Nothing was changed. Rerun with --apply to remove the rebuildable folders."
fi
