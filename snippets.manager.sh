#!/usr/bin/env bash
# snippets.manager.sh: fuzzy snippet picker for ~/.config/snippets/*.md
#
# Usage (through the `snip` zsh function in ~/.zshrc):
#   snip            pick a snippet
#   snip git        start with "git" in the search
#
# Keys:
#   Enter        copy the snippet to the clipboard
#   Alt-Enter    put the snippet on the zsh command line (via `snip`)
#   Ctrl-O       edit the snippet (file at its line)    Ctrl-F  edit the whole file
#   Alt-N        new snippet in the current file         Ctrl-R  reload
#   Ctrl-/       toggle preview    Ctrl-J/K  scroll preview    Tab/S-Tab, Ctrl-N/P  move
#
# File format (unchanged):
#   #### TAG Title            title line (TAG = GIT, VIM, SYSTEM...)
#   ## comment                notes: shown in the preview, never copied
#   command lines             what gets copied
#   (two blank lines, or the next #### title, end a snippet)
#
# Internal modes (used by fzf): --list | --preview FILE LINE | --code FILE LINE | --new FILE
# --dump: every snippet in one pass, for the Raycast extension (raycast_snip).
# Compatible with macOS /bin/bash 3.2 (no associative arrays).

DIR="${SNIPPETS_DIR:-$HOME/.config/snippets}"
SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"

# ---------------------------------------------------------------- style --
# Rose Pine palette (truecolor)
rgb() { printf '\033[38;2;%sm' "$1"; }
C_TEXT=$(rgb "224;222;244"); C_SUBTLE=$(rgb "144;140;170"); C_MUTED=$(rgb "110;106;134")
C_LOVE=$(rgb "235;111;146"); C_GOLD=$(rgb "246;193;119"); C_ROSE=$(rgb "235;188;186")
C_PINE=$(rgb "49;116;143");  C_FOAM=$(rgb "156;207;216"); C_IRIS=$(rgb "196;167;231")
C_BLUE=$(rgb "122;162;247")   # bright blue (Tokyo Night): preview titles
BOLD=$'\033[1m'; ITALIC=$'\033[3m'; RESET=$'\033[0m'

# Category = file name without "snippets_" and ".md": snippets_git.md -> git
category() { local b; b=$(basename "$1" .md); echo "${b#snippets_}"; }

icon() {
  case "$1" in
    git) echo "" ;;     vim) echo "" ;;   system) echo "" ;;
    find) echo "" ;;   nuke) echo "" ;; rv) echo "" ;;
    sg) echo "" ;;       mgl) echo "" ;;   vfx) echo "" ;;
    *) echo "" ;;
  esac
}

color() {
  case "$1" in
    git) echo "$C_LOVE" ;;   vim) echo "$C_FOAM" ;;  system) echo "$C_GOLD" ;;
    find) echo "$C_IRIS" ;;  nuke|vfx|rv) echo "$C_ROSE" ;;
    *) echo "$C_PINE" ;;
  esac
}

# bat syntax for the preview
lang() {
  case "$1" in
    vim) echo "vim" ;; nuke) echo "tcl" ;; sg) echo "md" ;; *) echo "bash" ;;
  esac
}

# ---------------------------------------------------------------- parse --
# One line per snippet: FILE<TAB>LINE<TAB>colored TAG<TAB>title
# TAG = first word of the title when upper case (SYSTEM, GIT, VIM...) or equal
# to the file category; otherwise the file category. It is dropped from the title.
TAGS="git vim system find nuke rv sg mgl vfx"
list() {
  local f cat map t
  map=""
  for t in $TAGS; do map="$map$t=$(color "$t")$(icon "$t")|"; done
  map="$map*=$(color other)$(icon other)"
  for f in "$DIR"/*.md; do
    [ -f "$f" ] || continue
    cat=$(category "$f")
    awk -v file="$f" -v cat="$cat" -v map="$map" -v reset="$RESET" '
      BEGIN { n = split(map, m, "|"); for (i = 1; i <= n; i++) { k = substr(m[i], 1, index(m[i], "=") - 1); P[k] = substr(m[i], index(m[i], "=") + 1) } }
      /^#### / {
        t = substr($0, 6); split(t, w, " ")
        if (w[1] != "" && (w[1] == toupper(w[1]) || tolower(w[1]) == cat)) { tag = w[1]; sub(/^[^ ]+ */, "", t) }
        else tag = cat
        if (t == "") t = "(untitled)"
        k = tolower(tag); pre = (k in P) ? P[k] : P["*"]
        printf "%s\t%d\t%s %-6s%s\t%s\n", file, NR, pre, toupper(tag), reset, t
      }' "$f"
  done
}

