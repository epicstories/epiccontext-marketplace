#!/usr/bin/env bash
# PostToolUse on the MCP tool get_briefing: remember that this session read
# its briefing, so the pre-edit hook lets UI edits through — and, for a
# briefing on a route, that this route's page files may be edited (ADR-082).
set -u
EC_INPUT="$(cat 2>/dev/null || true)"
. "$(dirname "$0")/_common.sh"
# A card (get_briefing format "card", a recipe project) names the pages and
# carries none of their text: it is no briefing, here as on the server. Its
# answer, and only its answer, ends with this sentence (CARD_CLOSING in the
# recipe compiler); a full briefing also holds "## The card", so that heading
# says nothing (review 5C, finding 3). A full briefing always prints its
# "briefing_id: <id>" line and a card never does, so a briefing that quotes
# the card's sentence still counts (review 5E, finding 5).
if printf '%s' "$EC_INPUT" | grep -qF 'This card names the pages a task needs; it does not carry their text.' &&
  ! printf '%s' "$EC_INPUT" | grep -qE 'briefing_id: [0-9a-f]{8}-'; then
  exit 0
fi
marker="$(ec_marker briefed "$(ec_input_field session_id)")" || exit 0
touch "$marker" 2>/dev/null || true
target="$(ec_input_field target)"
case "$target" in
  /*)
    key="$(ec_route_norm "$target" | cksum | cut -d' ' -f1)"
    page="$(ec_marker "page-$key" "$(ec_input_field session_id)")" && touch "$page" 2>/dev/null
    ;;
esac
exit 0
