#!/usr/bin/env bash
# disable-useless-services.sh -- disable + stop services that add no
# value on a minimal Debian node used as a remote dev/server.
#
# Services are disabled with `systemctl disable --now` (stops now, does
# not come back at boot). The unit files stay on disk: `systemctl enable
# --now <name>` restores any of them.
#
# Idempotent: re-running leaves the node in the same state.
# Requires root. Safe on any Debian 13+; skips missing units.
#
# Exception: NetworkManager-wait-online.service is NOT touched here.
# wifi-boot-fallback.service (wifi-setup) uses it as a boot signal;
# disabling it breaks the boot-time antenna fallback.
#
# Usage:
#   sudo disable-useless-services.sh             disable + stop
#   sudo disable-useless-services.sh --dry-run   show plan, do nothing
#   sudo disable-useless-services.sh --restore   enable + start (undo)

set -Eeuo pipefail
IFS=$'\n\t'

DRY_RUN=0
RESTORE=0
for _a in "$@"; do
    case "${_a}" in
        --dry-run) DRY_RUN=1 ;;
        --restore) RESTORE=1 ;;
        -h|--help)
            sed -n '2,/^set -/p' "$0" | sed '$d' | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *) printf 'disable-useless-services: unknown argument: %s\n' "${_a}" >&2; exit 1 ;;
    esac
done

if [[ -t 1 ]]; then
    C_R=$'\033[0;31m'; C_G=$'\033[0;32m'; C_Y=$'\033[1;33m'
    C_B=$'\033[1m'; C_X=$'\033[0m'
else
    C_R=''; C_G=''; C_Y=''; C_B=''; C_X=''
fi

_ok()   { printf '%s[OK]%s    %s\n'   "${C_G}" "${C_X}" "$*" >&2; }
_skip() { printf '%s[SKIP]%s  %s\n'   "${C_Y}" "${C_X}" "$*" >&2; }
_err()  { printf '%s[ERR]%s   %s\n'   "${C_R}" "${C_X}" "$*" >&2; }
_info() { printf '%s[INFO]%s  %s\n'   "${C_B}" "${C_X}" "$*" >&2; }

[[ "${EUID}" -eq 0 ]] || { _err "requires root -- run: sudo $0"; exit 1; }

# Units to disable. Grouped by why.
UNITS=(
    # Scheduled maintenance (no cron jobs, no auto-update policy here)
    anacron.service
    anacron.timer
    apt-daily.timer
    apt-daily-upgrade.timer
    cron.service
    dpkg-db-backup.timer
    man-db.timer

    # Filesystem scrub (no LVM, no Btrfs)
    e2scrub_all.timer
    e2scrub_reap.service

    # Hardware / GUI helpers (no Bluetooth, no desktop, no removable media)
    bluetooth.service
    udisks2.service

    # Legacy / NetworkManager helper (NM is not the primary manager here,
    # and even when it is, these two add nothing to a headless node)
    NetworkManager-dispatcher.service

    # Boot/state diagnostics (no pstore crash dumps, wtmpdb not queried)
    systemd-pstore.service
    wtmpdb-update-boot.service

    # Remote filesystems (no NFS/CIFS mounts)
    remote-fs.target
)

# Not in the list, kept intentionally:
#   NetworkManager-wait-online.service  -> wifi-boot-fallback.service uses it
#   networking.service                  -> brings up lo at boot (needed)

if [[ "${RESTORE}" -eq 1 ]]; then
    _ACTION="enable --now"
    _ACTION_VERB="enabled"
else
    _ACTION="disable --now"
    _ACTION_VERB="disabled"
fi

_info "disable-useless-services: ${#UNITS[@]} units targeted (dry-run=${DRY_RUN}, restore=${RESTORE})"
echo "" >&2

changed=0
skipped=0
failed=0

for unit in "${UNITS[@]}"; do
    if ! systemctl list-unit-files "${unit}" >/dev/null 2>&1 \
       && ! systemctl status "${unit}" >/dev/null 2>&1; then
        _skip "${unit}: not installed"
        skipped=$((skipped + 1))
        continue
    fi

    state_before="$(systemctl is-active "${unit}" 2>/dev/null || echo inactive)/$(systemctl is-enabled "${unit}" 2>/dev/null || echo unknown)"

    if [[ "${DRY_RUN}" -eq 1 ]]; then
        _info "would: systemctl ${_ACTION} ${unit}  (current: ${state_before})"
        continue
    fi

    if systemctl ${_ACTION} "${unit}" >/dev/null 2>&1; then
        _ok "${unit}: ${state_before} -> ${_ACTION_VERB}"
        changed=$((changed + 1))
    else
        # Some units (targets, masked) can't be 'stopped' but can be disabled.
        if [[ "${RESTORE}" -eq 1 ]]; then
            if systemctl enable "${unit}" >/dev/null 2>&1; then
                _ok "${unit}: ${state_before} -> enabled (could not start)"
                changed=$((changed + 1))
            else
                _err "${unit}: ${_ACTION_VERB} failed (${state_before})"
                failed=$((failed + 1))
            fi
        else
            if systemctl disable "${unit}" >/dev/null 2>&1; then
                _ok "${unit}: ${state_before} -> disabled (could not stop)"
                changed=$((changed + 1))
            else
                _err "${unit}: disable failed (${state_before})"
                failed=$((failed + 1))
            fi
        fi
    fi
done

echo "" >&2
if [[ "${DRY_RUN}" -eq 1 ]]; then
    _info "dry-run complete. ${skipped} not installed."
    exit 0
fi

_info "summary: ${changed} ${_ACTION_VERB}, ${skipped} skipped (not installed), ${failed} failed"
[[ "${failed}" -eq 0 ]] || exit 1
