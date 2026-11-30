# Shared helpers for the lab tool. Sourced by ./lab; needs KIT set.
# Portable: bash 3.2 (macOS), Git Bash on Windows, Linux. No GNU-only tools.
# Exit codes: 0 ok, 1 something the user can fix in the command, 2 environment problem.

KIT_VERSION="$(cat "$KIT/VERSION")"
LAB_CMD="${LAB_CMD:-bash lab}" # how to name the tool in messages; lab.cmd sets .\lab.cmd
MARKER=".git-lab-workspace"
MIN_GIT_MAJOR=2
MIN_GIT_MINOR=40

die() { # die <code> <message>
  echo "lab: $2" >&2
  exit "$1"
}

native_path() { # show a path the way the user's shell writes it
  if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"; else echo "$1"; fi
}

is_windows() {
  case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) return 0 ;; *) return 1 ;; esac
}

abs_path() { # abs_path <path>: absolute, symlinks resolved when the folder exists (no GNU readlink)
  local p="$1"
  # A literal ~ (for example LAB_HOME="~/labs" in quotes) is expanded here on purpose.
  # shellcheck disable=SC2088
  case "$p" in "~") p="$HOME" ;; "~/"*) p="$HOME/${p#\~/}" ;; esac
  if is_windows && command -v cygpath >/dev/null 2>&1; then p="$(cygpath -u "$p")"; fi
  case "$p" in /*) ;; *) p="$PWD/$p" ;; esac
  if [ -d "$p" ]; then (cd -P "$p" && pwd); else echo "$p"; fi
}

lab_root() { # where workspaces live: $LAB_HOME, C:\git-labs on Windows, else ~/git-labs. Never creates it.
  if [ -n "${LAB_HOME:-}" ]; then abs_path "$LAB_HOME"; return; fi
  if is_windows && { { [ -d /c/git-labs ] && [ -w /c/git-labs ]; } || { [ ! -e /c/git-labs ] && [ -w /c ]; }; }; then
    echo /c/git-labs
  else
    abs_path "$HOME/git-labs"
  fi
}

git_version_ok() { # git_version_ok <"2.40.1 (Apple Git-x)">
  local v="$1" major rest minor
  major="${v%%.*}"; rest="${v#*.}"; minor="${rest%%.*}"
  case "$major$minor" in *[!0-9]*|"") return 1 ;; esac
  [ "$major" -gt "$MIN_GIT_MAJOR" ] && return 0
  [ "$major" -eq "$MIN_GIT_MAJOR" ] && [ "$minor" -ge "$MIN_GIT_MINOR" ]
}

require_git() {
  command -v git >/dev/null 2>&1 || die 2 "Git isn't installed (or isn't on your PATH). Run: $LAB_CMD doctor"
  local v
  v="$(git --version)"; v="${v#git version }"
  git_version_ok "$v" || die 2 "This course needs Git $MIN_GIT_MAJOR.$MIN_GIT_MINOR or newer; you have $v. Run: $LAB_CMD doctor"
}

# ---------------------------------------------------------------- registry

list_items() { # print labs.txt grouped by section, marking what isn't built yet
  local kind slug section minutes tier goal last="" where state
  while IFS='|' read -r kind slug section minutes tier goal; do
    case "$kind" in ""|\#*) continue ;; esac
    [ "$slug" = playground ] && continue
    if [ "$section" != "$last" ]; then echo; echo "$section"; last="$section"; fi
    if [ "$kind" = lab ]; then where="labs/$slug/setup.sh"; state="$LAB_CMD $slug"
    else where="try/$slug.sh"; state="$LAB_CMD try $slug"; fi
    [ -f "$KIT/$where" ] || state="(coming soon)"
    printf '  %-4s %-20s %3s min  %-8s %s\n' "$kind" "$slug" "$minutes" "$tier" "$goal"
    printf '       %s\n' "$state"
  done < "$KIT/labs.txt"
  echo
}

known_names() { # known_names [lab|try|command]: every lab and Try-it that's built (and the commands), one per line
  local kind slug rest
  while IFS='|' read -r kind slug rest; do
    case "$kind" in
      lab) [ -f "$KIT/labs/$slug/setup.sh" ] || continue ;;
      try) [ -f "$KIT/try/$slug.sh" ] || continue ;;
      *) continue ;;
    esac
    if [ -z "${1:-}" ] || [ "$1" = "$kind" ]; then echo "$kind $slug"; fi
  done < "$KIT/labs.txt"
  if [ -z "${1:-}" ] || [ "$1" = command ]; then
    for slug in list help show hint try play open doctor version clean; do echo "command $slug"; done
  fi
}

closest_name() { # closest_name <typed> [kind]: "<kind> <name>" of the nearest known name, or nothing
  known_names "${2:-}" | awk -v t="$1" '
    function dist(a, b,   i, j, la, lb, cost, d, x, y, z) {
      la = length(a); lb = length(b)
      for (i = 0; i <= la; i++) d[i, 0] = i
      for (j = 0; j <= lb; j++) d[0, j] = j
      for (i = 1; i <= la; i++) for (j = 1; j <= lb; j++) {
        cost = (substr(a, i, 1) == substr(b, j, 1)) ? 0 : 1
        x = d[i-1, j] + 1; y = d[i, j-1] + 1; z = d[i-1, j-1] + cost
        d[i, j] = (x < y) ? (x < z ? x : z) : (y < z ? y : z)
      }
      return d[la, lb]
    }
    { n = dist(t, $2)
      if (length(t) >= 4 && index($2, t) == 1) n = 1   # a prefix: "submodule" -> submodule-bump
      if (best == "" || n < bestn) { best = $0; bestn = n } }
    END { if (best != "" && bestn <= 2 && bestn < length(t)) print best }'
}

run_line() { # run_line <kind> <name> [prefix]: the command that builds (or runs) a known name
  case "$1" in
    lab) echo "$LAB_CMD ${3:-}$2" ;;
    try) if [ "$2" = playground ]; then echo "$LAB_CMD play"; else echo "$LAB_CMD ${3:-try }$2"; fi ;;
    command) echo "$LAB_CMD $2" ;;
  esac
}

unknown_name() { # unknown_name <what> <typed> [kind] [prefix]: die, suggesting the nearest name if there is one
  local near
  near="$(closest_name "$2" "${3:-}")"
  if [ -n "$near" ]; then
    die 1 "No $1 called '$2'. Did you mean: $(run_line ${near% *} "${near#* }" "${4:-}")"
  fi
  die 1 "No $1 called '$2'. See them all: $LAB_CMD list"
}

lab_cmd_full() { # the tool's command with its full path, so it works from any folder (lab.cmd sets LAB_CMD_FULL)
  local c="${LAB_CMD_FULL:-}"
  if [ -n "$c" ]; then
    case "$c" in *" "*) echo "& \"$c\"" ;; *) echo "$c" ;; esac # PowerShell needs & before a quoted path
  else
    case "$KIT" in *" "*) echo "bash \"$KIT/lab\"" ;; *) echo "bash $KIT/lab" ;; esac
  fi
}

# ---------------------------------------------------------------- workspaces

reset_workspace() { # reset_workspace <name>: wipe and recreate one workspace, set WS
  local name="$1" root dir home kit trash
  case "$name" in ""|.|..|*[!A-Za-z0-9._-]*) die 1 "bad workspace name '$name'" ;; esac
  root="$(lab_root)"
  [ -n "$root" ] || die 2 "no workspace folder (set LAB_HOME)"
  mkdir -p "$root" 2>/dev/null || die 2 "can't create $(native_path "$root") (set LAB_HOME to a folder you can write to)"
  root="$(cd -P "$root" && pwd)"
  sweep_trash "$root"
  home="$(abs_path "$HOME")"
  case "$root" in /|"$home"|/[A-Za-z]) die 2 "refusing to use $(native_path "$root") itself as the workspace folder; set LAB_HOME to a subfolder" ;; esac
  dir="$root/$name"
  [ -L "$dir" ] && die 2 "refusing: $(native_path "$dir") is a symbolic link"
  kit="$(cd -P "$KIT" && pwd)"
  case "$kit/" in "$dir/"*) die 2 "refusing: the course kit is inside $(native_path "$dir")" ;; esac
  case "$(pwd -P)/" in
    "$dir/"*) die 1 "You're inside $(native_path "$dir"), and this command rebuilds it from scratch. Change to another folder first (for example: cd ~), then run it again. To just read the instructions: $LAB_CMD show ${name#try-}" ;;
  esac
  if [ -e "$dir" ]; then
    [ -f "$dir/$MARKER" ] || die 2 "refusing to delete $(native_path "$dir"): it wasn't made by this kit (no $MARKER file inside). If it's an old lab folder you cleaned out, delete it yourself, then run the command again."
    # Rename first: on Windows a folder open in another terminal can't be renamed, so we stop cleanly
    # instead of deleting half of it.
    trash="$root/.trash-$name-$$"
    mv "$dir" "$trash" 2>/dev/null || die 2 "couldn't replace $(native_path "$dir"). Is it open in another terminal or in VS Code? Close it (or cd out of it) and try again."
    chmod -R u+w "${trash:?}" 2>/dev/null || true
    rm -rf "${trash:?}" 2>/dev/null || echo "lab: note: couldn't fully delete $(native_path "$trash"); delete it later." >&2
  fi
  mkdir -p "$dir"
  printf 'kit %s\nworkspace %s\n' "$KIT_VERSION" "$name" > "$dir/$MARKER"
  WS="$dir"
}

workspace_dir() { # workspace_dir <name>: path of an existing workspace, or die
  local dir
  dir="$(lab_root)/$1"
  [ -f "$dir/$MARKER" ] || die 1 "There's no '$1' workspace yet. Build it first: $LAB_CMD $1"
  echo "$dir"
}

user_editor() { # prints "code --wait" when the user has no Git editor and VS Code is installed
  if [ -n "${GIT_EDITOR:-}${VISUAL:-}${EDITOR:-}" ] || git config --get core.editor >/dev/null 2>&1; then
    return 0
  fi
  if command -v code >/dev/null 2>&1; then echo "code --wait"; fi
}

finish_repos() { # finish_repos <editor>: per-repo settings so people's own config can't change a lab
  local editor="$1" d
  for d in "$WS" "$WS"/*; do
    [ -d "$d/.git" ] || continue
    git -C "$d" config core.autocrlf false
    git -C "$d" config commit.gpgsign false
    git -C "$d" config tag.gpgsign false
    git -C "$d" config core.hooksPath .git/hooks
    git -C "$d" config rerere.enabled false
    git -C "$d" config pull.rebase false
    git -C "$d" config alias.lg "log --graph --oneline --decorate"
    if [ -n "$editor" ]; then git -C "$d" config core.editor "$editor"; fi
    if ! grep -qx "$MARKER" "$d/.git/info/exclude" 2>/dev/null; then echo "$MARKER" >> "$d/.git/info/exclude"; fi
  done
}

# ---------------------------------------------------------------- deterministic builders
# Used inside setup scripts. Run in a subshell after begin_build.

begin_build() {
  # Ignore the user's global and system config, global gitignore/attributes (XDG) and config set
  # through the environment, so every machine builds the same commits.
  export GIT_CONFIG_GLOBAL="$KIT/lib/empty.gitconfig"
  export GIT_CONFIG_NOSYSTEM=1
  export XDG_CONFIG_HOME="$KIT/lib/no-xdg"
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_EDITOR GIT_SEQUENCE_EDITOR GIT_COMMON_DIR
  unset GIT_CONFIG_PARAMETERS GIT_TEMPLATE_DIR GIT_ATTR_SOURCE GIT_CONFIG GIT_DEFAULT_HASH
  unset GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_NAMESPACE GIT_CEILING_DIRECTORIES
  # The only setting we pass in: trust the workspace even if another user created the folder
  # (an admin-made C:\git-labs, a shared drive), which the user's own global config might allow.
  export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=safe.directory GIT_CONFIG_VALUE_0='*'
  as_author
  reset_clock
}

reset_clock() { # back to the fixed start time (rooms call this so each builds the same alone or together)
  LAB_CLOCK=1767225600 # 2026-01-01 00:00 UTC
  tick
}

as_author() {
  export GIT_AUTHOR_NAME="Sam Developer" GIT_AUTHOR_EMAIL="sam@example.com"
  export GIT_COMMITTER_NAME="Sam Developer" GIT_COMMITTER_EMAIL="sam@example.com"
}

as_teammate() {
  export GIT_AUTHOR_NAME="Alex Teammate" GIT_AUTHOR_EMAIL="alex@example.com"
  export GIT_COMMITTER_NAME="Alex Teammate" GIT_COMMITTER_EMAIL="alex@example.com"
}

tick() { # advance the fixed clock one hour, so every commit has a known date
  LAB_CLOCK=$((LAB_CLOCK + 3600))
  export GIT_AUTHOR_DATE="$LAB_CLOCK +0000" GIT_COMMITTER_DATE="$LAB_CLOCK +0000"
}

new_repo() { # new_repo <dir>: empty repo on main; the kit's marker is ignored from the start
  mkdir -p "$1"
  git -C "$1" init -q -b main
  git -C "$1" config core.autocrlf false
  echo "$MARKER" >> "$1/.git/info/exclude"
}

put() { # put <file>: write stdin to file (LF line endings, folders created)
  mkdir -p "$(dirname "$1")"
  cat > "$1"
}

commit() { # commit <message>: stage everything and commit at the next clock tick (new_repo ignores the marker)
  git add -A
  tick
  git commit -q -m "$1"
}

# ---------------------------------------------------------------- commands

print_ready() { # print_ready <what> <readme> [step] [name for "lab show"]
  echo
  echo "Ready: $1"
  local full
  full="$(lab_cmd_full)"
  echo "  Folder:       $(native_path "$WS")"
  echo "  Go there:     cd \"$(native_path "$WS${START:+/$START}")\""
  if [ -n "${3:-}" ] && [ "$3" != 1 ]; then echo "  Starting at step $3."; fi
  if [ -n "${4:-}" ]; then
    echo "  Instructions: $full show $4"
    echo "                (or open $(native_path "$2"))"
  else echo "  Instructions: $(native_path "$2")"; fi
  case "$1" in "lab "*)
    echo "  Check:        $full $4 --check"
    echo "  Hint:         $full hint $4 ${3:-1}"
    echo "  These commands work from any folder." ;;
  esac
}

clean_workspaces() { # clean_workspaces [--yes]: delete every folder this kit built (only those with its marker)
  local root dir names="" n=0 here ans trash failed=0
  case "${1:-}" in ""|--yes|-y) ;; *) die 1 "Unknown option '$1'. Example: $LAB_CMD clean --yes" ;; esac
  root="$(lab_root)"
  if [ ! -d "$root" ]; then echo "Nothing to clean: $(native_path "$root") doesn't exist."; return 0; fi
  root="$(cd -P "$root" && pwd)"
  here="$(pwd -P)/"
  for dir in "$root"/*; do
    { [ -d "$dir" ] && [ ! -L "$dir" ] && [ -f "$dir/$MARKER" ]; } || continue
    case "$here" in "$dir/"*) die 1 "You're inside $(native_path "$dir"). Change to another folder first (for example: cd ~), then run it again." ;; esac
    names="$names ${dir##*/}"; n=$((n + 1))
  done
  sweep_trash "$root"
  if [ "$n" -eq 0 ]; then echo "Nothing to clean in $(native_path "$root")."; return 0; fi
  echo "The kit built these folders in $(native_path "$root"):"
  for dir in $names; do echo "  $dir"; done
  echo "Anything else in that folder is left alone."
  if [ -z "${1:-}" ]; then
    printf 'Delete them? [y/N] '
    read -r ans || ans=""
    ans="${ans%$'\r'}" # typed or piped on Windows
    case "$ans" in y|Y|yes|Yes|YES) ;; *) echo "Nothing deleted."; return 0 ;; esac
  fi
  for dir in $names; do
    trash="$root/.trash-$dir-$$"
    if mv "$root/$dir" "$trash" 2>/dev/null; then
      chmod -R u+w "$trash" 2>/dev/null || true
      rm -rf "${trash:?}" 2>/dev/null || echo "lab: note: couldn't fully delete $(native_path "$trash"); delete it later." >&2
    else
      echo "lab: couldn't delete $(native_path "$root/$dir"). Is it open in another terminal or in VS Code?" >&2
      failed=1
    fi
  done
  [ "$failed" -eq 0 ] || exit 2
  echo "Deleted. Build a lab again any time: $LAB_CMD <lab>"
}

