#!/usr/bin/env bash
# oma.smb – hjälpskript.
#   smb.sh list         skriver "namn<TAB>url" för varje share i shares.conf
#   smb.sh open <url>   monterar sharen (om den inte redan är monterad) och öppnar den i Folio
#   smb.sh config-dir   öppnar mappen med shares.conf i Folio
#   smb.sh config-path  skriver sökvägen till shares.conf
# Allt citeras; inget körs via eval.
set -u

PLUGIN_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/oma.smb"
CONF="$CONF_DIR/shares.conf"
UID_NUM=$(id -u)
GVFS="${XDG_RUNTIME_DIR:-/run/user/$UID_NUM}/gvfs"

log()  { logger -t oma.smb -- "$*" 2>/dev/null || true; }
fail() { log "$*"; notify-send -a oma.smb "oma.smb" "$*" 2>/dev/null || true; exit 1; }

ensure_conf() {
  [ -f "$CONF" ] && return 0
  mkdir -p "$CONF_DIR" || return 1
  cp -n "$PLUGIN_DIR/shares.example.conf" "$CONF"
}

trim() {
  local s=$1
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

# Procentavkodning (%20 -> mellanslag, %C3%A5 -> å). Bara giltiga %XX ersätts.
urldecode() {
  local s=$1 out="" hex
  while [[ $s =~ ^([^%]*)%([0-9A-Fa-f]{2})(.*)$ ]]; do
    hex=${BASH_REMATCH[2]}
    out+="${BASH_REMATCH[1]}$(printf "\\x$hex")"
    s=${BASH_REMATCH[3]}
  done
  printf '%s' "$out$s"
}

cmd_list() {
  ensure_conf || exit 0
  local line name url
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    line=$(trim "$line")
    [ -z "$line" ] && continue
    [[ $line == \#* ]] && continue
    [[ $line == *=* ]] || continue
    name=$(trim "${line%%=*}")
    url=$(trim "${line#*=}")
    [[ $url == smb://* ]] || continue
    [ -n "$name" ] || continue
    printf '%s\t%s\n' "$name" "$url"
  done < "$CONF"
}

folio() {
  # Samma sätt som Super+E: setsid + uwsm-app.
  setsid uwsm-app -- folio "$1" </dev/null >/dev/null 2>&1 &
}

cmd_open() {
  local url=${1:-}
  [[ $url == smb://* ]] || fail "Ogiltig share-adress: $url"
  local rest=${url#smb://}
  local authority=${rest%%/*}
  local path=""
  [[ $rest == */* ]] && path=${rest#*/}
  local rawshare=${path%%/*}
  local sub=""
  [[ $path == */* ]] && sub=${path#*/}

  local user="" host=$authority
  if [[ $authority == *@* ]]; then
    user=$(urldecode "${authority%@*}")
    host=${authority##*@}
  fi
  host=$(urldecode "${host%%:*}")
  local share
  share=$(urldecode "$rawshare")
  [ -n "$host" ] && [ -n "$share" ] || fail "Adressen saknar server eller share: $url"
  sub=$(urldecode "$sub")
  while [[ $sub == */ ]]; do sub=${sub%/}; done
  case "/$sub/" in */../*) fail "Ogiltig sökväg (..): $url" ;; esac

  local mname="smb-share:server=$host,share=$share"
  [ -n "$user" ] && mname+=",user=$user"
  local base="$GVFS/$mname"

  if [ ! -d "$base" ]; then
    local murl="smb://${authority}/${rawshare// /%20}/"
    timeout 30 gio mount "$murl" </dev/null >/dev/null 2>&1
    local i
    for i in 1 2 3 4 5 6 7 8 9 10; do
      [ -d "$base" ] && break
      sleep 0.3
    done
    [ -d "$base" ] || fail "Kunde inte montera $murl"
  fi

  local target=$base
  [ -n "$sub" ] && target="$base/$sub"
  folio "$target"
}

cmd_config_dir() {
  ensure_conf || fail "Kunde inte skapa $CONF"
  folio "$CONF_DIR"
}

case "${1:-}" in
  list)        cmd_list ;;
  open)        cmd_open "${2:-}" ;;
  config-dir)  cmd_config_dir ;;
  config-path) printf '%s\n' "$CONF" ;;
  *) echo "usage: smb.sh list|open <url>|config-dir|config-path" >&2; exit 2 ;;
esac
