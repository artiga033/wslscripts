#!/usr/bin/env bash
set -euo pipefail

# On the Windows side, install https://github.com/jstarks/npiperelay
readonly RELAY_BIN="${WSL_SSH_RELAY_BIN:-/mnt/c/path/to/npiperelay.exe}"
readonly WIN_PIPE="${WSL_SSH_AGENT_PIPE:-//./pipe/openssh-ssh-agent}"
readonly SOCK_PATH="${WSL_SSH_AGENT_SOCK:-${XDG_RUNTIME_DIR:?XDG_RUNTIME_DIR is not set}/wsl-ssh-agent.sock}"

log() {
    printf '%s\n' "$*" >&2
}

die() {
    log "Error: $*"
    exit 1
}

usage() {
    cat >&2 <<'USAGE'
Usage: wsl-ssh-agent-relay.sh [foreground]

Relay the Windows OpenSSH named pipe to a local WSL UNIX socket via socat + npiperelay.exe.

Environment overrides:
  WSL_SSH_RELAY_BIN   Path to npiperelay.exe
  WSL_SSH_AGENT_PIPE  Windows named pipe path
  WSL_SSH_AGENT_SOCK  Local UNIX socket path (default: $XDG_RUNTIME_DIR/wsl-ssh-agent.sock)
USAGE
}

main() {
    case "${1:-foreground}" in
    foreground) ;;
    -h | --help)
        usage
        exit 0
        ;;
    *)
        usage
        die "unknown argument: $1"
        ;;
    esac

    command -v socat >/dev/null 2>&1 || die "socat not found in PATH"
    [[ -f "${RELAY_BIN}" && -x "${RELAY_BIN}" ]] || die "unable to execute ${RELAY_BIN}"

    log "Relaying ${WIN_PIPE} -> ${SOCK_PATH}"
    exec socat \
        "UNIX-LISTEN:${SOCK_PATH},fork,unlink-early,unlink-close,mode=0600" \
        "EXEC:'${RELAY_BIN}' -ei -s '${WIN_PIPE}',nofork"
}

main "$@"
