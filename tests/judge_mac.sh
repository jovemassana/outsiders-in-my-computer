#!/bin/bash
# Reads cases as tab-separated lines (id, name, command, exists, signature, maker, script signed) and prints: id, answer, reason.
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/../mac.sh"
while IFS=$'\037' read -r id name cmd exists sig maker script_signed; do
  judge "$name" "$cmd" "$exists" "$sig" "$maker" "$script_signed"
  printf '%s\t%s\t%s\n' "$id" "$MARK" "$WHY"
done
