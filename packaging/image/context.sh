#!/bin/sh
# context.sh builds the linux client binaries the way goreleaser does and assembles the
# build context for client/Dockerfile and client/Dockerfile-rootless in OUTDIR.
#
# Run it from the root of a git checkout with Go installed:
#   sh packaging/image/context.sh ctx
# It prints version, tag and commit as key=value lines, for $GITHUB_OUTPUT.
# The context holds only the entrypoint and $TARGETPLATFORM/netbird, like goreleaser's,
# so it needs no ignore file.
set -eu

out=$1

# pkgver X.Y.Z_pN gives the image tag X.Y.Z-hevi.N; netbird reports X.Y.Z.
pkgver=$(sed -n 's/^pkgver=//p' packaging/alpine/APKBUILD)
if ! printf '%s\n' "$pkgver" | grep -Eqx '[0-9]+\.[0-9]+\.[0-9]+_p[0-9]+'; then
	echo "pkgver $pkgver in packaging/alpine/APKBUILD is not X.Y.Z_pN" >&2
	exit 1
fi
version=${pkgver%_p*}
tag=$version-hevi.${pkgver##*_p}
commit=$(git rev-parse HEAD)
date=$(TZ=UTC git log -1 --date=format-local:%Y-%m-%dT%H:%M:%SZ --format=%cd HEAD)

# Flags and tags of goreleaser's netbird build.
ldflags="-s -w -X github.com/netbirdio/netbird/version.version=$version -X main.commit=$commit -X main.date=$date -X main.builtBy=hevi-ci"
for arch in amd64 arm64; do
	CGO_ENABLED=0 GOOS=linux GOARCH=$arch go build -tags load_wgnt_from_rsrc \
		-ldflags "$ldflags" -o "$out/linux/$arch/netbird" ./client
done
mkdir -p "$out/client"
cp -p client/netbird-entrypoint.sh "$out/client/"

echo "version=$version"
echo "tag=$tag"
echo "commit=$commit"
