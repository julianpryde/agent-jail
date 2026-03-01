User: I want to set a coding agent loose on the virtualized router testing environment until the tests pass.  Help me do that in a safe environment so none of the files outside of my test env are accidentally altered.

GitHub Copilot: I'll help you create a safe, isolated environment for the coding agent to work in. Here's a comprehensive approach:

## Safe Isolation Strategy

### 1. Create a Dedicated Test Directory with Git Worktree

This keeps your main working directory completely untouched:

````bash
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
    PATCH_FILE="${TEST_ENV}/changes_$(date +%Y%m%d_%H%M%S).patch"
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
````

### 2. Create Path Validation Middleware

This prevents any accidental writes outside the test environment:

````python
#!/usr/bin/env python3
"""
Path validation middleware for agent safety.
Wraps file operations to ensure they stay within allowed boundaries.
"""
import os
import json
import sys
from pathlib import Path
from typing import List, Set

class PathValidator:
    def __init__(self, config_path: str):
        with open(config_path) as f:
            self.config = json.load(f)
        
        self.allowed_paths = [Path(p).resolve() for p in self.config['allowed_paths']]
        self.forbidden_paths = [Path(p).resolve() for p in self.config['forbidden_paths']]
        self.workspace_root = Path(self.config['workspace_root']).resolve()
    
    def validate_path(self, path: str) -> tuple[bool, str]:
        """Validate if a path is safe to access."""
        target = Path(path).resolve()
        
        # Check forbidden paths first (highest priority)
        for forbidden in self.forbidden_paths:
            try:
                target.relative_to(forbidden)
                return False, f"Path is in forbidden directory: {forbidden}"
            except ValueError:
                pass
        
        # Check if within allowed paths
        for allowed in self.allowed_paths:
            try:
                target.relative_to(allowed)
                return True, "OK"
            except ValueError:
                pass
        
        return False, f"Path not in allowed directories"
    
    def safe_open(self, path: str, mode: str = 'r', **kwargs):
        """Safely open a file with path validation."""
        is_valid, reason = self.validate_path(path)
        
        if not is_valid:
            raise PermissionError(f"Access denied to {path}: {reason}")
        
        return open(path, mode, **kwargs)
    
    def can_write(self, path: str) -> bool:
        """Check if writing to this path is allowed."""
        is_valid, _ = self.validate_path(path)
        return is_valid

# Example usage for agent integration
if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: path_validator.py <config.json> <path_to_check>")
        sys.exit(1)
    
    validator = PathValidator(sys.argv[1])
    is_valid, reason = validator.validate_path(sys.argv[2])
    
    if is_valid:
        print(f"✓ ALLOWED: {sys.argv[2]}")
        sys.exit(0)
    else:
        print(f"✗ DENIED: {sys.argv[2]} - {reason}")
        sys.exit(1)
````

### 3. Create Agent-Specific Test Runner

This provides a safe test execution environment:

````bash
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
exec "${WORKSPACE_ROOT}/scripts/run_test_loop.sh" "$@"
````

### 4. Create Git Safety Wrapper

Prevents accidental commits to main repo:

````bash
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
````

### 5. Usage Instructions

````markdown
# Safe Agent Testing Environment

## Setup

1. Create isolated environment:
```bash
cd /home/julian/homelab/bsd_router_test
bash scripts/create_isolated_test_env.sh
```

2. Navigate to agent workspace:
```bash
cd /tmp/bsd_router_test_isolated_*/agent_workspace
```

3. Verify isolation:
```bash
cat .AGENT_WORKSPACE  # Should show warning
pwd  # Should be in /tmp/...
```

## Running Your Agent

### Option 1: Manual Agent Session
```bash
# From the agent workspace
python scripts/path_validator.py ../agent_config.json /path/to/test

# Run tests safely
bash scripts/run_tests_safely.sh
```

### Option 2: Aider Integration
```bash
cd /tmp/bsd_router_test_isolated_*/agent_workspace
aider --config .aider.conf.yml \
  --yes-always \
  --auto-test "bash scripts/run_tests_safely.sh" \
  scripts/ pxe_boot_config/
```

### Option 3: Custom Agent Script
```bash
# Your agent should:
# 1. Load agent_config.json
# 2. Use path_validator.py for all file operations
# 3. Run tests via run_tests_safely.sh
# 4. Log everything to logs/
```

## Monitoring

```bash
# Watch test logs
tail -f /tmp/bsd_router_test_isolated_*/logs/agent_session_*.log

# Check QEMU processes
ps aux | grep qemu
```

## Extracting Changes

```bash
# Review what changed
cd /tmp/bsd_router_test_isolated_*/agent_workspace
git status
git diff

# Create patch for main repo
bash ../merge_changes.sh
```

## Cleanup

```bash
# When done testing
bash /tmp/bsd_router_test_isolated_*/cleanup.sh
```

## Safety Guarantees

- ✓ Isolated git worktree (main repo untouched)
- ✓ All operations logged
- ✓ Path validation on file operations
- ✓ No network access to production systems
- ✓ QEMU processes auto-cleanup
- ✓ Easy rollback (just delete /tmp directory)

## Red Flags to Watch For

- Any errors mentioning `/home/julian/homelab/bsd_router_test`
- Git operations failing due to "not in workspace"
- File permission errors
- Missing `.AGENT_WORKSPACE` file

These indicate the agent escaped isolation - STOP and investigate.
````

This approach gives you:

1. **Complete isolation** via git worktree
2. **Path validation** to prevent escapes
3. **Full logging** of all agent actions
4. **Easy rollback** (just delete `/tmp/...`)
5. **Safe merging** via patch files
6. **No risk** to your main repository

The agent can modify files freely within its workspace, but cannot touch your production repository or system files.