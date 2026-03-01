#!/bin/bash
# Git wrapper that prevents operations on the main repo

if [[ ! -f ".AGENT_WORKSPACE" ]]; then
    echo "ERROR: Not in isolated workspace" >&2
    exit 1
fi

MAIN_REPO="/home/julian/homelab/bsd_router_test"

# Block dangerous operations on main repo
case "$1" in
    push|pull|fetch)
        if git remote get-url origin 2>/dev/null | grep -q "${MAIN_REPO}"; then
            echo "ERROR: Cannot $1 from isolated workspace" >&2
            echo "Use merge_changes.sh to transfer changes" >&2
            exit 1
        fi
        ;;
esac

exec /usr/bin/git "$@"
