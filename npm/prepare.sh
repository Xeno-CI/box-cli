#!/bin/sh
# Fills npm/vendor/ with the box binaries and SHA256SUMS of one release and sets npm/package.json's version to it, so
# the package version is always the CLI version. The source is a release folder or URL holding the six box binaries
# (linux and darwin x86_64/arm64, box-windows-x86_64.exe, box-windows-arm64.exe) and SHA256SUMS (default https://xenobox.dev/download/<version>). Every file is
# checked against SHA256SUMS and the binary for this machine must print `box <version>`, or nothing is changed.
# Usage: npm/prepare.sh <version> [<folder or URL>]
set -eu
ver="$1"
src="${2:-https://xenobox.dev/download/$ver}"
case "$ver" in *[!0-9A-Za-z.+-]*|"") echo "bad version: $ver" >&2; exit 2 ;; esac
here="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
names="box-linux-x86_64 box-linux-arm64 box-darwin-arm64 box-darwin-x86_64 box-windows-x86_64.exe box-windows-arm64.exe"
for n in SHA256SUMS $names; do
  case "$src" in
    http://*|https://*) curl -fsSL -o "$tmp/$n" "$src/$n" ;;
    *) cp "$src/$n" "$tmp/$n" ;;
  esac
done
for n in $names; do grep -q " \*\{0,1\}$n\$" "$tmp/SHA256SUMS" || { echo "SHA256SUMS has no $n" >&2; exit 1; }; done
(cd "$tmp" && for n in $names; do grep " \*\{0,1\}$n\$" SHA256SUMS; done | sha256sum -c -)
chmod 755 "$tmp"/box-*
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) self=box-linux-x86_64 ;; Linux-aarch64) self=box-linux-arm64 ;; Darwin-arm64) self=box-darwin-arm64 ;; Darwin-x86_64) self=box-darwin-x86_64 ;; *) self= ;;
esac
if [ -n "$self" ]; then
  got="$("$tmp/$self" --version)"
  [ "$got" = "box $ver" ] || { echo "$self prints '$got', not 'box $ver'" >&2; exit 1; }
fi
rm -rf "$here/vendor"; mkdir -p "$here/vendor"
mv "$tmp"/SHA256SUMS "$tmp"/box-* "$here/vendor/"
node -e 'const f=process.argv[1],j=JSON.parse(require("fs").readFileSync(f));j.version=process.argv[2];require("fs").writeFileSync(f,JSON.stringify(j,null,2)+"\n")' "$here/package.json" "$ver"
echo "PREPARED=$ver $(du -sk "$here/vendor" | cut -f1) KB"
