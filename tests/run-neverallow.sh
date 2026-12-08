#!/bin/sh
# run-neverallow.sh: show that every assertion in tactiq_fixes.te fails the
# link of the policy, on the rule that breaks it.
#
# Usage: tests/run-neverallow.sh WORKDIR
#
# Builds the policy once (scripts/build-policy.sh build), which must link.
# Then links it again once per module in tests/neverallow/, each holding one
# grant that breaks one assertion. A module whose name ends in _pass is a
# control and must link. Every other module must fail the link, and the
# failure must name that module's own rule: a link that fails for another
# reason does not count as the assertion holding.
#
# Exit status: 0 all as expected, 1 at least one not.
#
# SPDX-License-Identifier: MIT
set -u

W=${1:?work directory}
HERE=$(cd "$(dirname "$0")" && pwd)
BUILD=$HERE/../scripts/build-policy.sh

if ! sh "$BUILD" build "$W"; then
    echo "FAIL: the policy does not link without any test module"
    exit 1
fi

bad=0
for t in "$HERE"/neverallow/*.cil; do
    name=$(basename "$t" .cil)
    out=$(sh "$BUILD" link "$W" "$t" 2>&1)
    rc=$?
    case $name in
    *_pass)
        if [ $rc -eq 0 ]; then
            echo "ok    $name: linked"
        else
            echo "FAIL  $name: control did not link"
            echo "$out" | tail -n 8
            bad=1
        fi
        ;;
    *)
        if [ $rc -eq 0 ]; then
            echo "FAIL  $name: linked, the assertion did not hold"
            bad=1
        elif echo "$out" | grep -q "modules/400/$name/cil"; then
            echo "ok    $name: refused on its own rule"
        else
            echo "FAIL  $name: link failed, but not on this module's rule"
            echo "$out" | tail -n 8
            bad=1
        fi
        ;;
    esac
done
exit $bad
