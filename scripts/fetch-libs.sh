#!/bin/sh
# Fetches the .pkgmeta externals into Libs/ for local development (the packager does this for releases).
# WowAce SVN repos are read over plain HTTPS, so svn is not required. Run from the repo root.
set -eu

LIBS="Libs"
WOWACE="https://repos.wowace.com/wow"
rm -rf "$LIBS"
mkdir -p "$LIBS/LibStub" "$LIBS/CallbackHandler-1.0"

fetch() { curl -fsSL "$1" -o "$2"; }

fetch "$WOWACE/libstub/tags/1.0/LibStub.lua" "$LIBS/LibStub/LibStub.lua"
for f in CallbackHandler-1.0.lua CallbackHandler-1.0.xml; do
  fetch "$WOWACE/callbackhandler/trunk/CallbackHandler-1.0/$f" "$LIBS/CallbackHandler-1.0/$f"
done

git clone -q --depth 1 -b 2.18-release https://github.com/Nevcairiel/HereBeDragons.git "$LIBS/HereBeDragons"
rm -rf "$LIBS/HereBeDragons/.git"
echo "Libs fetched into $LIBS/"
