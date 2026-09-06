#!/usr/bin/env bash
# Rebuild cliamp from the AUR with the local tracks-first search patch.
#
# Upstream's SearchTracks lists album placeholders before tracks, on the
# grounds that a query is usually an artist or record name. There is no config
# key for it, so changing the order means rebuilding. Run this after every
# cliamp update, or the AUR package silently restores upstream ordering.
#
#   ./rebuild.sh          build only; prints the package to install
#   ./rebuild.sh --install  build and pacman -U it (asks for sudo)
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
patch_file="$here/tracks-first.patch"
[[ -f $patch_file ]] || { echo "missing $patch_file" >&2; exit 1; }

command -v go >/dev/null || {
    echo "go is not installed (cliamp's makedepends). Install it first:" >&2
    echo "    sudo pacman -S --needed go" >&2
    exit 1
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "==> fetching AUR PKGBUILD"
git clone -q https://aur.archlinux.org/cliamp.git "$work/cliamp"
cd "$work/cliamp"
cp "$patch_file" .

echo "==> injecting patch into PKGBUILD"
python3 - "$PWD" <<'PY'
import hashlib, pathlib, re, sys

d = pathlib.Path(sys.argv[1])
pb = d / "PKGBUILD"
s = pb.read_text()

digest = hashlib.sha256((d / "tracks-first.patch").read_bytes()).hexdigest()

# Append the patch to source=() and sha256sums=().
s = re.sub(r"(source=\([^)]*)\)", r"\1\n        'tracks-first.patch')", s, count=1)
s = re.sub(r"(sha256sums=\([^)]*)\)", rf"\1\n             '{digest}')", s, count=1)

# prepare() runs before build(); add one if the PKGBUILD has none.
if "prepare()" not in s:
    s = s.replace("build() {", '''prepare() {
    cd "${pkgname}-${pkgver}"
    patch -Np1 -i "${srcdir}/tracks-first.patch"
}

build() {''', 1)
else:
    raise SystemExit("PKGBUILD already defines prepare(); merge the patch by hand")

# Mark the build so `pacman -Qi cliamp` shows it is not the stock package.
s = re.sub(r"^pkgrel=(\d+)", r"pkgrel=\1.tracksfirst", s, count=1, flags=re.M)

pb.write_text(s)
print("    patch sha256", digest[:16])
PY

echo "==> building (this compiles Go; takes a minute)"
makepkg -sf --noconfirm

pkg=$(ls -t ./*.pkg.tar.* | head -1)
out="$here/$(basename "$pkg")"
cp "$pkg" "$out"
echo "==> built: $out"

if [[ ${1:-} == --install ]]; then
    sudo pacman -U --noconfirm "$out"
    echo "==> installed: $(cliamp --version)"
else
    echo "install it with:"
    echo "    sudo pacman -U '$out'"
fi
