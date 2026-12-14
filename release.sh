#!/bin/sh
# Prints the MySQL version of the Dockerfile's FROM line and the release tag of release.env:
#   version=<x.y.z>
#   tag=<x.y.z>-sec[-r<n>]
# Used by the workflows; fails on a FROM line or REVISION it does not understand.
set -eu
cd "$(dirname "$0")"

version=$(sed -n 's|^FROM docker\.io/library/mysql:\([0-9][0-9.]*\)@sha256:[0-9a-f]\{64\}$|\1|p' Dockerfile)
case "$version" in
  [0-9]*.[0-9]*.[0-9]*) ;;
  *) echo "Dockerfile: no 'FROM docker.io/library/mysql:<x.y.z>@sha256:<digest>' line" >&2; exit 1 ;;
esac

# shellcheck source=release.env
. ./release.env
case "${REVISION:-}" in
  '' | *[!0-9]* | 0*) echo "release.env: REVISION must be a number from 1" >&2; exit 1 ;;
esac

tag="$version-sec"
[ "$REVISION" = 1 ] || tag="$tag-r$REVISION"
echo "version=$version"
echo "tag=$tag"
