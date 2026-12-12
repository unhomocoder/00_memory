#!/usr/bin/env bash
# Archive, restore and list iclaw projects.
#
# Usage: archive.sh move    <project_dir> "<where the work went, one line>"
#        archive.sh restore <archived_project_dir>
#        archive.sh index   <parent_dir>      rebuild <parent_dir>/_archive/_index.md
#        archive.sh list    <dir>             every archived project under <dir>
#
# Archiving moves a project folder, whole, into its parent's _archive/ folder. Nothing
# is deleted and nothing inside it is rewritten except three frontmatter lines in its
# LONGTERM.md. The parent's branch row is marked `archived <date>`, and
# _archive/_index.md is rebuilt so there is one place that says what is archived.
set -u
cmd="${1:?usage: archive.sh move|restore|index|list <dir> [note]}"
T="${2:?usage: archive.sh $cmd <dir>}"
today=$(date +%Y-%m-%d)

fm() { sed -n '/^---\r\?$/,/^---\r\?$/p' "$1" 2>/dev/null | tr -d '\r' | sed -n "s/^$2: *//p" | head -1; }
abs() { (cd "$1" 2>/dev/null && pwd); }

# Set key: value lines in a file's frontmatter (replace or add), keeping line endings.
# An empty value removes the key.
set_fm() {
  f="$1"; shift
  awk -v kv="$*" '
    BEGIN { n = split(kv, a, "\034"); for (i = 1; i <= n; i += 2) { val[a[i]] = a[i+1]; want[a[i]] = 1 } }
    { cr = sub(/\r$/, "") ? "\r" : "" }
    NR == 1 && $0 == "---" { infm = 1; print $0 cr; next }
    infm && $0 == "---" {
      for (k in want) if (!(k in seen) && val[k] != "") print k ": " val[k] cr
      infm = 0; print $0 cr; next }
    infm { k = $0; sub(/:.*/, "", k)
           if (k in want) { seen[k] = 1; if (val[k] != "") print k ": " val[k] cr; next } }
    { print $0 cr }' "$f" > "$f.tmp" && mv "$f.tmp" "$f"
}
kv() { local out="" sep=""; while [ $# -gt 0 ]; do out="$out$sep$1"$'\034'"$2"; sep=$'\034'; shift 2; done; printf '%s' "$out"; }

# Set the Status cell of a branch row in the parent's LONGTERM.md and add a note to
# its last cell. Prints "row" when a row was changed.
set_row() {
  lt="$1"; name="$2"; status="$3"; note="$4"
  [ -f "$lt" ] || return 0
  awk -F'|' -v OFS='|' -v name="$name" -v status="$status" -v note="$note" '
    { cr = sub(/\r$/, "") ? "\r" : "" }
    /^## Branches of this project/ { b = 1 }
    /^## / && !/^## Branches of this project/ { b = 0 }
    b && /^\|/ { br = $2; gsub(/^ +| +$/, "", br)
      if (br == name && NF >= 6) {
        $4 = " " status " "
        last = $(NF-1); sub(/ +$/, "", last); $(NF-1) = last " " note " "
        changed = 1 } }
    { print $0 cr }
    END { if (changed) print "row" > "/dev/stderr" }' "$lt" > "$lt.tmp" && mv "$lt.tmp" "$lt"
}

build_index() {
  P="$1"; A="$P/_archive"; [ -d "$A" ] || return 0
  {
    echo "# Archive Index — $(basename "$P")"
    echo
    echo "generated: $today · method: archive.sh"
    echo
    echo "View over \`_archive/\`. The folders are the source; rebuild with"
    echo "\`scripts/archive.sh index\`. An archived project is complete and readable where it"
    echo "is. Relative paths inside its files were written from its original location."
    echo
    echo "| Project | Archived | Was at | What it was | Where the work went |"
    echo "|---|---|---|---|---|"
    for d in "$A"/*/; do
      d="${d%/}"; [ -f "$d/CLAUDE.md" ] || continue
      lt="$d/_memory/LONGTERM.md"
      when=$(fm "$lt" archived);       [ -n "$when" ] || when="—"
      from=$(fm "$lt" archived_from);  [ -n "$from" ] || from="—"
      note=$(fm "$lt" archived_note);  [ -n "$note" ] || note="—"
      what=$(awk '/^## What This Project Is/{p=1;next} /^## /{p=0} p' "$lt" 2>/dev/null \
             | tr -d '\r' | grep -v '^[[:space:]]*$' | tr '\n' ' ' | sed 's/|/\//g' | cut -c1-160)
      [ -n "$what" ] || what="—"
      echo "| $(basename "$d") | $when | \`$from\` | $what | $note |"
    done
  } > "$A/_index.md"
}

case "$cmd" in
move)
  B=$(abs "$T") || { echo "no such folder: $T"; exit 1; }
  note="${3:-}"; [ -n "$note" ] || { echo "say where the work went: archive.sh move <dir> \"<one line>\""; exit 1; }
  [ -f "$B/CLAUDE.md" ] || { echo "not an iclaw project (no CLAUDE.md): $B"; exit 1; }
  P=$(dirname "$B"); name=$(basename "$B")
  case "$P" in */_archive) echo "already archived: $B"; exit 1 ;; esac
  [ -e "$P/_archive/$name" ] && { echo "$P/_archive/$name already exists"; exit 1; }
  open=""
  for s in "$B"/_memory/sessions/*.md; do
    [ -e "$s" ] || continue
    [ "$(fm "$s" status)" = "sealed" ] || open="$open $(basename "$s")"
  done
  if [ -n "$open" ]; then
    echo "not archived: unsealed session file(s):$open"
    echo "another conversation may be using them. Ask the user to seal them first."
    exit 2
  fi
  mkdir -p "$P/_archive" && mv "$B" "$P/_archive/$name" || { echo "move failed"; exit 1; }
  lt="$P/_archive/$name/_memory/LONGTERM.md"
  [ -f "$lt" ] && set_fm "$lt" "$(kv status archived archived "$today" archived_from "$(basename "$P")/$name" archived_note "$note")"
  r=$(set_row "$P/_memory/LONGTERM.md" "$name" "archived $today" "Archived to \`_archive/$name\`: $note" 2>&1)
  build_index "$P"
  echo "archived: $name -> $(basename "$P")/_archive/$name"
  [ "$r" = "row" ] && echo "parent branch row marked 'archived $today'" \
                   || echo "NOTE: no branch row for $name in the parent's LONGTERM.md; nothing marked there"
  echo "index: $(basename "$P")/_archive/_index.md"
  ;;
restore)
  B=$(abs "$T") || { echo "no such folder: $T"; exit 1; }
  A=$(dirname "$B"); name=$(basename "$B")
  case "$A" in */_archive) ;; *) echo "not inside an _archive/ folder: $B"; exit 1 ;; esac
  P=$(dirname "$A")
  [ -e "$P/$name" ] && { echo "$P/$name already exists"; exit 1; }
  mv "$B" "$P/$name" || { echo "move failed"; exit 1; }
  lt="$P/$name/_memory/LONGTERM.md"
  [ -f "$lt" ] && set_fm "$lt" "$(kv status active archived "" archived_from "" archived_note "")"
  set_row "$P/_memory/LONGTERM.md" "$name" "active" "Restored from \`_archive/\` $today." 2>/dev/null
  build_index "$P"
  echo "restored: $name -> $(basename "$P")/$name"
  ;;
index)
  P=$(abs "$T") || { echo "no such folder: $T"; exit 1; }
  build_index "$P"; echo "index: $P/_archive/_index.md"
  ;;
list)
  R=$(abs "$T") || { echo "no such folder: $T"; exit 1; }
  n=0
  while IFS= read -r a; do
    for d in "$a"/*/; do
      d="${d%/}"; [ -f "$d/CLAUDE.md" ] || continue
      [ -n "$(fm "$d/CLAUDE.md" project)" ] || continue
      lt="$d/_memory/LONGTERM.md"; n=$((n + 1))
      when=$(fm "$lt" archived); [ -n "$when" ] || when="before archive.sh"
      note=$(fm "$lt" archived_note); [ -n "$note" ] || note="(no note recorded)"
      printf "%-18s %s\n      %s\n" "$when" "${d#$R/}" "$note"
    done
  done < <(find "$R" \( -name output -o -name input -o -name .git -o -name node_modules -o -name .venv -o -name work \) -prune \
             -o -type d -name _archive -print 2>/dev/null | sort)
  echo "$n archived project(s) under $R"
  ;;
*) echo "usage: archive.sh move|restore|index|list <dir> [note]"; exit 1 ;;
esac