run_build() { # run_build <what> <function> [args...]: run a builder with errexit on, in a subshell; die if any command fails
  local what="$1" rc had_e=0
  shift
  case "$-" in *e*) had_e=1 ;; esac
  set +e
  ( set -e; "$@" )
  rc=$?
  [ "$had_e" -eq 1 ] && set -e
  [ "$rc" -eq 0 ] || die 2 "building $what failed (please tell the instructor)"
}

_build_lab_body()  { . "$1"; begin_build; cd "$2" || exit 2; build_step "$3"; }  # <setup> <dir> <step>
_build_room_body() { . "$1"; begin_build; cd "$2" || exit 2; build_room "$3"; }  # <setup> <dir> <room>
_build_try_body()  { . "$1"; begin_build; cd "$2" || exit 2; build; }             # <script> <dir>

sweep_trash() { # sweep_trash <dir>: best effort, remove .trash-* folders an earlier run couldn't delete
  local t
  for t in "$1"/.trash-*; do
    [ -d "$t" ] || continue
    chmod -R u+w "$t" 2>/dev/null || true
    rm -rf "${t:?}" 2>/dev/null || true
  done
}

build_lab() { # build_lab <slug> <step>
  local slug="$1" step="$2" setup="$KIT/labs/$1/setup.sh" steps editor
  steps="$( . "$setup"; echo "$LAB_STEPS" )"
  case "$step" in ""|*[!0-9]*) die 1 "--step needs a number from 1 to $steps" ;; esac
  step=$((10#$step)) # "02" -> 2
  { [ "$step" -ge 1 ] && [ "$step" -le "$steps" ]; } || die 1 "$slug has steps 1 to $steps"
  case " $( . "$setup"; echo "${LAB_NEEDS:-}" ) " in
    *" git-lfs "*) git lfs version >/dev/null 2>&1 || die 2 "The $slug lab needs git-lfs. Install it (macOS: brew install git-lfs; Linux: your package manager), run: git lfs install, then try again." ;;
  esac
  editor="$(user_editor)"
  reset_workspace "$slug"
  run_build "$slug" _build_lab_body "$setup" "$WS" "$step"
  finish_repos "$editor"
  print_ready "lab $slug" "$KIT/labs/$slug/README.md" "$step" "$slug"
}

