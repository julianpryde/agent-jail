#!/bin/bash
# Example demonstration of the agent jail workflow

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "=== Agent Jail Demo ==="
echo ""
echo "This script demonstrates the agent jail workflow."
echo ""
echo "Prerequisites:"
echo "  - Main repository at: /home/julian/homelab/bsd_router_test"
echo "  - Git installed"
echo "  - Python 3"
echo "  - jq (for JSON parsing)"
echo ""

# Check prerequisites
echo "Checking prerequisites..."
if ! command -v git &> /dev/null; then
    echo "ERROR: git not found"
    exit 1
fi

if ! command -v python3 &> /dev/null; then
    echo "ERROR: python3 not found"
    exit 1
fi

if ! command -v jq &> /dev/null; then
    echo "WARNING: jq not found (optional but recommended)"
    echo "Install with: sudo apt install jq"
fi

echo "✓ Prerequisites met"
echo ""

# Check if main repo exists
if [[ ! -d "/home/julian/homelab/bsd_router_test" ]]; then
    echo "WARNING: Main repository not found at /home/julian/homelab/bsd_router_test"
    echo "This demo requires the main repository to exist."
    echo ""
    echo "If your repository is elsewhere, edit the paths in:"
    echo "  - scripts/create_isolated_test_env.sh"
    echo "  - scripts/git_wrapper.sh"
    exit 1
fi

echo "Main repository found: /home/julian/homelab/bsd_router_test"
echo ""

# Show usage
echo "=== Usage ==="
echo ""
echo "1. Create isolated environment:"
echo "   $ bash ${PROJECT_ROOT}/scripts/create_isolated_test_env.sh"
echo ""
echo "2. Navigate to workspace:"
echo "   $ cd /tmp/bsd_router_test_isolated_*/agent_workspace"
echo ""
echo "3. Verify isolation:"
echo "   $ cat .AGENT_WORKSPACE"
echo ""
echo "4. Run agent or tests:"
echo "   $ bash scripts/run_tests_safely.sh <test_command>"
echo ""
echo "5. Review changes:"
echo "   $ git diff"
echo ""
echo "6. Extract changes:"
echo "   $ bash ../merge_changes.sh"
echo ""
echo "7. Clean up:"
echo "   $ bash /tmp/bsd_router_test_isolated_*/cleanup.sh"
echo ""

read -p "Create isolated environment now? (y/n) " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Exiting. Run this script again when ready."
    exit 0
fi

echo ""
echo "Creating isolated environment..."
bash "${PROJECT_ROOT}/scripts/create_isolated_test_env.sh"
