#!/usr/bin/env bash

failures=0

check_structure() {
  for dir in "batches" "scripts" "tests/sample_batches"; do
    if [ ! -d "$dir" ]; then
      echo "[FAIL] Missing directory: $dir" >&2
      failures=$((failures + 1))
    fi
  done

  if [ ! -f "tests/expected_output.txt" ]; then
    echo "[FAIL] Missing file: tests/expected_output.txt" >&2
    failures=$((failures + 1))
  fi
}

check_scripts() {
  for script in scripts/*.sh; do
    [ -f "$script" ] || continue

    first_line=$(head -n 1 "$script")
    if [ "$first_line" != "#!/usr/bin/env bash" ] && [ "$first_line" != "#!/bin/bash" ]; then
      echo "[FAIL] Bad shebang in $script" >&2
      failures=$((failures + 1))
    fi

    if [ ! -x "$script" ]; then
      echo "[FAIL] Not executable: $script" >&2
      failures=$((failures + 1))
    fi

    if ! bash -n "$script"; then
      echo "[FAIL] Syntax error in $script" >&2
      failures=$((failures + 1))
    fi
  done
}

check_secrets() {
  if grep -rnE --exclude="check_ledger.sh" "(CARD_NUMBER|CVV|SECRET_KEY)=" batches/ scripts/ >/dev/null 2>&1; then
    echo "[FAIL] Secret pattern found in batches/ or scripts/" >&2
    failures=$((failures + 1))
  fi
}

check_batches() {
  for file in batches/*.csv; do
    [ -f "$file" ] || continue

    if [ ! -s "$file" ]; then
      echo "[FAIL] Empty CSV file: $file" >&2
      failures=$((failures + 1))
      continue
    fi

    while IFS=, read -r tx_id category status amount extra; do
      if [ -z "$tx_id" ] || [ -z "$category" ] || [ -n "$extra" ]; then
        echo "[FAIL] Invalid columns in $file" >&2
        failures=$((failures + 1))
        continue
      fi

      if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
        echo "[FAIL] Invalid status '$status' in $file" >&2
        failures=$((failures + 1))
      fi

      if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
        echo "[FAIL] Invalid amount '$amount' in $file" >&2
        failures=$((failures + 1))
      fi
    done < "$file"
  done
}

check_functional_test() {
  if ! diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    echo "[FAIL] Functional test failed" >&2
    failures=$((failures + 1))
  fi
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if [ "$failures" -eq 0 ]; then
  echo "RESULT: ALL CHECKS PASSED!"
  exit 0
else
  echo "RESULT: $failures CHECK(S) FAILED!" >&2
  exit 1
fi
