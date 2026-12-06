#!/bin/bash
# usage: linux-suites.sh <locale> [suite-glob]   — runs from the repo root on the working tree
# Runs as the image's non-root `ubuntu` user with USER unset: root in a
# container can signal pid 1 and write read-only dirs, which breaks tests
# that rely on those failing (registry T20g, inbox I3r/I3s) — s19 verdict.
loc=$1; glob=${2:-'scripts/tests/test-*.sh'}
git ls-files -z | COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs --null -T - -cf - | docker run --rm -i -e LOC="$loc" -e GLOB="$glob" ubuntu:24.04 bash -c '
export DEBIAN_FRONTEND=noninteractive; apt-get update -qq >/dev/null && apt-get install -y -qq git jq procps python3 rsync >/dev/null 2>&1
mkdir /w && cd /w && tar xf - 2>/dev/null && chown -R ubuntu /w
su ubuntu -s /bin/bash -c "export LANG=\$LOC LC_ALL=\$LOC; unset USER; cd /w && git init -q -b main && git -c user.email=t@t -c user.name=t add -A >/dev/null && git -c user.email=t@t -c user.name=t commit -qm x
for t in \$GLOB; do r=\$(timeout 300 bash \$t 2>&1); rc=\$?; s=\$(printf \"%s\n\" \"\$r\" | grep -E \"passed=|PASS|FAIL|passed,\" | tail -1); printf \"%-55s rc=%s %s\n\" \"\$t\" \"\$rc\" \"\$s\"; done"'
