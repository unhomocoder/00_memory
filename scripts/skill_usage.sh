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
# Two forms: the Skill tool call an agent makes, and a /name the user typed. Both are
# read from the record that carries them, so a transcript that merely quotes a skill
# name (this report, for one) is not counted.
# The date is the record's own timestamp. A file's date is not usable: the app touches
# old transcripts, which makes last month's use look like today's. A resumed or forked
# session copies earlier records into a new file, so each use is counted once, by its id.
PYTHONUTF8=1 python - "$T" "$days" "$name" > "$tmp" <<'EOF' || { echo "skill_usage: python failed" >&2; rm -f "$tmp"; exit 1; }
import datetime, json, os, re, sys
T, days, name = sys.argv[1], int(sys.argv[2]), sys.argv[3]
since = datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=days)
typed = re.compile(r'\s*<command-message>%s:([a-z-]+)</command-message>' % re.escape(name))
seen = set()
for root, _, files in os.walk(T):
    for fn in files:
        if not fn.endswith('.jsonl'): continue
        f = os.path.join(root, fn)
        try:
            # a file last written before the window cannot hold a record inside it
            if os.path.getmtime(f) < since.timestamp(): continue
            lines = open(f, encoding='utf-8', errors='replace')
        except OSError: continue
        with lines:
            for line in lines:
                if name + ':' not in line: continue
                try:
                    r = json.loads(line)
                    ts = datetime.datetime.fromisoformat(r['timestamp'].replace('Z', '+00:00'))
                    c = r['message']['content']
                except (ValueError, KeyError, TypeError, AttributeError): continue
                if ts < since: continue
                hits = []
                if isinstance(c, str):
                    m = typed.match(c)
                    if m: hits.append((m.group(1), 'user', r.get('uuid')))
                elif isinstance(c, list):
                    for b in c:
                        if isinstance(b, dict) and b.get('type') == 'tool_use' and b.get('name') == 'Skill':
                            k = str((b.get('input') or {}).get('skill', ''))
                            if k.startswith(name + ':'): hits.append((k[len(name)+1:], 'agent', b.get('id')))
                for skill, how, i in hits:
                    if i:
                        if i in seen: continue
                        seen.add(i)
                    print(skill, how, ts.astimezone().strftime('%Y-%m-%d'))
EOF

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
