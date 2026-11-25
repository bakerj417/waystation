#!/bin/sh
# Builds a user-local Lua 5.1 toolchain (lua, luarocks, busted, luacheck, luacov, lua-language-server)
# under $HOME/.waystation-tools without sudo. Run inside WSL: sh scripts/setup-wsl-tools.sh
set -eu

PREFIX="$HOME/.waystation-tools"
LUA_VERSION=5.1.5
LUAROCKS_VERSION=3.11.1
LUALS_VERSION=3.13.9
WORK="$(mktemp -d)"
mkdir -p "$PREFIX/bin"
cd "$WORK"

if [ ! -x "$PREFIX/bin/lua" ]; then
  curl -fsSL "https://www.lua.org/ftp/lua-$LUA_VERSION.tar.gz" | tar xz
  make -C "lua-$LUA_VERSION/src" all CFLAGS="-O2 -Wall -fPIC -DLUA_USE_POSIX -DLUA_USE_DLOPEN" MYLIBS="-Wl,-E -ldl"
  make -C "lua-$LUA_VERSION" install INSTALL_TOP="$PREFIX"
fi

if [ ! -x "$PREFIX/bin/luarocks" ]; then
  curl -fsSL "https://luarocks.org/releases/luarocks-$LUAROCKS_VERSION.tar.gz" | tar xz
  cd "luarocks-$LUAROCKS_VERSION"
  ./configure --prefix="$PREFIX" --with-lua="$PREFIX" --lua-version=5.1
  make && make install
  cd "$WORK"
fi

for rock in busted luacheck luacov; do
  "$PREFIX/bin/luarocks" --tree "$PREFIX" install "$rock"
done

if [ ! -x "$PREFIX/luals/bin/lua-language-server" ]; then
  mkdir -p "$PREFIX/luals"
  curl -fsSL "https://github.com/LuaLS/lua-language-server/releases/download/$LUALS_VERSION/lua-language-server-$LUALS_VERSION-linux-x64.tar.gz" | tar xz -C "$PREFIX/luals"
  ln -sf "$PREFIX/luals/bin/lua-language-server" "$PREFIX/bin/lua-language-server"
fi

rm -rf "$WORK"
echo "Tools installed in $PREFIX/bin. Use: export PATH=\"$PREFIX/bin:\$PATH\""
