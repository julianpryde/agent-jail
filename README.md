# Safe Agent Testing Environment

This project provides a safe, isolated environment for running coding agents on your test infrastructure without risking accidental modifications to your main repository or system files.

## Overview

The environment creates an isolated git worktree in `/tmp/` where agents can freely modify files, run tests, and iterate on code changes. All changes are isolated from your main repository until you explicitly review and merge them.

## Setup

1. **Create isolated environment:**
   ```bash
   cd /home/julian/homelab/agent-jail
   bash scripts/create_isolated_test_env.sh
   ```

   This will:
   - Create a new directory in `/tmp/bsd_router_test_isolated_<timestamp>/`
   - Set up a git worktree pointing to your main repository
   - Create configuration files and helper scripts
   - Set up logging and artifact directories

2. **Navigate to agent workspace:**
   ```bash
   cd /tmp/bsd_router_test_isolated_*/agent_workspace
   ```

3. **Verify isolation:**
   ```bash
   cat .AGENT_WORKSPACE  # Should show warning message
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

Your agent should:
1. Load `agent_config.json`
2. Use `path_validator.py` for all file operations
3. Run tests via `run_tests_safely.sh`
4. Log everything to `logs/`

## Monitoring

```bash
# Watch test logs
tail -f /tmp/bsd_router_test_isolated_*/logs/agent_session_*.log

# Check QEMU processes
ps aux | grep qemu

# View test artifacts
ls -la /tmp/bsd_router_test_isolated_*/artifacts/
```

## Extracting Changes

Once the agent has successfully modified code and tests are passing:

```bash
# Review what changed
cd /tmp/bsd_router_test_isolated_*/agent_workspace
git status
git diff

# Create patch for main repo
bash ../merge_changes.sh
```

This will:
- Show all changes made by the agent
- Prompt you to create a patch file
- Save the patch to the test environment directory

To apply the patch to your main repository:

```bash
cd /home/julian/homelab/bsd_router_test
git apply /tmp/bsd_router_test_isolated_*/changes_*.patch
```

## Cleanup

When done testing:

```bash
# Clean up the isolated environment
bash /tmp/bsd_router_test_isolated_*/cleanup.sh
```

This will:
- Remove the git worktree
- Delete the entire test environment from `/tmp/`
- Free up disk space

## Safety Guarantees

- ✓ **Isolated git worktree** - Main repo remains untouched
- ✓ **All operations logged** - Full audit trail of agent actions
- ✓ **Path validation** - Prevents access to forbidden directories
- ✓ **No network access** - Isolated from production systems
- ✓ **QEMU auto-cleanup** - Test VMs cleaned up automatically
- ✓ **Easy rollback** - Just delete `/tmp/` directory

## Configuration

The `agent_config.json` file controls which paths the agent can access:

```json
{
  "workspace_root": "<agent_workspace>",
  "allowed_paths": [
    "<workspace>/scripts/",
    "<workspace>/pxe_boot_config/",
    "<workspace>/router_config/",
    "<workspace>/images/",
    "<workspace>/.github/",
    "<test_env>/logs/",
    "<test_env>/artifacts/"
  ],
  "forbidden_paths": [
    "/home/julian/homelab/bsd_router_test",
    "/home/julian/.ssh",
    "/etc",
    "/usr",
    "/boot"
  ]
}
```

Modify these paths as needed for your environment.

## Red Flags to Watch For

If you see any of these, the agent may have escaped isolation - **STOP and investigate:**

- ❌ Errors mentioning `/home/julian/homelab/bsd_router_test`
- ❌ Git operations failing due to "not in workspace"
- ❌ File permission errors for system directories
- ❌ Missing `.AGENT_WORKSPACE` file
- ❌ Changes appearing in main repository unexpectedly

## Architecture

```
/tmp/bsd_router_test_isolated_<timestamp>/
├── agent_workspace/          # Git worktree (agent works here)
│   ├── .AGENT_WORKSPACE      # Safety marker file
│   ├── scripts/              # Test and build scripts
│   ├── pxe_boot_config/      # PXE configuration
│   └── ...                   # Other project files
├── logs/                     # Agent session logs
├── artifacts/                # Test artifacts
├── agent_config.json         # Path validation config
├── run_agent.sh              # Agent launcher
├── merge_changes.sh          # Change extraction tool
└── cleanup.sh                # Environment cleanup
```

## Scripts Reference

### `create_isolated_test_env.sh`
Creates the isolated environment with git worktree and configuration files.

### `path_validator.py`
Python middleware that validates file paths before allowing access. Can be imported by custom agent scripts.

### `run_tests_safely.sh`
Wrapper for running tests with proper environment setup and cleanup.

### `git_wrapper.sh`
Git command wrapper that prevents dangerous operations on the main repository.

## Troubleshooting

**Problem:** Git worktree creation fails
```bash
# Remove any stale worktrees
cd /home/julian/homelab/bsd_router_test
git worktree prune
```

**Problem:** Permission denied errors
```bash
# Verify you're in the isolated workspace
pwd
cat .AGENT_WORKSPACE
```

**Problem:** QEMU processes not cleaning up
```bash
# Manually kill QEMU processes
pkill -f 'qemu-system'
```

## Best Practices

1. **Always verify isolation** before starting the agent
2. **Monitor logs** during agent execution
3. **Review changes carefully** before merging to main repo
4. **Clean up regularly** to free disk space
5. **Use git commits** within the workspace to track agent iterations
6. **Test patches** in a separate branch before applying to main

## Example Workflow

```bash
# 1. Create environment
cd /home/julian/homelab/agent-jail
bash scripts/create_isolated_test_env.sh

# 2. Navigate to workspace
cd /tmp/bsd_router_test_isolated_*/agent_workspace

# 3. Run agent (example with aider)
aider --auto-test "bash scripts/run_tests_safely.sh" scripts/

# 4. Monitor progress
tail -f ../logs/agent_session_*.log

# 5. Review changes
git diff

# 6. Extract successful changes
bash ../merge_changes.sh

# 7. Apply to main repo
cd /home/julian/homelab/bsd_router_test
git apply /tmp/bsd_router_test_isolated_*/changes_*.patch

# 8. Clean up
bash /tmp/bsd_router_test_isolated_*/cleanup.sh
```

## License

This is part of the homelab infrastructure project.
