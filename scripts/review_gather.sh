#!/usr/bin/env bash
# Gather the inputs for a usage review into one file. It reads; it changes nothing
# except the file it writes.
#
# Usage: review_gather.sh [days] [out_dir]
#        days     look back this many days (default 7)
#        out_dir  default <workspace>/_reviews/<today>, where <workspace> is the folder
#                 that holds this plugin's folder
#
# Writes <out_dir>/inputs.md and prints its path. The file holds what the user typed
# in Claude Code sessions on this machine, the session files projects wrote (and any left
# unsealed for over a week), skill use,
# the checker's findings and the plugin's own state. It contains the user's own words,
# so it is written outside the plugin repository and is never committed.
#
# Cowork keeps its transcripts elsewhere; Cowork work shows up here only through the
# session files its projects wrote.
set -u
days="${1:-7}"
PLUGIN="$(cd "$(dirname "$0")/.." && pwd)"
# Python on Windows needs drive paths (D:/...), not Git Bash ones (/d/...).
command -v cygpath >/dev/null 2>&1 && PLUGIN="$(cygpath -m "$PLUGIN")"
W="$(dirname "$PLUGIN")"
today=$(date +%Y-%m-%d)
out="${2:-$W/_reviews/$today}"
mkdir -p "$out" || exit 1
F="$out/inputs.md"
export PYTHONUTF8=1
export REVIEW_OUT="$out"

projects() {
  find "$W" -maxdepth 4 \( -name _archive -o -name output -o -name input -o -name work -o -name .git \
       -o -name node_modules -o -name .venv -o -name _reviews -o -path "$PLUGIN" \) -prune \
       -o -name CLAUDE.md -print 2>/dev/null | sort | while IFS= read -r c; do
    grep -q '^protocol:' "$c" 2>/dev/null && dirname "$c"
  done
}

{
echo "# Review inputs — $today, last $days days"
echo
echo "Gathered by \`scripts/review_gather.sh\`. Counts cover this machine only."
echo
echo "## Plugin state"
echo
ver=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$PLUGIN/.claude-plugin/plugin.json" | head -1)
echo "- Repository version: $ver, branch \`$(git -C "$PLUGIN" rev-parse --abbrev-ref HEAD 2>/dev/null)\`, uncommitted files: $(git -C "$PLUGIN" status --short 2>/dev/null | wc -l | tr -d ' ')"
inst=$(python - <<'EOF' 2>/dev/null
import json,os
p=os.path.expanduser('~/.claude/plugins/installed_plugins.json')
d=json.load(open(p,encoding='utf-8')).get('plugins',{})
for k,v in d.items():
    if k.startswith('iclaw@'):
        for e in (v if isinstance(v,list) else [v]):
            print(e.get('version','?'), (e.get('gitCommitSha') or '')[:7])
EOF
)
echo "- Installed for Claude Code: ${inst:-not found}"
echo "- Commits in the window:"
git -C "$PLUGIN" log --since="$days days ago" --format='  - %ad %h %s' --date=short 2>/dev/null | cut -c1-140
pend=$(git -C "$PLUGIN" branch --list 'review/*' --format='%(refname:short)' 2>/dev/null | tr '\n' ' ')
echo "- Review branches not yet settled: ${pend:-none}"
echo
echo "## Skill use, last 56 days"
echo
echo '```'
bash "$PLUGIN/scripts/skill_usage.sh" 56
echo '```'
echo
echo "## Checker, all live projects"
echo
n=0
while IFS= read -r d; do
  n=$((n+1))
  r=$(bash "$PLUGIN/scripts/validate_project.sh" "$d" 2>&1 | grep -E '^(FAIL|WARN|NOTE)' | cut -c1-220)
  [ -n "$r" ] && { echo "**${d#$W/}**"; echo; echo "$r" | sed 's/^/- /'; echo; }
done < <(projects)
echo "$n live project(s) checked. A project not named above reported nothing."
echo
echo "## Rebuildable folders over 10 MB"
echo
any=0
while IFS= read -r d; do
  t=$(bash "$PLUGIN/scripts/debloat.sh" "$d" 2>/dev/null | sed -n 's/^ *total: \([0-9.]*\) MB in \([0-9]*\) folder.*/\1 \2/p' | head -1)
  mb=${t%% *}; [ -n "$mb" ] && [ "${mb%.*}" -ge 10 ] 2>/dev/null && { echo "- ${d#$W/}: $mb MB in ${t##* } folder(s)"; any=1; }
done < <(projects)
[ "$any" = 0 ] && echo "None."
echo
} > "$F"

