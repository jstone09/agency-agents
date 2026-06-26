#!/usr/bin/env bash
#
# test-install-errors.sh -- Test error handling in install.sh when integration dirs are missing.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# Source install.sh
# It should not execute main because of the BASH_SOURCE guard we added.
source "$REPO_ROOT/scripts/install.sh"

# Setup temporary test environment
TEST_TMP=$(mktemp -d)
trap 'rm -rf "$TEST_TMP"' EXIT

# Mock HOME and REPO_ROOT/INTEGRATIONS for the script
export HOME="$TEST_TMP/fake_home"
mkdir -p "$HOME"

# We need to override INTEGRATIONS which is set at top level of install.sh
# Since we sourced it, we can just redefine it here.
INTEGRATIONS="$TEST_TMP/fake_integrations"
mkdir -p "$INTEGRATIONS"

errors=0

assert_fail() {
  local func="$1"
  local expected_msg="$2"
  local output
  output=$( { "$func"; } 2>&1 ) || local exit_code=$?

  if [[ ${exit_code:-0} -eq 0 ]]; then
    echo "FAIL: $func should have failed"
    errors=$((errors + 1))
    return
  fi

  if [[ ! "$output" =~ "$expected_msg" ]]; then
    echo "FAIL: $func error message did not match"
    echo "  Expected: $expected_msg"
    echo "  Actual:   $output"
    errors=$((errors + 1))
    return
  fi

  echo "PASS: $func failed as expected with message: $expected_msg"
}

header "Testing Installation Error Cases"

# 1. Antigravity
assert_fail "install_antigravity" "integrations/antigravity missing"

# 2. Gemini CLI
assert_fail "install_gemini_cli" "integrations/gemini-cli missing"
mkdir -p "$INTEGRATIONS/gemini-cli"
assert_fail "install_gemini_cli" "integrations/gemini-cli/gemini-extension.json missing"
touch "$INTEGRATIONS/gemini-cli/gemini-extension.json"
assert_fail "install_gemini_cli" "integrations/gemini-cli/skills missing"

# 3. OpenCode
assert_fail "install_opencode" "integrations/opencode missing"

# 4. OpenClaw
assert_fail "install_openclaw" "integrations/openclaw missing"

# 5. Cursor
assert_fail "install_cursor" "integrations/cursor missing"

# 6. Aider
assert_fail "install_aider" "integrations/aider/CONVENTIONS.md missing"

# 7. Windsurf
assert_fail "install_windsurf" "integrations/windsurf/.windsurfrules missing"

# 8. Qwen
assert_fail "install_qwen" "integrations/qwen missing"

if [[ $errors -gt 0 ]]; then
  echo ""
  echo "FAILED: $errors test(s) failed."
  exit 1
else
  echo ""
  ok "All error tests passed!"
  exit 0
fi
