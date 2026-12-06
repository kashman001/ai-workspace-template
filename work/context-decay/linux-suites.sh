#!/bin/bash
# usage: linux-suites.sh <locale> [suite-glob]   — runs from the repo root on the working tree
loc=$1; glob=${2:-'scripts/tests/test-*.sh'}
git ls-files -z | COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs --null -T - -cf - | docker run --rm -i -e LOC="$loc" -e GLOB="$glob" ubuntu:24.04 bash -c '
export DEBIAN_FRONTEND=noninteractive; apt-get update -qq >/dev/null && apt-get install -y -qq git jq procps python3 >/dev/null 2>&1
export LANG=$LOC LC_ALL=$LOC
mkdir /w && cd /w && tar xf - 2>/dev/null && git init -q -b main && git -c user.email=t@t -c user.name=t add -A >/dev/null && git -c user.email=t@t -c user.name=t commit -qm x
for t in $GLOB; do r=$(timeout 300 bash "$t" 2>&1); rc=$?; s=$(printf "%s\n" "$r" | grep -E "passed=|PASS|FAIL" | tail -1); printf "%-55s rc=%s %s\n" "$t" "$rc" "$s"; done'
