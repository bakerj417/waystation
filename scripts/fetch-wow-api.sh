#!/bin/sh
# Fetches Ketho's vscode-wow-api annotations (MIT) into .luals/ for lua-language-server --check.
set -eu

DEST=".luals/wow-api"
if [ ! -d "$DEST/Annotations" ]; then
  rm -rf "$DEST"
  git clone -q --depth 1 https://github.com/Ketho/vscode-wow-api.git "$DEST"
  rm -rf "$DEST/.git"
fi
echo "WoW API annotations in $DEST/Annotations"
