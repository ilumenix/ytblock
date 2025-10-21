#!/usr/bin/env bash
# ytblock — toggle blocking of distracting sites by editing /etc/hosts
# Usage:
#   ytblock on        # add block entries
#   ytblock off       # remove block entries
#   ytblock status    # show current status
#   ytblock list      # show domains that would be blocked
#
# Features:
# - Bracketed block in /etc/hosts for precise, idempotent add/remove
# - Timestamped backups before writes
# - Domains can come from an external config (~/.config/ytblock/domains.txt)
# - Optional IPv6 (::1) blocking (set IPV6=1)
#
# Tip:
#   alias ytoff='ytblock on'
#   alias yton='ytblock off'

set -Eeuo pipefail

HOSTS="/etc/hosts"
START="# >>> YT BLOCK START (managed by ytblock)"
END="# <<< YT BLOCK END"
IPV4="0.0.0.0"
IPV6="::1"
ENABLE_IPV6="${IPV6:-::1}"  # used only if IPV6=1 below

# --- configuration -----------------------------------------------------------

# 1) Built-in default domain list (edit this list to add/remove)
DEFAULT_DOMAINS=(
  "youtube.com"
  "www.youtube.com"
  "m.youtube.com"
  "youtu.be"
  "i.ytimg.com"
  "s.ytimg.com"
  "yt3.ggpht.com"
)

# 2) Optional external list: one domain per line (comments and blanks allowed)
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/ytblock/domains.txt"

# 3) Toggle IPv6 blocking: set to 1 to also map to ::1
IPV6=0

# ---------------------------------------------------------------------------

die() { echo "ytblock: $*" >&2; exit 1; }

require_hosts() {
  [[ -f "$HOSTS" ]] || die "hosts file not found at $HOSTS"
  [[ -r "$HOSTS" ]] || die "cannot read $HOSTS (need permissions?)"
}

read_domains() {
  local d
  if [[ -f "$CONF" ]]; then
    # shellcheck disable=SC2002
    mapfile -t DOMAINS < <(cat "$CONF" | sed -E 's/#.*$//' | tr -d '\r' | awk 'NF')
  else
    DOMAINS=("${DEFAULT_DOMAINS[@]}")
  fi

  # Basic validation
  for d in "${DOMAINS[@]}"; do
    [[ "$d" =~ ^[A-Za-z0-9.-]+$ ]] || die "invalid domain in list: '$d'"
  done
}

backup_hosts() {
  local ts
  ts="$(date +%Y%m%d%H%M%S)"
  local bkp="/etc/hosts.backup.${ts}"
  sudo cp "$HOSTS" "$bkp"
  echo "Backup: $bkp"
}

strip_block() {
  # Print $HOSTS with our block removed
  awk -v s="$START" -v e="$END" '
    BEGIN{skip=0}
    $0==s {skip=1; next}
    $0==e {skip=0; next}
    skip==1 {next}
    {print}
  ' "$HOSTS"
}

render_block() {
  echo "$START"
  for d in "${DOMAINS[@]}"; do
    printf '%s %s\n' "$IPV4" "$d"
    if [[ "${IPV6}" -eq 1 ]]; then
      printf '%s %s\n' "$ENABLE_IPV6" "$d"
    fi
  done
  echo "$END"
}

is_blocked() {
  grep -qF "$START" "$HOSTS"
}

cmd_on() {
  require_hosts
  read_domains

  # Prepare new content: existing file without old block, plus our fresh block
  local tmp
  tmp="$(mktemp)"
  strip_block >"$tmp"

  # Ensure the file ends with a newline before appending
  tail -c1 "$tmp" | read -r _ || echo >>"$tmp"

  {
    echo
    render_block
  } >>"$tmp"

  backup_hosts
  sudo tee "$HOSTS" >/dev/null <"$tmp"
  rm -f "$tmp"

  echo "Blocked ${#DOMAINS[@]} domain(s) in $HOSTS."
}

cmd_off() {
  require_hosts
  local tmp
  tmp="$(mktemp)"
  strip_block >"$tmp"
  if cmp -s "$tmp" "$HOSTS"; then
    rm -f "$tmp"
    echo "No ytblock section found; nothing to remove."
    return 0
  fi
  backup_hosts
  sudo tee "$HOSTS" >/dev/null <"$tmp"
  rm -f "$tmp"
  echo "YouTube block removed from $HOSTS."
}

cmd_status() {
  require_hosts
  if is_blocked; then
    # Count lines within markers (IPv4 and possibly IPv6 lines)
    local count
    count="$(awk -v s="$START" -v e="$END" 'f{ if ($0!=e) c++ } $0==s{f=1} $0==e{f=0} END{print c+0}' "$HOSTS")"
    echo "Status: BLOCKED (entries: $count; file: $HOSTS)"
  else
    echo "Status: UNBLOCKED (no ytblock section found in $HOSTS)"
  fi
}

cmd_list() {
  read_domains
  printf '%s\n' "${DOMAINS[@]}"
}

usage() {
  cat <<EOF
ytblock — toggle blocking of distracting sites by editing /etc/hosts

Usage:
  ytblock on        Add block entries (idempotent)
  ytblock off       Remove block entries
  ytblock status    Show current status
  ytblock list      Print domains that would be blocked

Config:
  Built-in domains are in the script (DEFAULT_DOMAINS).
  Optionally create: $CONF
    - One domain per line
    - Lines may contain comments starting with '#'
    - Blank lines ignored

Options:
  Toggle IPv6 blocking by editing this script and setting: IPV6=1

EOF
}

main() {
  case "${1:-}" in
    on)     cmd_on ;;
    off)    cmd_off ;;
    status) cmd_status ;;
    list)   cmd_list ;;
    ""|help|-h|--help) usage ;;
    *) die "unknown subcommand: $1 (try: on | off | status | list)" ;;
  esac
}
main "$@"
