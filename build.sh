#!/bin/sh
set -eu
cd "$(dirname "$(readlink -f "$0")")"
mkdir -p build
blood build deskmate.main -o build/deskmate "$@"