# TAG of the snippet at LINE (same rule as list), lower case
tag_of() {
  awk -v start="$2" -v cat="$(category "$1")" 'NR == start {
    split(substr($0, 6), w, " ")
    if (w[1] != "" && (w[1] == toupper(w[1]) || tolower(w[1]) == cat)) print tolower(w[1]); else print cat
    exit }' "$1"
}

# Lines of the snippet whose title is at LINE. MODE: code | notes | title
snippet() {
  awk -v start="$2" -v mode="$3" '
    NR == start { title = substr($0, 6); next }
    NR < start { next }
    /^#### / { exit }
    {
      if ($0 ~ /^[ \t]*$/) { if (blank) exit; blank = 1 } else blank = 0
      a[++n] = $0
    }
    END {
      if (mode == "title") { print title; exit }
      m = 0
      for (i = 1; i <= n; i++) {
        is_note = (a[i] ~ /^[ \t]*##+([ \t]|$)/)
        if (mode == "notes" && is_note) { s = a[i]; sub(/^[ \t]*##+[ \t]*/, "", s); if (s != "") print s }
        if (mode == "code" && !is_note) b[++m] = a[i]
      }
      if (mode != "code") exit
      lo = 1; while (lo <= m && b[lo] ~ /^[ \t]*$/) lo++
      hi = m;  while (hi >= lo && b[hi] ~ /^[ \t]*$/) hi--
      for (i = lo; i <= hi; i++) print b[i]
    }' "$1"
}

# All snippets in one pass, for other tools (the Raycast extension).
# Record per snippet, fields separated by \x1f, records ended by \x1e:
#   file, line, TAG (upper case), title, notes (one per line), code
# Same rules as list (TAG/title) and snippet (body, notes, code).
dump() {
  local f
  for f in "$DIR"/*.md; do
    [ -f "$f" ] || continue
    awk -v file="$f" -v cat="$(category "$f")" '
      function flush(   i, lo, hi, m, notes, code, s) {
        if (!start) return
        m = 0; notes = ""
        for (i = 1; i <= n; i++) {
          if (a[i] ~ /^[ \t]*##+([ \t]|$)/) {
            s = a[i]; sub(/^[ \t]*##+[ \t]*/, "", s)
            if (s != "") notes = notes (notes == "" ? "" : "\n") s
          } else b[++m] = a[i]
        }
        lo = 1; while (lo <= m && b[lo] ~ /^[ \t]*$/) lo++
        hi = m;  while (hi >= lo && b[hi] ~ /^[ \t]*$/) hi--
        code = ""
        for (i = lo; i <= hi; i++) code = code (i == lo ? "" : "\n") b[i]
        printf "%s\037%d\037%s\037%s\037%s\037%s\036", file, start, toupper(tag), title, notes, code
        delete a; delete b; n = 0
      }
      /^#### / {
        flush()
        start = NR; open = 1; blank = 0
        title = substr($0, 6); split(title, w, " ")
        if (w[1] != "" && (w[1] == toupper(w[1]) || tolower(w[1]) == cat)) { tag = w[1]; sub(/^[^ ]+ */, "", title) }
        else tag = cat
        if (title == "") title = "(untitled)"
        next
      }
      start && open {
        if ($0 ~ /^[ \t]*$/) { if (blank) { open = 0; next } blank = 1 } else blank = 0
        a[++n] = $0
      }
      END { flush() }' "$f"
  done
}

preview() {
  local file="$1" line="$2" cat code notes title
  cat=$(tag_of "$file" "$line")
  # 1. title (tag word dropped, as in the list)
  title=$(snippet "$file" "$line" title | awk '{ t = $0; split(t, w, " ")
    if (w[1] == toupper(w[1])) sub(/^[^ ]+ */, "", t); print t }')
  echo   # top margin under the frame label
  printf '%s%s%s  %s%s%s%s\n' "$BOLD" "$(color "$cat")" "$(icon "$cat")" "$RESET" "$BOLD$C_BLUE" "$title" "$RESET"
  # 2. notes (## lines)
  notes=$(snippet "$file" "$line" notes)
  if [ -n "$notes" ]; then
    printf '%s\n' "$notes" | while IFS= read -r note; do
      printf '%s%s  %s%s\n' "$ITALIC" "$C_SUBTLE" "$note" "$RESET"
    done
  fi
  echo
  # 3. command
  code=$(snippet "$file" "$line" code)
  if [ -z "$code" ]; then
    printf '%s(empty snippet)%s\n' "$C_MUTED" "$RESET"
  else
    printf '%s\n' "$code" | bat --color=always --style=plain --paging=never \
      --language "$(lang "$cat")" --terminal-width "${FZF_PREVIEW_COLUMNS:-80}" 2>/dev/null \
      || printf '%s\n' "$code"
  fi
}