build_one_room() { # build_one_room <slug> <room>: rebuild one room of an existing room lab
  local slug="$1" room="$2" setup="$KIT/labs/$1/setup.sh" rooms dir editor
  rooms="$( . "$setup"; echo "${LAB_ROOMS:-}" )"
  [ -n "$rooms" ] || die 1 "$slug has no rooms; use --step instead"
  case "$room" in ""|*[!0-9]*) die 1 "--room needs a number from 1 to $rooms" ;; esac
  room=$((10#$room)) # "03" -> 3
  { [ "$room" -ge 1 ] && [ "$room" -le "$rooms" ]; } || die 1 "$slug has rooms 1 to $rooms"
  [ -f "$(lab_root)/$slug/$MARKER" ] || { build_lab "$slug" 1; return; }
  dir="$(workspace_dir "$slug")"
  dir="$(cd -P "$dir" && pwd)"
  case "$(pwd -P)/" in
    "$dir/room-$room/"*|"$dir/room-$room.origin.git/"*) die 1 "You're inside room $room. Change to another folder first (for example: cd ..), then run the command again." ;;
  esac
  editor="$(user_editor)"
  sweep_trash "$dir"
  # Only the room's own folders: room-N and (room 5) its remote room-N.origin.git.
  local p trash
  for p in "room-$room" "room-$room.origin.git"; do
    [ -e "$dir/$p" ] || continue
    trash="$dir/.trash-$p-$$"
    mv "$dir/$p" "$trash" 2>/dev/null || die 2 "couldn't replace room $room. Is it open in another terminal or in VS Code? Close it (or cd out of it) and try again."
    chmod -R u+w "${trash:?}" 2>/dev/null || true
    rm -rf "${trash:?}" 2>/dev/null || echo "lab: note: couldn't fully delete $(native_path "$trash"); delete it later." >&2
  done
  run_build "room $room" _build_room_body "$setup" "$dir" "$room"
  WS="$dir"
  finish_repos "$editor"
  echo
  echo "Room $room rebuilt: $(native_path "$dir/room-$room")"
  echo "  Go there: cd \"$(native_path "$dir/room-$room")\""
}

