#!/usr/bin/env bash
#
# test-install-utils.sh -- Tests for utility functions in scripts/install.sh

# Source the script. Since we wrapped main, it won't execute.
export NO_COLOR=1
source "$(dirname "$0")/install.sh"

errors=0

assert_eq() {
  local expected="$1"
  local actual="$2"
  local msg="$3"
  if [[ "$actual" == "$expected" ]]; then
    echo "PASS: $msg"
  else
    echo "FAIL: $msg"
    echo "  Expected: '$expected'"
    echo "  Actual:   '$actual'"
    errors=$((errors + 1))
  fi
}

test_strip_ansi() {
  echo "Testing strip_ansi..."
  assert_eq "hello" "$(strip_ansi "hello")" "Plain text"
  assert_eq "green" "$(strip_ansi $'\033[32mgreen\033[0m')" "Green text"
  assert_eq "blue" "$(strip_ansi $'\033[1;34mblue\033[0m')" "Bold blue text"
  assert_eq "" "$(strip_ansi "")" "Empty string"
}

test_box_row() {
  echo "Testing box_row..."

  # BOX_INNER is 48.
  # pad = 48 - 2 - length(visible)

  # Test "hello" (length 5)
  # pad = 48 - 2 - 5 = 41
  local expected="  | hello                                          |"
  local actual; actual=$(box_row "hello")
  assert_eq "$expected" "$actual" "Short string padding"

  # Test with ANSI
  # visible "OK" (length 2)
  # pad = 48 - 2 - 2 = 44
  local green_ok=$'\033[32mOK\033[0m'
  expected="  | $green_ok                                             |"
  actual=$(box_row "$green_ok")
  assert_eq "$expected" "$actual" "String with ANSI padding"

  # Test exactly 46 chars (visible)
  # pad = 48 - 2 - 46 = 0
  local forty_six="1234567890123456789012345678901234567890123456"
  expected="  | $forty_six |"
  actual=$(box_row "$forty_six")
  assert_eq "$expected" "$actual" "Max length string"

  # Test exceeding length (50 chars)
  # pad = 48 - 2 - 50 = -4 -> pad=0
  local fifty="12345678901234567890123456789012345678901234567890"
  expected="  | $fifty |"
  actual=$(box_row "$fifty")
  assert_eq "$expected" "$actual" "Over max length string"
}

test_strip_ansi
test_box_row

if [[ $errors -gt 0 ]]; then
  echo "FAILED: $errors test(s) failed."
  exit 1
else
  echo "ALL TESTS PASSED"
  exit 0
fi
