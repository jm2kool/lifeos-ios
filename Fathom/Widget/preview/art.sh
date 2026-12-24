#!/bin/sh
# Redraws the pictures in ../art from the app's own art code. Needs Swift and Playwright; takes about half a minute.
set -e
cd "$(dirname "$0")/../.."; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
swiftc -Onone Core/*.swift Art/*.swift Preview/main.swift -o "$tmp/preview"
for n in sub-art sub-dim-art $(grep -o 'init(name: "[^"]*"' Core/Species.swift | cut -d'"' -f2 | tr -cs 'A-Za-z\n' - | tr A-Z a-z); do "$tmp/preview" "$n" > "$tmp/${n%-art}.json"; done
node Widget/preview/art.js "$tmp" Widget/art
