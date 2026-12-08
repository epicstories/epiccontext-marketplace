#!/usr/bin/env bash
# PreToolUse on Edit/Write: in a repo bound to Epic Context, the first edit
# to a UI file waits until the session has fetched a briefing (get_briefing
# over the MCP connector). A page file waits for the briefing of its own
# route, once per route (ADR-082): its context page in the brain is what the
# prototype and the widget show beside it. Held once each: if the agent
# tries again without one — the connector may not be there — the edit goes
# through, so a session can never be trapped. The server's write gate
# enforces graph writes.
set -u
EC_INPUT="$(cat 2>/dev/null || true)"
. "$(dirname "$0")/_common.sh"
ec_bound || exit 0

file="$(ec_input_field file_path)"
[ -n "$file" ] || exit 0
case "$file" in
  *.tsx|*.jsx|*.vue|*.svelte|*.astro|*.css|*.scss|*.html|*.swift|*.kt|*.dart) ;;
  *) exit 0 ;;
esac

session="$(ec_input_field session_id)"
# Without a session id there is nothing to remember the hold by, so there
# is no hold: never trap a session, never share a marker between sessions.
[ -n "$session" ] || exit 0
# A page: its own route's briefing, once per route.
route="$(ec_page_route "$file")"
if [ -n "$route" ]; then
  key="$(printf '%s' "$route" | cksum | cut -d' ' -f1)"
  if [ ! -f "$(ec_marker "page-$key" "$session")" ]; then
    held_page="$(ec_marker "held-page-$key" "$session")"
    [ -f "$held_page" ] && exit 0
    touch "$held_page" 2>/dev/null || exit 0  # no place to remember the hold: never deny for ever
    reason="$(printf 'Epic Context: this file draws the page %s. Call get_briefing(task_type: "ui-page", target: "%s", task: "<the task in a sentence>", project_id: "%s"), then retry; a missing page is written in this change. Without the tools, say so and retry.' "$route" "$route" "$EC_PROJECT" | ec_json_string)" || exit 0
    printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":%s}}\n' "$reason"
    exit 0
  fi
fi
if [ -f "$(ec_marker briefed "$session")" ]; then
  # Briefed: the design skill itself from Epic Context, once, before the first UI edit
  # (feedback from a design session, 26 October 2026: "Maak er een poort van, geen advies").
  [ -f "$(ec_marker designed "$session")" ] && exit 0
  held_design="$(ec_marker held-design "$session")"
  [ -f "$held_design" ] && exit 0
  touch "$held_design" 2>/dev/null || exit 0  # no place to remember the hold: never deny for ever
  reason="$(printf 'Epic Context: load the design skill first: get_skill(name: "epicontext-design", project_id: "%s"), then retry. Without the tools, say so and retry.' "$EC_PROJECT" | ec_json_string)" || exit 0
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":%s}}\n' "$reason"
  exit 0
fi

held="$(ec_marker held "$session")"
if [ -f "$held" ]; then
  exit 0
fi
touch "$held" 2>/dev/null || exit 0  # no place to remember the hold: never deny for ever

base="$(basename "$file")"
target="${base%.*}"
task_type="ui-component"
[ -n "$route" ] && { task_type="ui-page"; target="$route"; }
reason="$(printf 'Epic Context: read before you change UI. Call get_briefing(task_type: "%s", target: "%s", task: "<the task in a sentence>", project_id: "%s"), then retry and pass its briefing_id when you write context. Without the tools, say so and retry.' "$task_type" "$target" "$EC_PROJECT" | ec_json_string)" || exit 0
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":%s}}\n' "$reason"
exit 0
