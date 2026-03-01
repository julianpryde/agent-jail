# Quick Start Guide

## TL;DR

```bash
# 1. Create isolated environment
bash scripts/create_isolated_test_env.sh

# 2. Go to workspace
cd /tmp/bsd_router_test_isolated_*/agent_workspace

# 3. Run your agent
# ... make changes ...

# 4. Review and merge changes
bash ../merge_changes.sh

# 5. Clean up
bash ../cleanup.sh
```

## Prerequisites

- Git installed
- Python 3 installed
- Main repository at `/home/julian/homelab/bsd_router_test`
- (Optional) `jq` for JSON parsing: `sudo apt install jq`

## Commands

### Setup
```bash
# Demo walkthrough
bash scripts/demo.sh

# Create isolated environment
bash scripts/create_isolated_test_env.sh
```

### During Agent Session
```bash
# Monitor progress
bash scripts/monitor_agent.sh

# Validate a path
python3 scripts/path_validator.py ../agent_config.json /path/to/check

# Run tests safely
bash scripts/run_tests_safely.sh [test_command]
```

### After Agent Session
```bash
# Review changes
cd /tmp/bsd_router_test_isolated_*/agent_workspace
git status
git diff

# Extract changes
bash ../merge_changes.sh

# Apply to main repo
cd /home/julian/homelab/bsd_router_test
git apply /tmp/bsd_router_test_isolated_*/changes_*.patch

# Clean up
bash /tmp/bsd_router_test_isolated_*/cleanup.sh
```

## With Aider

```bash
cd /tmp/bsd_router_test_isolated_*/agent_workspace

# Copy example config
cp /home/julian/homelab/agent-jail/examples/.aider.conf.yml .

# Run aider
aider --auto-test "bash scripts/run_tests_safely.sh" scripts/
```

## With Custom Agent

```bash
cd /tmp/bsd_router_test_isolated_*/agent_workspace

# Use example as template
cp /home/julian/homelab/agent-jail/examples/example_agent.py .

# Modify and run
python3 example_agent.py
```

## Safety Checks

Your changes are safe if:
- ✓ You see `.AGENT_WORKSPACE` file in workspace
- ✓ `pwd` shows `/tmp/bsd_router_test_isolated_*`
- ✓ No errors mention `/home/julian/homelab/bsd_router_test`

⚠️ STOP if:
- ✗ Missing `.AGENT_WORKSPACE` file
- ✗ Changes appear in main repo unexpectedly
- ✗ Permission errors for forbidden paths

## File Locations

```
agent-jail/
├── README.md              # Full documentation
├── QUICKSTART.md          # This file
├── scripts/
│   ├── create_isolated_test_env.sh   # Setup script
│   ├── run_tests_safely.sh           # Test runner
│   ├── path_validator.py             # Path validation
│   ├── git_wrapper.sh                # Git safety wrapper
│   ├── monitor_agent.sh              # Monitor sessions
│   └── demo.sh                       # Interactive demo
└── examples/
    ├── .aider.conf.yml    # Aider configuration
    └── example_agent.py   # Custom agent example
```

## Workflow Example

```bash
# Terminal 1: Setup and run agent
cd /home/julian/homelab/agent-jail
bash scripts/create_isolated_test_env.sh
cd /tmp/bsd_router_test_isolated_*/agent_workspace
aider --auto-test "bash scripts/run_tests_safely.sh" scripts/

# Terminal 2: Monitor progress
cd /home/julian/homelab/agent-jail
bash scripts/monitor_agent.sh
# Select option 1 to watch logs

# After tests pass:
cd /tmp/bsd_router_test_isolated_*/agent_workspace
git diff > /tmp/my_changes.patch
cd /home/julian/homelab/bsd_router_test
git apply /tmp/my_changes.patch
git commit -am "Applied agent changes"

# Clean up
bash /tmp/bsd_router_test_isolated_*/cleanup.sh
```

## Troubleshooting

**"No isolated environment found"**
```bash
bash scripts/create_isolated_test_env.sh
```

**"git worktree add failed"**
```bash
cd /home/julian/homelab/bsd_router_test
git worktree prune
```

**"Permission denied"**
```bash
# Check isolation
cat .AGENT_WORKSPACE
pwd
```

**QEMU processes not stopping**
```bash
pkill -f qemu-system
```

## Next Steps

1. Read [README.md](README.md) for full documentation
2. Run `bash scripts/demo.sh` for interactive walkthrough
3. Try `examples/example_agent.py` to test path validation
4. Customize `agent_config.json` for your needs

## Support

- Check logs: `/tmp/bsd_router_test_isolated_*/logs/`
- Review config: `/tmp/bsd_router_test_isolated_*/agent_config.json`
- Monitor: `bash scripts/monitor_agent.sh`
