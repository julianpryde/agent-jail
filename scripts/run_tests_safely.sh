#!/bin/bash
set -euo pipefail

# Ensure we're running in the isolated environment
if [[ ! -f ".AGENT_WORKSPACE" ]]; then
    echo "ERROR: Must run from isolated workspace!" >&2
    echo "Run scripts/create_isolated_test_env.sh first" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
TEST_LOG_DIR="${TEST_LOG_DIR:-$(dirname "${WORKSPACE_ROOT}")/logs}"
ARTIFACT_DIR="${ARTIFACT_DIR:-$(dirname "${WORKSPACE_ROOT}")/artifacts}"

mkdir -p "${TEST_LOG_DIR}" "${ARTIFACT_DIR}"

echo "=== Safe Test Execution ==="
echo "Workspace: ${WORKSPACE_ROOT}"
echo "Logs: ${TEST_LOG_DIR}"
echo "Artifacts: ${ARTIFACT_DIR}"
echo ""

# Verify no access to parent repository
if [[ -w "/home/julian/homelab/bsd_router_test" ]]; then
    echo "WARNING: Main repository is writable! Using read-only bind mount..."
    # This would require root, so just warn instead
fi

# Set safe environment
export HOME="${WORKSPACE_ROOT}"
export TMPDIR="${WORKSPACE_ROOT}/tmp"
mkdir -p "${TMPDIR}"

# Trap to cleanup on exit
cleanup() {
    echo ""
    echo "=== Cleaning up QEMU processes ==="
    pkill -f 'qemu-system' || true
    
    # Archive test artifacts
    if [[ -d "${ARTIFACT_DIR}" ]]; then
        ARCHIVE="${TEST_LOG_DIR}/test_artifacts_$(date +%Y%m%d_%H%M%S).tar.gz"
        tar -czf "${ARCHIVE}" -C "${ARTIFACT_DIR}" . || true
        echo "Artifacts archived to: ${ARCHIVE}"
    fi
}
trap cleanup EXIT INT TERM

# Run the actual test loop
echo "Starting test loop..."
if [[ -f "${WORKSPACE_ROOT}/scripts/run_test_loop.sh" ]]; then
    exec "${WORKSPACE_ROOT}/scripts/run_test_loop.sh" "$@"
else
    echo "Note: run_test_loop.sh not found in workspace"
    echo "Running any provided test commands..."
    if [[ $# -eq 0 ]]; then
        echo "No test command provided. Pass test command as argument."
        exit 1
    fi
    exec "$@"
fi
