# Import Resolution Notes

## Path Validator Import

The `path_validator.py` module can be imported from any script using the following pattern:

```python
import sys
from pathlib import Path

# Add scripts directory to path
SCRIPT_DIR = Path(__file__).parent.parent / 'scripts'
sys.path.insert(0, str(SCRIPT_DIR))

from path_validator import PathValidator
```

This works because:
- `__file__` resolves to the absolute path of the current script
- `.parent.parent` goes up two levels (e.g., from `examples/` to project root)
- `/scripts` points to where `path_validator.py` lives

## Testing Import Resolution

```bash
# Test from project root
cd /home/julian/homelab/agent-jail
python3 examples/example_agent.py

# Test from any directory
cd /tmp
python3 /home/julian/homelab/agent-jail/examples/example_agent.py

# Both should work correctly
```

## In Isolated Workspace

When copied to an isolated workspace, the same import pattern works because:

```
/tmp/bsd_router_test_isolated_*/agent_workspace/
├── scripts/
│   └── path_validator.py
└── examples/ (if copied)
    └── example_agent.py
```

The relative path resolution (`parent.parent / 'scripts'`) adapts to the new location automatically.

## Mock Config for Testing

The `example_agent.py` now includes automatic mock config generation when not in an isolated workspace:

- Creates temporary config with safe defaults
- Allows testing without running full isolation setup
- Demonstrates path validation behavior

## Common Import Issues

**Issue**: `ModuleNotFoundError: No module named 'path_validator'`
**Solution**: Ensure you're running the script with `python3 examples/example_agent.py` from project root, or use the full path.

**Issue**: `ImportError: attempted relative import with no known parent package`
**Solution**: Don't use relative imports (`from .path_validator import ...`). Use the sys.path approach shown above.

**Issue**: Path validator finds forbidden directory
**Solution**: Check your `agent_config.json` or mock config - the forbidden paths list may be too broad.
