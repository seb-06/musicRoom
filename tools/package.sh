#!/bin/sh
# Packs the committed state into dist/music-room-VERSION.tar.gz
set -eu
cd -- "$(dirname -- "$0")/.."
version=$(sed -n 's/.*"version": "\(.*\)".*/\1/p' plugin.json)
name="music-room-$version"
mkdir -p dist
git archive --prefix="$name/" -o "dist/$name.tar.gz" HEAD -- . ':!tools' ':!tests' ':!.gitignore'
echo "dist/$name.tar.gz"
