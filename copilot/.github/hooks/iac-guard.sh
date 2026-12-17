#!/usr/bin/env bash
# iac-guard: GitHub Copilot preToolUse hook that keeps iac-agent at L1 (plan only).
#
# Copilot (VS Code agent mode, Copilot CLI, Copilot cloud agent) runs this before every tool call and
# passes the call as JSON on stdin. If the call runs a shell command that starts with a prefix listed in
# iac-guard-deny.txt (generated from templates/settings.json), the hook prints a "deny" decision.
# Everything else gets "{}" (no decision: Copilot's normal approval rules apply).
#
# Pure bash + grep/sed, no jq or python needed. Safety net only: read-only cloud credentials are the
# real protection.
set -u

input="$(cat)"
dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
deny_file="$dir/iac-guard-deny.txt"

deny() {
  printf '{"permissionDecision":"deny","permissionDecisionReason":"iac-agent is plan-only (L1): `%s` changes infrastructure. Put the command in commands_for_human for a person to run."}\n' "$1"
  exit 0
}

# Fail closed if the deny list is missing: better a blocked call than a silent apply.
[ -r "$deny_file" ] || deny "any shell command (iac-guard-deny.txt not found)"

# Tool name: Copilot format uses toolName, the VS Code compatible format uses tool_name.
tool="$(printf '%s' "$input" | grep -oE '"(toolName|tool_name)"[[:space:]]*:[[:space:]]*"[^"]*"' | head -n1 \
  | sed -E 's/.*:[[:space:]]*"([^"]*)"$/\1/' | tr '[:upper:]' '[:lower:]')"

# Only shell-like tools run commands. Edits to files that merely mention "terraform apply" stay allowed.
# An unknown payload without a tool name is checked too (fail towards denying).
case "$tool" in
  ''|*bash*|*shell*|*powershell*|*terminal*|*execute*|*exec*|*command*) ;;
  *) echo '{}'; exit 0 ;;
esac

# Normalise: lower case, JSON escapes (\n \t \" \\) to spaces, collapse whitespace.
text="$(printf '%s' "$input" | tr '[:upper:]' '[:lower:]' | sed -E 's/\\[nrt]/ /g; s/\\\\/ /g; s/\\"/ /g' | tr -s '[:space:]' ' ')"

# Between words of a prefix, allow global flags such as "terraform -chdir=infra apply" or
# "kubectl -n prod delete" (a flag, optionally followed by its value).
gap='([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+'

while IFS= read -r line || [ -n "$line" ]; do
  line="$(printf '%s' "$line" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')"
  case "$line" in ''|'#'*) continue ;; esac
  lower="$(printf '%s' "$line" | tr '[:upper:]' '[:lower:]')"
  first="${lower%% *}"
  rest=""
  [ "$first" != "$lower" ] && rest="${lower#* }"
  # Escape regex metacharacters in each word.
  esc() { printf '%s' "$1" | sed -E 's/[][\.*^$+?(){}|/]/\\&/g'; }
  pattern="(^|[^a-z0-9_-])$(esc "$first")(\\.exe)?"
  for word in $rest; do
    pattern="$pattern$gap$(esc "$word")"
  done
  pattern="$pattern([^a-z0-9_-]|$)"
  if printf '%s' "$text" | grep -Eq -- "$pattern"; then
    deny "$line"
  fi
done < "$deny_file"

echo '{}'
exit 0
