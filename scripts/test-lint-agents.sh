#!/usr/bin/env bash
#
# Tests for scripts/lint-agents.sh
#

set -u

LINT_SCRIPT="scripts/lint-agents.sh"
TEST_DIR="temp_test_agents"

errors=0

setup() {
  mkdir -p "$TEST_DIR"
}

cleanup() {
  rm -rf "$TEST_DIR"
}

# Helper to run lint and check results
# Usage: assert_lint "filename" "expected_status" "expected_error_count" "expected_warning_count" "expected_output_pattern"
assert_lint() {
  local file="$1"
  local expected_status="$2"
  local expected_errors="$3"
  local expected_warnings="$4"
  local expected_pattern="$5"

  echo "Testing $file..."

  output=$(bash "$LINT_SCRIPT" "$file" 2>&1)
  status=$?

  if [[ $status -ne $expected_status ]]; then
    echo "  FAIL: Expected exit status $expected_status, got $status"
    errors=$((errors + 1))
  fi

  # Extract error and warning counts from output
  # Example output: "Results: 1 error(s), 0 warning(s) in 1 files."
  actual_errors=$(echo "$output" | grep -oE "[0-9]+ error\(s\)" | tail -1 | cut -d' ' -f1)
  actual_warnings=$(echo "$output" | grep -oE "[0-9]+ warning\(s\)" | tail -1 | cut -d' ' -f1)

  if [[ "$actual_errors" != "$expected_errors" ]]; then
    echo "  FAIL: Expected $expected_errors errors, got $actual_errors"
    errors=$((errors + 1))
  fi

  if [[ "$actual_warnings" != "$expected_warnings" ]]; then
    echo "  FAIL: Expected $expected_warnings warnings, got $actual_warnings"
    errors=$((errors + 1))
  fi

  if [[ -n "$expected_pattern" ]]; then
    if ! echo "$output" | grep -q "$expected_pattern"; then
      echo "  FAIL: Output did not match pattern: $expected_pattern"
      echo "  Actual output: $output"
      errors=$((errors + 1))
    fi
  fi
}

setup

# 1. Valid agent file
cat > "$TEST_DIR/valid.md" <<EOF
---
name: Valid Agent
description: A perfectly valid agent for testing.
color: blue
---

## Identity
I am a valid agent.

## Core Mission
My mission is to pass tests.

## Critical Rules
1. Always pass.
2. Never fail.

This is a long enough body to avoid the short body warning. We need at least fifty words in this body section to make sure the linter is happy with the content length. Word one, word two, word three, word four, word five, word six, word seven, word eight, word nine, word ten. Almost there. Just a few more words to reach the fifty word limit imposed by the linting script. And here we are.
EOF
assert_lint "$TEST_DIR/valid.md" 0 0 0 "PASSED"

# 2. Missing frontmatter opening
cat > "$TEST_DIR/no-opening.md" <<EOF
name: No Opening
description: Missing the opening delimiters.
color: red
---
EOF
assert_lint "$TEST_DIR/no-opening.md" 1 1 0 "missing frontmatter opening"

# 3. Empty frontmatter
cat > "$TEST_DIR/empty-fm.md" <<EOF
---
---
Body content here.
EOF
assert_lint "$TEST_DIR/empty-fm.md" 1 1 0 "empty or malformed frontmatter"

# 4. Missing name
cat > "$TEST_DIR/missing-name.md" <<EOF
---
description: Missing name field.
color: green
---
## Identity
Some content.
EOF
assert_lint "$TEST_DIR/missing-name.md" 1 1 3 "missing frontmatter field 'name'"

# 5. Missing description
cat > "$TEST_DIR/missing-desc.md" <<EOF
---
name: Missing Description
color: yellow
---
## Identity
Some content.
EOF
assert_lint "$TEST_DIR/missing-desc.md" 1 1 3 "missing frontmatter field 'description'"

# 6. Missing color
cat > "$TEST_DIR/missing-color.md" <<EOF
---
name: Missing Color
description: Missing color field.
---
## Identity
Some content.
EOF
assert_lint "$TEST_DIR/missing-color.md" 1 1 3 "missing frontmatter field 'color'"

# 7. Missing recommended sections
cat > "$TEST_DIR/missing-sections.md" <<EOF
---
name: Missing Sections
description: Testing warnings for missing sections.
color: purple
---
This is a plain body with enough words but none of the recommended strings.
Word one, word two, word three, word four, word five, word six, word seven, word eight, word nine, word ten.
Word eleven, word twelve, word thirteen, word fourteen, word fifteen, word sixteen, word seventeen, word eighteen, word nineteen, word twenty.
Word twenty-one, word twenty-two, word twenty-three, word twenty-four, word twenty-five, word twenty-six, word twenty-seven, word twenty-eight, word twenty-nine, word thirty.
Word thirty-one, word thirty-two, word thirty-three, word thirty-four, word thirty-five, word thirty-six, word thirty-seven, word thirty-eight, word thirty-nine, word forty.
Word forty-one, word forty-two, word forty-three, word forty-four, word forty-five, word forty-six, word forty-seven, word forty-eight, word forty-nine, word fifty.
EOF
assert_lint "$TEST_DIR/missing-sections.md" 0 0 3 "missing recommended section"

# 8. Body too short
cat > "$TEST_DIR/short-body.md" <<EOF
---
name: Short Body
description: Testing warning for short body.
color: orange
---
## Identity
Short.
## Core Mission
Short.
## Critical Rules
Short.
EOF
assert_lint "$TEST_DIR/short-body.md" 0 0 1 "body seems very short"

cleanup

if [[ $errors -eq 0 ]]; then
  echo "ALL TESTS PASSED"
  exit 0
else
  echo "$errors tests failed"
  exit 1
fi
