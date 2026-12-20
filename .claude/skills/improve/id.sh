#!/usr/bin/env bash
# Print a random four-letter ID, such as KQZB.
base64 </dev/urandom | tr -dc '[:upper:]' | head -c 4
echo
