#!/usr/bin/env bash
# Count how often each of this plugin's skills was invoked, from session transcripts.
#
# Usage: skill_usage.sh [days] [transcripts_dir]
#        days             look back this many days (default 56 = eight weeks)
#        transcripts_dir  default ~/.claude/projects
#
# It reads transcripts on this machine only. Sessions whose transcripts are stored
# elsewhere (Cowork runs in its own environment) are not counted, so a zero here means
# "not seen in these transcripts", not "never used". Every skill in skills/ is listed,
# including those with no use, because the unused ones are the point of the report.
set -u
days="${1:-56}"
T="${2:-$HOME/.claude/projects}"
PLUGIN="$(cd "$(dirname "$0")/.." && pwd)"
name=$(sed -n 's/.*"name": *"\([^"]*\)".*/\1/p' "$PLUGIN/.claude-plugin/plugin.json" | head -1)
[ -d "$T" ] || { echo "no transcripts folder: $T"; exit 1; }

tmp=$(mktemp)
# Two forms: the Skill tool call an agent makes, and a /name the user typed.
# Both patterns are anchored to the record that carries them, so a transcript that
# merely quotes a skill name (this report, for one) is not counted.
find "$T" -name '*.jsonl' -mtime "-$days" -print0 2>/dev/null | while IFS= read -r -d '' f; do
  d=$(date -r "$f" +%Y-%m-%d)
  grep -oE "\"name\":\"Skill\",\"input\":\\{\"skill\":\"$name:[a-z-]+" "$f" 2>/dev/null \
    | sed -E "s/.*\"skill\":\"$name:([a-z-]+)/\\1 agent $d/"
  grep -oE "\"content\":\"<command-message>$name:[a-z-]+</command-message>" "$f" 2>/dev/null \
    | sed -E "s/.*$name:([a-z-]+)<.*/\\1 user $d/"
done > "$tmp"

files=$(find "$T" -name '*.jsonl' -mtime "-$days" 2>/dev/null | wc -l)
echo "Skill use, last $days days — $files transcript file(s) under $T"
echo "(this machine's transcripts only; Cowork sessions are not included)"
echo
printf "%-20s %7s %7s  %s\n" "skill" "agent" "typed" "last seen"
for s in "$PLUGIN"/skills/*/; do
  s=$(basename "$s")
  a=$(awk -v s="$s" '$1==s && $2=="agent"' "$tmp" | wc -l)
  u=$(awk -v s="$s" '$1==s && $2=="user"' "$tmp" | wc -l)
  last=$(awk -v s="$s" '$1==s {print $3}' "$tmp" | sort | tail -1)
  printf "%-20s %7d %7d  %s\n" "$s" "$a" "$u" "${last:-—}"
done | sort -k2,2nr -k3,3nr
rm -f "$tmp"
echo
echo "agent = invoked by a session on its own or at the user's request; typed = /$name:<skill> typed by the user."
