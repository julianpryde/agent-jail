#!/bin/bash
# Monitor an active agent session in the isolated workspace

set -euo pipefail

# Find the most recent isolated environment
LATEST_ENV=$(ls -dt /tmp/bsd_router_test_isolated_* 2>/dev/null | head -1)

if [[ -z "${LATEST_ENV}" ]]; then
    echo "No isolated environment found."
    echo "Create one with: bash scripts/create_isolated_test_env.sh"
    exit 1
fi

echo "=== Monitoring Agent Session ==="
echo "Environment: ${LATEST_ENV}"
echo ""

# Function to display a section
show_section() {
    local title="$1"
    echo ""
    echo "=== ${title} ==="
}

# Show environment info
show_section "Environment Info"
echo "Workspace: ${LATEST_ENV}/agent_workspace"
echo "Logs: ${LATEST_ENV}/logs"
echo "Artifacts: ${LATEST_ENV}/artifacts"

# Check if agent workspace exists
if [[ ! -d "${LATEST_ENV}/agent_workspace" ]]; then
    echo "ERROR: Workspace not found"
    exit 1
fi

# Show git status
show_section "Git Status"
cd "${LATEST_ENV}/agent_workspace"
if git status --short | grep .; then
    echo ""
    echo "Files changed by agent"
else
    echo "No changes yet"
fi

# Show recent logs
show_section "Recent Logs"
if ls "${LATEST_ENV}/logs/"*.log 2>/dev/null | tail -1 | grep -q .; then
    LATEST_LOG=$(ls -t "${LATEST_ENV}/logs/"*.log 2>/dev/null | head -1)
    echo "Latest log: ${LATEST_LOG}"
    echo ""
    tail -20 "${LATEST_LOG}"
else
    echo "No logs found"
fi

# Show running QEMU processes
show_section "Running QEMU Processes"
if pgrep -f qemu-system &>/dev/null; then
    ps aux | grep qemu-system | grep -v grep
else
    echo "No QEMU processes running"
fi

# Show disk usage
show_section "Disk Usage"
du -sh "${LATEST_ENV}" 2>/dev/null || echo "Cannot calculate disk usage"

# Show artifact count
show_section "Test Artifacts"
if [[ -d "${LATEST_ENV}/artifacts" ]]; then
    ARTIFACT_COUNT=$(find "${LATEST_ENV}/artifacts" -type f 2>/dev/null | wc -l)
    echo "Artifacts: ${ARTIFACT_COUNT} files"
    if [[ ${ARTIFACT_COUNT} -gt 0 ]]; then
        echo ""
        ls -lh "${LATEST_ENV}/artifacts" | head -10
    fi
else
    echo "No artifacts directory"
fi

# Interactive options
echo ""
echo "=== Monitoring Options ==="
echo "1. Watch logs (tail -f)"
echo "2. Show full git diff"
echo "3. List all changed files"
echo "4. Open workspace in editor"
echo "5. Run merge_changes.sh"
echo "6. Exit"
echo ""

read -p "Select option (1-6): " -n 1 -r
echo

case $REPLY in
    1)
        echo "Watching logs (Ctrl+C to stop)..."
        if [[ -n "${LATEST_LOG:-}" ]]; then
            tail -f "${LATEST_LOG}"
        else
            echo "No log file to watch"
        fi
        ;;
    2)
        echo "=== Full Git Diff ==="
        cd "${LATEST_ENV}/agent_workspace"
        git diff
        ;;
    3)
        echo "=== Changed Files ==="
        cd "${LATEST_ENV}/agent_workspace"
        git status
        ;;
    4)
        echo "Opening workspace..."
        cd "${LATEST_ENV}/agent_workspace"
        if command -v code &> /dev/null; then
            code .
        elif command -v nano &> /dev/null; then
            nano .
        else
            echo "No editor found. Workspace: ${LATEST_ENV}/agent_workspace"
        fi
        ;;
    5)
        echo "Running merge_changes.sh..."
        bash "${LATEST_ENV}/merge_changes.sh"
        ;;
    6)
        echo "Exiting monitor"
        exit 0
        ;;
    *)
        echo "Invalid option"
        exit 1
        ;;
esac
