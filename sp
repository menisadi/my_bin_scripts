#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

# Thin wrapper around spotify_player's CLI. Needs spotify_player and jq.

usage() {
  cat <<'EOF'
Usage: sp <command>

Commands:
  toggle      Toggle play/pause (default when no command given)
  play        Resume playback
  pause       Pause playback
  next, n     Skip to the next track
  prev, p     Skip to the previous track
  now         Show what's playing

Options:
  -h, --help  Show this help
EOF
}

_warn() { printf '%s\n' "$*" >&2; }
_die() {
  _warn "$@"
  exit 1
}

_now_playing() {
  local playback_json
  playback_json="$(spotify_player get key playback)"
  if [[ -z "${playback_json}" || "${playback_json}" == "null" ]]; then
    printf 'Nothing playing\n'
    return 0
  fi
  jq -r '
    if .item == null then "Nothing playing"
    else
      (if .is_playing then "▶" else "⏸" end) + " "
      + (if .item.type == "episode"
         then .item.name + " — " + (.item.show.name // "")
         else ([.item.artists[]?.name] | join(", ")) + " — " + .item.name
              + (if .item.album.name then " (" + .item.album.name + ")" else "" end)
         end)
      + (if .device.name then "  [" + .device.name + "]" else "" end)
    end
  ' <<<"${playback_json}"
}

command -v spotify_player >/dev/null 2>&1 || _die "sp: spotify_player not found"

command_name="${1:-toggle}"

case "${command_name}" in
  -h | --help) usage ;;
  toggle) spotify_player playback play-pause ;;
  play) spotify_player playback play ;;
  pause) spotify_player playback pause ;;
  next | n) spotify_player playback next ;;
  prev | p) spotify_player playback previous ;;
  now)
    command -v jq >/dev/null 2>&1 || _die "sp: jq not found"
    _now_playing
    ;;
  *)
    _warn "sp: unknown command '${command_name}'"
    usage >&2
    exit 1
    ;;
esac
