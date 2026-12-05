#!/usr/bin/env bash
set -euo pipefail

project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/family-battle-store-policy.XXXXXX")"
trap 'rm -rf -- "$work"' EXIT
xcrun --sdk macosx swiftc -module-cache-path "$work/cache" \
    "$project/native/storekit/TransactionPolicy.swift" \
    "$project/tests/monetisation/transaction_policy_checks.swift" -o "$work/checks"
"$work/checks"
