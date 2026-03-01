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
