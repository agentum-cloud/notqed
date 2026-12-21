#!/bin/sh
# Renders every *.dot here into <name>-light.svg and <name>-dark.svg. Needs Graphviz (dot) only.
set -eu
cd "$(dirname "$0")"
for src in *.dot; do
  for theme in light dark; do
    sed -f "$theme.sed" "$src" | dot -Tsvg -o "${src%.dot}-$theme.svg"
  done
done
