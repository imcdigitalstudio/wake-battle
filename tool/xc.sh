#!/bin/bash
# Runs a command, keeps its output in a file, and on failure prints the
# error lines as GitHub annotations so they can be read without the log.
log="$RUNNER_TEMP/xc-$(date +%s).log"
if "$@" > "$log" 2>&1; then
  tail -20 "$log"
else
  code=$?
  grep -E "error:|Error Domain|failed|No profiles|requires a provisioning|not found" "$log" | grep -v "^\s*$" | sort -u | head -15 | cut -c1-900 | sed 's/^/::error::/'
  tail -12 "$log" | grep -v "^\s*$" | cut -c1-500 | sed 's/^/::warning::/'
  tail -80 "$log"
  exit $code
fi
