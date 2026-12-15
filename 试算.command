#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
exec bash 道码/跑.sh --试算 "$@"
