#!/bin/bash
# Test script to validate the agent-jail setup

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASSED=0
FAILED=0

# Color codes
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_test() {
    printf "Testing: %-50s" "$1"
}

pass() {
    echo -e "${GREEN}✓ PASS${NC}"
    PASSED=$((PASSED + 1))
}

fail() {
    echo -e "${RED}✗ FAIL${NC}"
    if [[ -n "${1:-}" ]]; then
        echo "  Error: $1"
    fi
    FAILED=$((FAILED + 1))
}

warn() {
    echo -e "${YELLOW}⚠ WARN${NC}"
    if [[ -n "${1:-}" ]]; then
        echo "  Warning: $1"
    fi
}

echo "=== Agent Jail Setup Validation ==="
echo ""

# Test 1: Check if scripts exist
print_test "Script files exist"
if [[ -f "${PROJECT_ROOT}/scripts/create_isolated_test_env.sh" ]] && \
   [[ -f "${PROJECT_ROOT}/scripts/path_validator.py" ]] && \
   [[ -f "${PROJECT_ROOT}/scripts/run_tests_safely.sh" ]] && \
   [[ -f "${PROJECT_ROOT}/scripts/git_wrapper.sh" ]]; then
    pass
else
    fail "Missing script files"
fi

# Test 2: Check if scripts are executable
print_test "Scripts are executable"
if [[ -x "${PROJECT_ROOT}/scripts/create_isolated_test_env.sh" ]] && \
   [[ -x "${PROJECT_ROOT}/scripts/path_validator.py" ]] && \
   [[ -x "${PROJECT_ROOT}/scripts/run_tests_safely.sh" ]] && \
   [[ -x "${PROJECT_ROOT}/scripts/git_wrapper.sh" ]]; then
    pass
else
    fail "Scripts not executable"
fi

# Test 3: Check bash syntax
print_test "Bash scripts syntax valid"
if bash -n "${PROJECT_ROOT}/scripts/create_isolated_test_env.sh" 2>/dev/null && \
   bash -n "${PROJECT_ROOT}/scripts/run_tests_safely.sh" 2>/dev/null && \
   bash -n "${PROJECT_ROOT}/scripts/git_wrapper.sh" 2>/dev/null; then
    pass
else
    fail "Syntax errors in bash scripts"
fi

# Test 4: Check Python syntax
print_test "Python script syntax valid"
if python3 -m py_compile "${PROJECT_ROOT}/scripts/path_validator.py" 2>/dev/null; then
    pass
else
    fail "Syntax errors in Python script"
fi

# Test 5: Test PathValidator import
print_test "PathValidator can be imported"
if python3 -c "import sys; sys.path.insert(0, '${PROJECT_ROOT}/scripts'); from path_validator import PathValidator" 2>/dev/null; then
    pass
else
    fail "Cannot import PathValidator"
fi

# Test 6: Check prerequisites
print_test "Git is installed"
if command -v git &> /dev/null; then
    pass
else
    fail "git not found"
fi

print_test "Python3 is installed"
if command -v python3 &> /dev/null; then
    pass
else
    fail "python3 not found"
fi

print_test "jq is installed (optional)"
if command -v jq &> /dev/null; then
    pass
else
    warn "jq not found (recommended)"
fi

# Test 7: Check main repository
print_test "Main repository exists"
if [[ -d "/home/julian/homelab/bsd_router_test" ]]; then
    pass
elif [[ -d "/home/julian/homelab/bsd_router_test/.git" ]]; then
    pass
else
    warn "Main repo not found at /home/julian/homelab/bsd_router_test"
fi

# Test 8: Check if /tmp is writable
print_test "/tmp directory is writable"
if [[ -w "/tmp" ]]; then
    pass
else
    fail "/tmp is not writable"
fi

# Test 9: Check documentation files
print_test "Documentation exists"
if [[ -f "${PROJECT_ROOT}/README.md" ]] && \
   [[ -f "${PROJECT_ROOT}/QUICKSTART.md" ]]; then
    pass
else
    fail "Missing documentation files"
fi

# Test 10: Check example files
print_test "Example files exist"
if [[ -f "${PROJECT_ROOT}/examples/.aider.conf.yml" ]] && \
   [[ -f "${PROJECT_ROOT}/examples/example_agent.py" ]]; then
    pass
else
    fail "Missing example files"
fi

# Test 11: Test path validator with mock config
print_test "PathValidator logic works"
TEMP_CONFIG=$(mktemp)
cat > "${TEMP_CONFIG}" << 'EOF'
{
  "workspace_root": "/tmp/test_workspace",
  "allowed_paths": ["/tmp/test_workspace"],
  "forbidden_paths": ["/etc", "/home"]
}
EOF

if python3 "${PROJECT_ROOT}/scripts/path_validator.py" "${TEMP_CONFIG}" "/tmp/test_workspace/file.txt" &>/dev/null; then
    if ! python3 "${PROJECT_ROOT}/scripts/path_validator.py" "${TEMP_CONFIG}" "/etc/passwd" &>/dev/null; then
        pass
    else
        fail "PathValidator allowed forbidden path"
    fi
else
    fail "PathValidator rejected allowed path"
fi
rm -f "${TEMP_CONFIG}"

# Summary
echo ""
echo "=== Test Summary ==="
echo -e "${GREEN}Passed: ${PASSED}${NC}"
if [[ ${FAILED} -gt 0 ]]; then
    echo -e "${RED}Failed: ${FAILED}${NC}"
fi
echo ""

if [[ ${FAILED} -eq 0 ]]; then
    echo -e "${GREEN}✓ All tests passed!${NC}"
    echo ""
    echo "Your agent-jail setup is ready to use."
    echo "Run: bash scripts/demo.sh"
    exit 0
else
    echo -e "${RED}✗ Some tests failed.${NC}"
    echo ""
    echo "Please fix the issues above before using agent-jail."
    exit 1
fi
