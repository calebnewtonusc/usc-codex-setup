# Sourced first by test-hooks.sh. Helpers for the operations hooks, plus settings that keep
# the tests from touching this Mac: disk-guard stays quiet unless a test fakes low space, so
# zz-every-hook can't start a real cache clear, and the load is calm unless a test sets it.
export KIT_DISK_FREE_KB=999999999
export LOAD_GUARD_LOAD=0
export MB_LOAD=0
export KIT_PS_OUTPUT=""
mkdir -p "$HOME/brain" "$HOME/.claude"
CX="$TMP/cx-bin"; mkdir -p "$CX"
LOG="$HOME/.claude/kit-state/write-log.tsv"
BGRUN='{"name":"Bash","input":{"command":"npm run build","run_in_background":true}}'
turn "$TMP/ac0.jsonl" "look into the bug"

wl() { printf '%s' "$(jq -n --arg f "$1" --arg s "$2" '{tool_name:"Write",tool_input:{file_path:$f},session_id:$s}')" | bash ./write-log.sh; }

# A Bash payload with this folder and, optionally, what Sam typed this turn.
ops_payload() {  # ops_payload <command> <cwd> [what he said]
  local t="$TMP/ops-turn-$RANDOM.jsonl"
  jq -nc --arg p "${3:-do the thing}" '{type:"user",message:{role:"user",content:$p}}' >"$t"
  jq -n --arg c "$1" --arg d "$2" --arg t "$t" '{tool_name:"Bash",tool_input:{command:$c},cwd:$d,transcript_path:$t,session_id:"s1"}'
}

# A small project with a commit, a remote-free history, and one saved file.
ops_repo() {  # ops_repo <path>
  git init -q "$1"
  printf 'first\n' >"$1/a.txt"; printf 'keep\n' >"$1/b.txt"
  git -C "$1" add a.txt b.txt
  git -C "$1" -c user.name=t -c user.email=t@t commit -qm init -- a.txt b.txt
}
