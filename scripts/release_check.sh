#!/usr/bin/env bash
# Release gate. Run before every commit that is meant to be pushed as a release.
#
# Usage: release_check.sh [workspace_dir]
#        workspace_dir  the folder holding the iclaw projects (default: the plugin's parent)
#
# Exit 0 = safe to release. Exit 1 = do not release; the lines marked BLOCK say why.
#
# What it guards: installs take a release only when `version` in plugin.json changes,
# and with auto-update on, a release reaches every project with nobody watching. So a
# release must (1) carry a new version and a changelog row, (2) not break its own
# scripts or skills, and (3) not make a project fail that passed under the version
# already released. A project that already failed before is reported, not blocking:
# that is the project's condition, not something this release did.
set -u
PLUGIN="$(cd "$(dirname "$0")/.." && pwd)"
W="${1:-$(dirname "$PLUGIN")}"
W="$(cd "$W" && pwd)" || { echo "no such folder: ${1:-}"; exit 1; }
block=0
export MSYS_NO_PATHCONV=1   # Git Bash on Windows would rewrite "origin/main:path" otherwise
B() { echo "BLOCK: $1"; block=1; }
ok() { echo "ok:    $1"; }
cd "$PLUGIN" || exit 1

ver() { sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' | head -1; }
new=$(ver < .claude-plugin/plugin.json)
base=""
if git rev-parse --verify -q origin/main >/dev/null 2>&1; then
  base=$(git show origin/main:.claude-plugin/plugin.json 2>/dev/null | ver)
  if [ -z "$(git status --porcelain)" ] && [ -z "$(git log origin/main..HEAD --oneline)" ]; then
    ok "nothing to release: working tree matches origin/main ($base)"
  elif [ "$new" = "$base" ]; then
    B "version is still $base; installs ignore a push without a version bump"
  else
    ok "version $base -> $new"
  fi
else
  echo "note:  no origin/main to compare against; version and regression checks are skipped"
fi
grep -q "plugin $new " CHANGELOG.md && ok "CHANGELOG.md has a row for $new" || B "CHANGELOG.md has no row for plugin $new"

for s in scripts/*.sh; do bash -n "$s" 2>/dev/null || B "$s does not parse"; done
[ "$block" -eq 0 ] && ok "scripts parse"
for d in skills/*/; do
  f="$d/SKILL.md"
  [ -f "$f" ] || { B "${d%/} has no SKILL.md"; continue; }
  head -5 "$f" | tr -d '\r' | grep -q "^name: $(basename "$d")\$" || B "$f: frontmatter name does not match its folder"
  head -8 "$f" | grep -q '^description:' || B "$f: no description"
done
ok "$(ls -d skills/*/ | wc -l) skill folder(s) checked"
if bash scripts/reader_rules.sh check >/dev/null 2>&1; then ok "reader rules in sync"; else B "reader rules out of sync (scripts/reader_rules.sh sync)"; fi

# The validator of the version already released, for telling a regression from a
# failure that was there before.
old=""
if [ -n "$base" ]; then
  old=$(mktemp); git show origin/main:scripts/validate_project.sh > "$old" 2>/dev/null || { rm -f "$old"; old=""; }
fi
n=0; reg=0; pre=0
while IFS= read -r c; do
  d=$(dirname "$c")
  head -12 "$c" | tr -d '\r' | grep -q '^protocol: iclaw/' || continue
  n=$((n + 1))
  out=$(bash scripts/validate_project.sh "$d" 2>&1) && continue
  why=$(printf '%s\n' "$out" | grep '^FAIL' | head -2 | tr '\n' ' ')
  if [ -n "$old" ] && ! bash "$old" "$d" >/dev/null 2>&1; then
    pre=$((pre + 1)); echo "note:  ${d#$W/} already failed under $base: $why"
  else
    reg=$((reg + 1)); B "${d#$W/} passes under ${base:-the released version} and fails now: $why"
  fi
done < <(find "$W" -maxdepth 4 \( -name _archive -o -name output -o -name input -o -name work -o -name .git \
           -o -name node_modules -o -name .venv -o -path "$PLUGIN" \) -prune \
           -o -name CLAUDE.md -print 2>/dev/null | sort)
[ -n "$old" ] && rm -f "$old"
ok "$n live project(s) checked under $W: $reg newly failing, $pre failing before"

echo
if [ "$block" -eq 0 ]; then echo "RELEASE CHECK PASSED ($new)"; else echo "RELEASE CHECK FAILED — do not push"; fi
exit "$block"
