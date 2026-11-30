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
  like        Like the current track
  unlike      Unlike the current track

Options:
  -h, --help  Show this help
EOF
}

_warn() { printf '%s\n' "$*" >&2; }
_die() {
  _warn "$@"
  exit 1
}

_bidi() {
  if command -v fribidi >/dev/null 2>&1; then
    printf '%s\n' "$1" | fribidi --nopad
  else
    printf '%s\n' "$1"
  fi
}

_field() {
  local label="$1"
  local value="$2"
  [[ -z "${value}" ]] && return 0
  printf '%b%s%b %s\n' "${bold}${color}" "${label}" "${reset}" "$(_bidi "${value}")"
}

_now_playing() {
  local playback_json
  playback_json="$(spotify_player get key playback)"
  if [[ -z "${playback_json}" || "${playback_json}" == "null" ]]; then
    printf 'Nothing playing\n'
    return 0
  fi

  local has_item is_playing item_type title artist album show device
  {
    read -r has_item
    read -r is_playing
    read -r item_type
    read -r title
    read -r artist
    read -r album
    read -r show
    read -r device
  } <<<"$(jq -r '
    (.item != null),
    (.is_playing // false),
    (.item.type // ""),
    (.item.name // ""),
    ([.item.artists[]?.name] | join(", ")),
    (.item.album.name // ""),
    (.item.show.name // ""),
    (.device.name // "")
  ' <<<"${playback_json}")"

  if [[ "${has_item}" != "true" ]]; then
    printf 'Nothing playing\n'
    return 0
  fi

  local bold="" color="" reset=""
  if [[ -t 1 ]]; then
    bold='\033[1m'
    color='\033[36m'
    reset='\033[0m'
  fi

  if [[ "${is_playing}" == "true" ]]; then
    printf '▸ %b%s%b\n' "${color}" "Now Playing" "${reset}"
  else
    printf '⏸ %b%s%b\n' "${color}" "Paused" "${reset}"
  fi

  _field "Title :" "${title}"
  if [[ "${item_type}" == "episode" ]]; then
    _field "Show  :" "${show}"
  else
    _field "Artist:" "${artist}"
    _field "Album :" "${album}"
  fi
  _field "Device:" "${device}"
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
  like) spotify_player like ;;
  unlike) spotify_player like --unlike ;;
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
