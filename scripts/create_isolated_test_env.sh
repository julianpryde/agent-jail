#!/bin/bash
set -euo pipefail

MAIN_REPO="/home/julian/homelab/bsd_router_test"
TEST_ENV="/tmp/bsd_router_test_isolated_$(date +%s)"
AGENT_WORKSPACE="${TEST_ENV}/agent_workspace"

echo "Creating isolated test environment at: ${TEST_ENV}"

# Create the test environment directory structure
mkdir -p "${AGENT_WORKSPACE}"
mkdir -p "${TEST_ENV}/logs"
mkdir -p "${TEST_ENV}/artifacts"

# Use git worktree to create a completely separate working directory
cd "${MAIN_REPO}"
git worktree add "${AGENT_WORKSPACE}" HEAD

# Create a safety marker file
cat > "${AGENT_WORKSPACE}/.AGENT_WORKSPACE" << 'EOF'
# WARNING: This is an isolated agent workspace
# Changes here will NOT affect the main repository unless explicitly merged
# Main repo: /home/julian/homelab/bsd_router_test
EOF

# Create agent configuration
cat > "${TEST_ENV}/agent_config.json" << EOF
{
  "workspace_root": "${AGENT_WORKSPACE}",
  "allowed_paths": [
    "${AGENT_WORKSPACE}/scripts/",
    "${AGENT_WORKSPACE}/pxe_boot_config/",
    "${AGENT_WORKSPACE}/router_config/",
    "${AGENT_WORKSPACE}/images/",
    "${AGENT_WORKSPACE}/.github/",
    "${TEST_ENV}/logs/",
    "${TEST_ENV}/artifacts/"
  ],
  "forbidden_paths": [
    "/home/julian/homelab/bsd_router_test",
    "/home/julian/.ssh",
    "/etc",
    "/usr",
    "/boot"
  ],
  "test_artifacts_dir": "${TEST_ENV}/artifacts",
  "log_dir": "${TEST_ENV}/logs"
}
EOF

# Create a wrapper script for the agent
cat > "${TEST_ENV}/run_agent.sh" << 'WRAPPER'
#!/bin/bash
set -euo pipefail

CONFIG_FILE="$(dirname "$0")/agent_config.json"
WORKSPACE=$(jq -r '.workspace_root' "$CONFIG_FILE")
LOG_DIR=$(jq -r '.log_dir' "$CONFIG_FILE")

# Verify we're in the isolated workspace
if [[ ! -f "${WORKSPACE}/.AGENT_WORKSPACE" ]]; then
    echo "ERROR: Not in isolated workspace!" >&2
    exit 1
fi

# Set restrictive environment variables
export HOME="${WORKSPACE}"
export PWD="${WORKSPACE}"
cd "${WORKSPACE}"

# Log all operations
exec > >(tee -a "${LOG_DIR}/agent_session_$(date +%Y%m%d_%H%M%S).log") 2>&1

echo "=== Agent Session Started: $(date) ==="
echo "Workspace: ${WORKSPACE}"
echo "Config: ${CONFIG_FILE}"

# Run the agent with your preferred tool
# Example: aider, cursor, or custom agent script
# "$@"

echo "=== Agent Session Ended: $(date) ==="
WRAPPER

chmod +x "${TEST_ENV}/run_agent.sh"

# Create cleanup script
cat > "${TEST_ENV}/cleanup.sh" << CLEANUP
#!/bin/bash
set -euo pipefail

echo "Cleaning up test environment..."
cd "${MAIN_REPO}"
git worktree remove --force "${AGENT_WORKSPACE}" || true
rm -rf "${TEST_ENV}"
echo "Cleanup complete."
CLEANUP

chmod +x "${TEST_ENV}/cleanup.sh"

# Create a merge helper script
cat > "${TEST_ENV}/merge_changes.sh" << 'MERGE'
#!/bin/bash
set -euo pipefail

CONFIG_FILE="$(dirname "$0")/agent_config.json"
WORKSPACE=$(jq -r '.workspace_root' "$CONFIG_FILE")
MAIN_REPO="/home/julian/homelab/bsd_router_test"

echo "=== Review Changes ==="
cd "${WORKSPACE}"
git status
git diff

read -p "Do you want to create a patch file? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    PATCH_FILE="$(dirname "$0")/changes_$(date +%Y%m%d_%H%M%S).patch"
    git diff > "${PATCH_FILE}"
    echo "Patch saved to: ${PATCH_FILE}"
    echo "To apply: cd ${MAIN_REPO} && git apply ${PATCH_FILE}"
fi
MERGE

chmod +x "${TEST_ENV}/merge_changes.sh"

echo "✓ Isolated test environment created"
echo ""
echo "Environment details:"
echo "  Test root: ${TEST_ENV}"
echo "  Agent workspace: ${AGENT_WORKSPACE}"
echo "  Configuration: ${TEST_ENV}/agent_config.json"
echo ""
echo "Next steps:"
echo "  1. cd ${AGENT_WORKSPACE}"
echo "  2. Run your agent/tests"
echo "  3. Review changes: ${TEST_ENV}/merge_changes.sh"
echo "  4. Cleanup: ${TEST_ENV}/cleanup.sh"