projects > "$out/.projects.tmp"
python - "$days" "$W" "$out/.projects.tmp" >> "$F" <<'EOF'
import json, os, re, sys, glob, datetime, collections
days=int(sys.argv[1]); W=sys.argv[2]; projs=[l.strip() for l in open(sys.argv[3],encoding='utf-8') if l.strip()]
now=datetime.datetime.now(datetime.timezone.utc); since=now-datetime.timedelta(days=days)
MAXP=500      # characters kept of one prompt
SKIP=('<command-','<local-command','<task-notification','<side-sessions-event','<ci-monitor-event',
      'This session is being continued','[Request interrupted','Caveat:',
      '<scheduled-task','[SCHEDULED TASK')   # a scheduler's stored prompt, not something typed

def typed_only(c):
    """What the user wrote, without what the app wraps around it. The wrapping is longer
    than MAXP, so left in place it hides the message."""
    m=re.search(r'=== BEGIN ARTIFACT COMMENT (\w+) ===\n(.*?)\n=== END ARTIFACT COMMENT \1 ===',c,re.S)
    if m and c.lstrip().startswith('[Artifact comment sent to Claude]'):
        return '(artifact comment) '+re.sub(r'^> ?','',m.group(2),flags=re.M).strip()
    c=re.sub(r'<(system-reminder|artifact-view-context)\b[^>]*>.*?</\1>','',c,flags=re.S)
    return re.sub(r'<artifact-content-authored-by-others\s*/>','',c).strip()

# ---- session files the projects wrote
print('## Session files dated in the window\n')
print('Includes projects now in an `_archive/` folder; their path shows it.\n')
print('| Project | File | Work | Status |'); print('|---|---|---|---|')
rows=0
# A project archived during the week still did its work in the week. Its folder is now
# under a live project's (or the workspace's) _archive/, so look there as well.
arch=[]
for d in [W]+projs:
    for c in sorted(glob.glob(os.path.join(d,'_archive','*','CLAUDE.md'))):
        try:
            if re.search(r'^protocol:',open(c,encoding='utf-8',errors='replace').read(1500),re.M): arch.append(os.path.dirname(c))
        except OSError: pass
for d in projs+arch:
    for f in sorted(glob.glob(os.path.join(d,'_memory','sessions','*.md'))):
        m=re.match(r'(\d{4})_(\d{2})_(\d{2})_',os.path.basename(f))
        if not m: continue
        dt=datetime.datetime(*map(int,m.groups()),tzinfo=datetime.timezone.utc)
        if dt < since-datetime.timedelta(days=1): continue
        head=open(f,encoding='utf-8',errors='replace').read(600)
        g=lambda k:(re.search(r'^%s:\s*(.+)$'%k,head,re.M) or [None,''])[1].strip()
        print(f"| {os.path.relpath(d,W).replace(os.sep,'/')} | {os.path.basename(f)} | {g('work') or '—'} | {g('status')} |"); rows+=1
if not rows: print('| — | none | | |')
print()

# ---- unsealed session files nobody has written to for more than a week, whatever their date
print('## Sessions unsealed for more than a week\n')
stale=[]
for d in projs:
    for f in sorted(glob.glob(os.path.join(d,'_memory','sessions','*.md'))):
        try:
            if not re.search(r'^status:\s*active\s*$',open(f,encoding='utf-8',errors='replace').read(600),re.M): continue
            w=datetime.datetime.fromtimestamp(os.path.getmtime(f),datetime.timezone.utc)
        except OSError: continue
        if (now-w).days > 7:
            stale.append(f"- {os.path.relpath(d,W).replace(os.sep,'/')}: {os.path.basename(f)}, last written {w.astimezone().strftime('%Y-%m-%d')}")