# Preview frame label: " <icon> TAG · file.md:line "
label() {
  local tag; tag=$(tag_of "$1" "$2")
  printf ' %s %s · %s:%s ' "$(icon "$tag")" "$(echo "$tag" | tr '[:lower:]' '[:upper:]')" "$(basename "$1")" "$2"
}

# Append a snippet template to FILE (with its TAG), then open it in the editor.
new_snippet() {
  local file="$1" tag tmp n
  tag=$(awk '/^#### /{ print $2; exit }' "$file")
  [ -z "$tag" ] && tag=$(category "$file" | tr '[:lower:]' '[:upper:]')
  tmp=$(mktemp)
  awk '{ a[NR] = $0 } END { n = NR; while (n > 0 && a[n] ~ /^[ \t]*$/) n--; for (i = 1; i <= n; i++) print a[i] }' "$file" > "$tmp" \
    && cat "$tmp" > "$file"
  rm -f "$tmp"
  [ -s "$file" ] && printf '\n\n' >> "$file"
  printf '#### %s New snippet title\n## optional note (not copied)\ncommand\n' "$tag" >> "$file"
  n=$(grep -n '^#### ' "$file" | tail -1 | cut -d: -f1)
  ${EDITOR:-nvim} +"$n" "$file" < /dev/tty > /dev/tty
}

# ------------------------------------------------------------------ tui --
tui() {
  local entries count out key sel file line title text n
  entries=$(list)
  count=$(printf '%s\n' "$entries" | grep -c .)

  out=$(printf '%s\n' "$entries" | FZF_DEFAULT_OPTS="" FZF_DEFAULT_OPTS_FILE="" fzf \
    --ansi --delimiter=$'\t' --with-nth=3.. --tabstop=2 \
    --exact --ignore-case --tiebreak=index --layout=reverse --scroll-off=5 \
    --info=inline-right --prompt="  " --pointer="▌" --marker="+" --gutter=" " \
    --border=rounded --border-label-pos=0:bottom \
    --border-label=" ⏎ copy · ⌥⏎ prompt · ^O edit · ^F file · ⌥N new · ^/ preview " \
    --query="$*" \
    --preview="$SELF --preview {1} {2}" \
    --preview-window='right,55%,border-left,wrap,<120(down,45%,border-top,wrap)' \
    --bind="focus:transform-preview-label($SELF --label {1} {2})" \
    --color='fg:#908caa,fg+:#e0def4,bg+:#26233a,hl:#ebbcba,hl+:#ebbcba,border:#403d52,label:#6e6a86,preview-label:#c4a7e7' \
    --color='info:#9ccfd8,prompt:#908caa,pointer:#c4a7e7,marker:#eb6f92,spinner:#f6c177,gutter:-1' \
    --expect=alt-enter \
    --bind='home:first,end:last,tab:down,shift-tab:up' \
    --bind='ctrl-k:preview-page-up,ctrl-j:preview-page-down,ctrl-y:preview-up,ctrl-e:preview-down' \
    --bind='ctrl-/:toggle-preview' \
    --bind="ctrl-r:reload($SELF --list)" \
    --bind="ctrl-o:execute(\${EDITOR:-nvim} +{2} {1} < /dev/tty > /dev/tty)+reload($SELF --list)" \
    --bind="ctrl-f:execute(\${EDITOR:-nvim} {1} < /dev/tty > /dev/tty)+reload($SELF --list)" \
    --bind="alt-n:execute($SELF --new {1})+reload($SELF --list)+last")

  key=$(printf '%s\n' "$out" | sed -n 1p)
  sel=$(printf '%s\n' "$out" | sed -n 2p)
  [ -z "$sel" ] && return 0
  file=$(printf '%s' "$sel" | cut -f1)
  line=$(printf '%s' "$sel" | cut -f2)
  title=$(printf '%s' "$sel" | cut -f4)
  text=$(snippet "$file" "$line" code)

  if [ "$key" = "alt-enter" ]; then
    printf '%s' "$text"     # read by the `snip` zsh function -> command line
  else
    printf '%s' "$text" | pbcopy
    n=$(printf '%s\n' "$text" | grep -c .)
    printf '%s✓%s copied: %s%s%s %s(%s line%s)%s\n' "$C_FOAM" "$RESET" "$BOLD" "$title" "$RESET" \
      "$C_MUTED" "$n" "$([ "$n" -gt 1 ] && echo s)" "$RESET" >&2
  fi
}

case "${1:-}" in
  --list) list ;;
  --preview) preview "$2" "$3" ;;
  --label) label "$2" "$3" ;;
  --code) snippet "$2" "$3" code ;;
  --dump) dump ;;
  --new) new_snippet "$2" ;;
  *) tui "$@" ;;
esac
