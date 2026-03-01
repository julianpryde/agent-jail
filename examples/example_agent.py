#!/usr/bin/env python3
"""
Example custom agent script using the path validator.

This demonstrates how to integrate the PathValidator into your own
agent or automation scripts.
"""
import sys
import os
from pathlib import Path

# Add scripts directory to path to import path_validator
SCRIPT_DIR = Path(__file__).parent.parent / 'scripts'
sys.path.insert(0, str(SCRIPT_DIR))

from path_validator import PathValidator

def example_agent_with_validation():
    """Example agent that safely reads and writes files."""
    
    # Initialize validator with config
    # First, try to find agent_config.json in isolated workspace
    config_path = Path(__file__).parent.parent.parent / 'agent_config.json'
    
    # If not in isolated workspace, create a mock config for demonstration
    if not config_path.exists():
        print("ℹ Not running in isolated workspace, creating mock config for demo")
        import tempfile
        import json
        
        # Create a temporary config for demonstration
        temp_config = tempfile.NamedTemporaryFile(mode='w', suffix='.json', delete=False)
        workspace_root = Path(__file__).parent.parent.resolve()
        
        mock_config = {
            "workspace_root": str(workspace_root),
            "allowed_paths": [
                str(workspace_root / "scripts"),
                str(workspace_root / "examples"),
                "/tmp"
            ],
            "forbidden_paths": [
                "/etc",
                "/usr",
                "/boot",
                "/root",
                str(Path.home() / ".ssh")
            ]
        }
        
        json.dump(mock_config, temp_config)
        temp_config.close()
        config_path = Path(temp_config.name)
        print(f"Using mock config: {config_path}\n")
    
    validator = PathValidator(str(config_path))
    
    # Example 1: Check if a path is safe before accessing
    test_file = validator.workspace_root / 'scripts' / 'test.txt'
    
    is_valid, reason = validator.validate_path(str(test_file))
    if is_valid:
        print(f"✓ Can access: {test_file}")
        
        # Example 2: Use safe_open to automatically validate
        try:
            # Ensure the directory exists
            test_file.parent.mkdir(parents=True, exist_ok=True)
            with validator.safe_open(str(test_file), 'w') as f:
                f.write("Hello from safe agent!\n")
            print(f"✓ Successfully wrote to {test_file}")
            
            # Clean up test file
            if test_file.exists():
                test_file.unlink()
                print(f"✓ Cleaned up test file")
        except PermissionError as e:
            print(f"✗ Permission denied: {e}")
        except Exception as e:
            print(f"✗ Error: {e}")
    else:
        print(f"✗ Cannot access: {test_file} - {reason}")
    
    # Example 3: Try to access forbidden path (should fail)
    forbidden_path = "/etc/passwd"
    
    is_valid, reason = validator.validate_path(forbidden_path)
    if is_valid:
        print(f"✗ SECURITY ERROR: Accessed forbidden path {forbidden_path}")
        return 1
    else:
        print(f"✓ Correctly blocked access to: {forbidden_path}")
        print(f"  Reason: {reason}")
    
    # Example 4: Agent workflow - read files, process, write results
    workspace = validator.workspace_root
    print(f"\n=== Agent Workspace: {workspace} ===")
    
    # List allowed directories
    print("\nAllowed directories:")
    for allowed_path in validator.allowed_paths:
        print(f"  - {allowed_path}")
    
    # List forbidden directories
    print("\nForbidden directories:")
    for forbidden_path in validator.forbidden_paths:
        print(f"  - {forbidden_path}")
    
    return 0


def example_file_processor(validator, input_path, output_path):
    """Example: Process a file safely."""
    
    # Validate both paths
    if not validator.can_write(input_path):
        raise PermissionError(f"Cannot read from {input_path}")
    
    if not validator.can_write(output_path):
        raise PermissionError(f"Cannot write to {output_path}")
    
    # Process file
    with validator.safe_open(input_path, 'r') as f:
        content = f.read()
    
    # Transform content (example: convert to uppercase)
    processed = content.upper()
    
    # Write result
    with validator.safe_open(output_path, 'w') as f:
        f.write(processed)
    
    print(f"✓ Processed {input_path} -> {output_path}")


if __name__ == "__main__":
    print("=== Example Agent with Path Validation ===\n")
    
    try:
        sys.exit(example_agent_with_validation())
    except Exception as e:
        print(f"\n✗ Error: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