print('\n'.join(stale) if stale else 'None.')
print()

# ---- what the user typed in Claude Code
T=os.path.expanduser('~/.claude/projects')
home={}; by=collections.defaultdict(list); sess=collections.defaultdict(set); surf=collections.Counter()
# A resumed or forked session copies earlier records into a new transcript under a new
# session id. Each record keeps its uuid, so a message is counted once, under the
# transcript that had it first (oldest file first).
seen=set()
# A fork can also write the message again under a new uuid a moment later, so the same
# text within a few seconds is one message too.
near={}
# The previous review already showed everything typed before its inputs were written.
# When that is inside the window (this run is late, or a review was run by hand), start
# the typed messages there instead, so nothing is shown twice.
msg_since=since; prev=None
me=os.path.normcase(os.path.abspath(os.environ.get('REVIEW_OUT','')))
for q in glob.glob(os.path.join(W,'_reviews','*','inputs.md')):
    if os.path.normcase(os.path.abspath(os.path.dirname(q)))==me: continue
    try: w=datetime.datetime.fromtimestamp(os.path.getmtime(q),datetime.timezone.utc)
    except OSError: continue
    if w>msg_since: msg_since=prev=w
def mtime(f):
    try: return os.path.getmtime(f)
    except OSError: return 0
for f in sorted(glob.glob(os.path.join(T,'*','*.jsonl')), key=mtime):
    try:
        if datetime.datetime.fromtimestamp(os.path.getmtime(f),datetime.timezone.utc) < since: continue
    except OSError: continue
    for line in open(f,encoding='utf-8',errors='replace'):
        if '"type":"user"' not in line: continue
        try: r=json.loads(line)
        except Exception: continue
        if r.get('type')!='user' or r.get('isSidechain') or r.get('isCompactSummary') or r.get('isMeta') or 'toolUseResult' in r: continue
        c=r.get('message',{}).get('content')
        if isinstance(c,list):
            if any(b.get('type')=='tool_result' for b in c if isinstance(b,dict)): continue
            c=' '.join(b.get('text','') for b in c if isinstance(b,dict) and b.get('type')=='text')
        if not isinstance(c,str): continue
        c=typed_only(c)
        if not c or c.startswith(SKIP): continue
        try: ts=datetime.datetime.fromisoformat(r.get('timestamp','').replace('Z','+00:00'))
        except Exception: continue
        if ts < msg_since: continue
        u=r.get('uuid')
        if u:
            if u in seen: continue
            seen.add(u)
        k=' '.join(c.split())
        if k in near and abs((ts-near[k]).total_seconds()) < 10: continue
        near[k]=ts
        cwd=(r.get('cwd') or '?').replace('\\','/')
        cwd=home.setdefault(r.get('sessionId',''),cwd)   # a session counts under the folder it started in
        by[cwd].append((ts,r.get('sessionId',''),c)); sess[cwd].add(r.get('sessionId','')); surf[r.get('entrypoint','?')]+=1
total=sum(len(v) for v in by.values())
print('## What the user typed in Claude Code\n')
print(f"{total} message(s) in {sum(len(s) for s in sess.values())} session(s) across {len(by)} folder(s). "
      f"By surface: {', '.join(f'{k} {v}' for k,v in surf.most_common()) or 'none'}. "
      f"Each message is cut at {MAXP} characters; the transcripts under `~/.claude/projects` hold the rest.\n")
if prev:
    print(f"Starts at {prev.astimezone().strftime('%a %m-%d %H:%M')}, when the previous review's inputs were written; earlier messages were shown there.\n")
for cwd in sorted(by, key=lambda k:-len(by[k])):
    print(f"### {cwd} — {len(by[cwd])} message(s), {len(sess[cwd])} session(s)\n")
    last=None
    for ts,sid,c in sorted(by[cwd]):
        if sid!=last: print(f"- _session {sid[:8]}, {ts.astimezone().strftime('%a %m-%d %H:%M')}_"); last=sid
        c=' '.join(c.split())
        print('  - '+(c[:MAXP]+(' …' if len(c)>MAXP else '')))
    print()
EOF
rm -f "$out/.projects.tmp"
echo "$F"