build_try() { # build_try <name>
  local name="$1" script="$KIT/try/$1.sh" editor START
  case "$name" in ""|*[!A-Za-z0-9-]*) die 1 "bad Try-it name '$name'" ;; esac
  if [ ! -f "$script" ]; then
    [ -f "$KIT/labs/$name/setup.sh" ] && die 1 "'$name' is a lab, not a Try-it. Run: $LAB_CMD $name"
    unknown_name Try-it "$name" try
  fi
  editor="$(user_editor)"
  if [ "$name" = playground ]; then reset_workspace playground; else reset_workspace "try-$name"; fi
  run_build "$name" _build_try_body "$script" "$WS"
  START="$( . "$script"; echo "${TRY_START:-}" )" # the subfolder to work from, if it isn't the top
  finish_repos "$editor"
  if [ "$name" = playground ]; then print_ready "$name" "$KIT/try/README.md"; return; fi
  print_ready "$name" "$KIT/try/parts/$name.md" "" "$name"
  echo
  try_steps "$name" # short enough to print right away
}

try_steps() { # try_steps <name>: a Try-it's instructions without its heading and build command
  awk '
    NR == 1 { next }                              # "### <name>"
    !started && /^```/ { fence++; next }          # the "bash lab try <name>" block
    !started && fence == 1 { next }
    !started && /^[[:space:]]*$/ { next }
    { started = 1; print }
  ' "$KIT/try/parts/$1.md"
}

show_instructions() { # show_instructions <name> [step]: print a lab's README (or one step of it), or a Try-it's steps
  local name="$1" step="${2:-}" file text near
  case "$name" in ""|*[!A-Za-z0-9-]*) die 1 "bad name '$name'. Run: $LAB_CMD list" ;; esac
  if [ -f "$KIT/labs/$name/README.md" ]; then
    file="$KIT/labs/$name/README.md"
    if [ -z "$step" ]; then cat "$file"; return 0; fi
    case "$step" in *[!0-9]*) die 1 "the step must be a number, for example: $LAB_CMD show $name 2" ;; esac
    text="$(awk -v want="$step" '
      /^## / { on = 0 }
      /^## (Step|Room) / { split($3, a, /[^0-9]/); on = (a[1] == want) }
      on { print }
    ' "$file")"
    if [ -z "$text" ]; then
      echo "lab: $name has no step or room $step. It has:" >&2
      grep -E '^## (Step|Room) ' "$file" | sed 's/^## /  /' >&2
      exit 1
    fi
    echo "$text"
  elif [ -f "$KIT/try/parts/$name.md" ]; then
    [ -z "$step" ] || die 1 "Try-its have no steps to pick; run: $LAB_CMD show $name"
    echo "Try-it: $name"
    echo
    try_steps "$name"
  elif [ "$name" = playground ]; then
    awk '/^## Playground/ { on = 1 } on { print }' "$KIT/try/parts/_intro.md"
  else
    near="$(closest_name "$name")"
    case "$near" in
      lab*|try*) die 1 "No lab or Try-it called '$name'. Did you mean: $LAB_CMD show ${near#* }" ;;
      *) die 1 "No lab or Try-it called '$name'. See them all: $LAB_CMD list" ;;
    esac
  fi
}

GOALS_MET=0
GOALS_TOTAL=0
goal() { # goal <description> <command...>: one line of a lab check
  local text="$1"; shift
  GOALS_TOTAL=$((GOALS_TOTAL + 1))
  if "$@" >/dev/null 2>&1; then
    GOALS_MET=$((GOALS_MET + 1)); echo "  [done]     $text"
  else
    echo "  [not yet]  $text"
  fi
}

check_lab() { # check_lab <slug>
  local slug="$1" dir
  [ -f "$KIT/labs/$slug/check.sh" ] || die 1 "Lab '$slug' has no automatic check; use its README."
  dir="$(workspace_dir "$slug")"
  echo "Checking $slug in $(native_path "$dir")"
  ( . "$KIT/labs/$slug/check.sh"; cd "$dir" || exit 2; run_checks
    echo
    echo "$GOALS_MET of $GOALS_TOTAL goals met."
    [ "$GOALS_MET" -eq "$GOALS_TOTAL" ] )
}

show_hint() { # show_hint <slug> [step]: print one "## Step N" section of HINTS.md
  local file="$KIT/labs/$1/HINTS.md"
  if [ ! -f "$file" ]; then
    [ -f "$KIT/try/$1.sh" ] && die 1 "'$1' is a Try-it; it has no hints. Its steps: $LAB_CMD show $1"
    unknown_name lab "$1" lab "hint "
  fi
  if [ -z "$2" ]; then
    echo "Hints for $1 (show one with: $LAB_CMD hint $1 <number>):"
    grep -E '^## (Step|Room) ' "$file" | sed 's/^## /  /'
    return 0
  fi
  case "$2" in *[!0-9]*) die 1 "the hint number must be a number" ;; esac
  local text
  text="$(awk -v want="$2" '
    /^## / { on = 0 }
    /^## (Step|Room) / { split($3, a, /[^0-9]/); on = (a[1] == want) }
    on { print }
  ' "$file")"
  [ -n "$text" ] || die 1 "No hint number $2."
  echo "$text"
}

open_workspace() { # open_workspace <name>
  local dir
  dir="$(workspace_dir "$1")"
  if command -v code >/dev/null 2>&1; then code "$dir"; else echo "VS Code's 'code' command isn't available. Folder: $(native_path "$dir")"; fi
}

# WSL (Linux inside Windows) running a kit that lives on a Windows drive: in PowerShell "bash" is WSL's bash
# where it's installed, which runs WSL's own (often older) Git and builds repos in the Linux home folder.
# LAB_TEST_WSL=1 lets the tests take this path.
wsl_on_windows_kit() {
  if [ "${LAB_TEST_WSL:-}" = 1 ]; then return 0; fi
  grep -qi microsoft /proc/version 2>/dev/null || return 1
  case "$KIT" in /mnt/[a-z]/*) return 0 ;; esac
  return 1
}

wsl_advice() {
  echo "You're running the kit in WSL (Linux) against a Windows folder, probably by typing bash in PowerShell."
  echo "           Use Git for Windows instead: in PowerShell run .\\lab.cmd, or open Git Bash and run bash lab there."
}
