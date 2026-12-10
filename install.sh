#!/bin/sh
# box installer: picks the binary for this OS and CPU, checks it against SHA256SUMS, and puts it at ~/.local/bin/box.
# Usage: curl -fsSL https://xenobox.dev/install.sh | sh
# From xenobox.dev the binary comes from the npm package @xenoci/box (the same files and SHA256SUMS; 현수 11-29: install
# from npm), read straight from the npm registry so no Node is needed: the tarball is checked against the registry's
# sha512 before the binary inside is checked against SHA256SUMS. From another server (dev, a self-hosted box) it comes
# from that server's /download, which carries that server's own builds.
# BOX_VERSION=<version> pins a version (default: latest). BOX_INSTALL_DIR changes the target folder.
# Installed from another server (dev, a self-hosted box), its API address goes to ~/.config/box/api, so the installed box
# talks to the server it came from. From xenobox.dev no address is written and an earlier one is removed: box's own
# default (api.xenobox.dev, where machine calls go; sign-in pages stay on xenobox.dev) is used, and follows later releases.
set -eu

origin="${BOX_ORIGIN:-https://xenobox.dev}"
version="${BOX_VERSION:-latest}"
dir="${BOX_INSTALL_DIR:-$HOME/.local/bin}"

case "$(uname -s)" in
  Linux) os=linux ;;
  Darwin) os=darwin ;;
  MINGW*|MSYS*|CYGWIN*) echo "box: on Windows install with PowerShell: irm ${origin%/}/install.ps1 | iex" >&2; exit 2 ;;
  *) echo "box: this OS is not supported ($(uname -s)); use Linux, macOS or Windows" >&2; exit 2 ;;
esac
case "$(uname -m)" in
  x86_64|amd64) arch=x86_64 ;;
  aarch64|arm64) arch=arm64 ;;
  *) echo "box: this CPU is not supported ($(uname -m))" >&2; exit 2 ;;
esac

name="box-$os-$arch"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sha256() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1" | awk '{print $1}'; else shasum -a 256 "$1" | awk '{print $1}'; fi; }

if [ "${origin%/}" = https://xenobox.dev ] || [ "${origin%/}" = https://xenoci.com ]; then
  registry="${BOX_NPM_REGISTRY:-https://registry.npmjs.org}"
  meta=$(curl -fsSL "$registry/@xenoci/box/$version") || { echo "box: could not reach $registry (@xenoci/box@$version)" >&2; exit 3; }
  field() { printf '%s' "$meta" | tr ',{}' '\n\n\n' | sed -n "s/^ *\"$1\": *\"\([^\"]*\)\".*/\1/p" | head -1; }
  version=$(field version); tarball=$(field tarball); integrity=$(field integrity)
  [ -n "$version" ] && [ -n "$tarball" ] && [ "${integrity%%-*}" = sha512 ] || { echo "box: unexpected answer from $registry for @xenoci/box" >&2; exit 3; }
  curl -fsSL "$tarball" -o "$tmp/box.tgz" || { echo "box: download failed ($tarball)" >&2; exit 3; }
  if command -v sha512sum >/dev/null 2>&1; then got=$(sha512sum "$tmp/box.tgz" | awk '{print $1}'); else got=$(shasum -a 512 "$tmp/box.tgz" | awk '{print $1}'); fi
  [ "$(printf '%s' "${integrity#sha512-}" | base64 -d 2>/dev/null | od -An -v -tx1 | tr -d ' \n')" = "$got" ] || { echo "box: checksum mismatch for $tarball, not installed" >&2; exit 3; }
  tar -xzf "$tmp/box.tgz" -C "$tmp" "package/vendor/$name" package/vendor/SHA256SUMS || { echo "box: $name is not in @xenoci/box@$version" >&2; exit 3; }
  mv "$tmp/package/vendor/$name" "$tmp/package/vendor/SHA256SUMS" "$tmp/"
else
  if [ "$version" = latest ]; then
    version=$(curl -fsSL "$origin/download/latest") || { echo "box: could not reach $origin" >&2; exit 3; }
  fi
  curl -fsSL "$origin/download/$version/$name" -o "$tmp/$name" || { echo "box: download failed ($origin/download/$version/$name)" >&2; exit 3; }
  curl -fsSL "$origin/download/$version/SHA256SUMS" -o "$tmp/SHA256SUMS" || { echo "box: could not fetch SHA256SUMS" >&2; exit 3; }
fi

want=$(awk -v n="$name" '$2 == n || $2 == "*"n { print $1 }' "$tmp/SHA256SUMS")
got=$(sha256 "$tmp/$name")
if [ -z "$want" ] || [ "$want" != "$got" ]; then echo "box: checksum mismatch for $name, not installed" >&2; exit 3; fi

mkdir -p "$dir"
chmod +x "$tmp/$name"
mv "$tmp/$name" "$dir/box"
conf="${BOX_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/box}"
mkdir -p "$conf"
if [ "${origin%/}" = https://xenobox.dev ] || [ "${origin%/}" = https://xenoci.com ]; then
  rm -f "$conf/api"; api=https://api.xenobox.dev/api
else
  api="${origin%/}/api"; printf '%s\n' "$api" > "$conf/api"
fi
echo "box $version installed at $dir/box (API $api)"
case ":$PATH:" in *":$dir:"*) ;; *) echo "add it to PATH: export PATH=\"$dir:\$PATH\"" ;; esac
