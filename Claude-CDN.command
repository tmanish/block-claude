#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu
cd "$(dirname "$0")"
echo "Manage the s-cdn.anthropic.com override for all users on this Mac."
printf 'Choose [B]lock, [U]ndo, [C]heck, or press Return to quit > '
read -r choice
case "$choice" in
    [Bb]) exec ./block-claude block ;;
    [Uu]) exec ./block-claude undo ;;
    [Cc]) exec ./block-claude check ;;
    *) echo "No changes made." ;;
esac
