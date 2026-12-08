#!/bin/sh
# build-policy.sh: build the TactiQ OS SELinux policy as the Yocto recipe
# does (meta-selinux refpolicy-targeted plus this layer's bbappend), without
# Yocto, and link it. Linking is where every neverallow is checked.
#
# Usage: scripts/build-policy.sh build WORKDIR
#        scripts/build-policy.sh link WORKDIR [EXTRA_MODULE.cil ...]
#
# build fetches, patches and compiles the modules into WORKDIR, then links
# them; link links the modules built there again, with the extra modules.
# META_SELINUX_REV is the meta-selinux revision; its default must be the one
# tactiq-os pins in integration/LAYERS.lock. The rest follows from it:
# refpolicy's revision from meta-selinux's refpolicy_git.inc, the
# meta-selinux patches from refpolicy_common.inc and the targeted recipe, in
# their SRC_URI order, then this layer's patches and modules from
# refpolicy-targeted_%.bbappend, as the recipe applies them. The make
# variables are the recipe's for the targeted policy with systemd.
#
# The toolchain is the host's (checkpolicy, semodule, setfiles). Its output
# version may differ from the image's (35 there); the neverallow check at
# link does not depend on it.
#
# Each EXTRA_MODULE.cil is installed into the same store after the policy
# modules, so a module that breaks an assertion fails the link. The exit
# status is that of the link.
#
# SPDX-License-Identifier: MIT
set -eu

CMD=${1:?build or link}
W=${2:?work directory}
shift 2
LAYER=$(cd "$(dirname "$0")/.." && pwd)
BBAPPEND=$LAYER/recipes-security/refpolicy/refpolicy-targeted_%.bbappend
FILES=$LAYER/recipes-security/refpolicy/files
META_SELINUX_REV=${META_SELINUX_REV:-1c3a699f363167571ab39fecb0fe6f56691a4e20}

mkdir -p "$W"
W=$(cd "$W" && pwd)
MS=$W/meta-selinux
RP=$W/refpolicy

link() {
    ROOT=$W/root
    rm -rf "$ROOT"
    mkdir -p "$ROOT/etc/selinux" "$ROOT/var/lib/selinux/targeted"
    printf 'module-store = direct\nexpand-check = 1\n' > "$ROOT/etc/selinux/semanage.conf"
    echo "linking $(ls "$RP"/*.pp | wc -l) modules, $# extra"
    # shellcheck disable=SC2046
    semodule -p "$ROOT" -s targeted -n -X 100 $(for f in "$RP"/*.pp; do printf -- '-i %s ' "$f"; done) \
        -X 400 $(for f in "$@"; do printf -- '-i %s ' "$f"; done)
    test -f "$ROOT/var/lib/selinux/targeted/active/policy.kern"
    echo "linked: $ROOT/var/lib/selinux/targeted/active/policy.kern"
}

case $CMD in
link) link "$@"; exit ;;
build) ;;
*) echo "unknown command: $CMD" >&2; exit 2 ;;
esac

if [ ! -d "$MS" ]; then
    git clone -q https://git.yoctoproject.org/meta-selinux "$MS"
fi
git -C "$MS" checkout -q "$META_SELINUX_REV"
MSR=$MS/recipes-security/refpolicy

REFREV=$(sed -n 's/^SRCREV_refpolicy = "\(.*\)"/\1/p' "$MSR/refpolicy_git.inc")
rm -rf "$RP"
git init -q "$RP"
git -C "$RP" fetch -q --depth 1 https://github.com/SELinuxProject/refpolicy.git "$REFREV"
git -C "$RP" checkout -q FETCH_HEAD
echo "refpolicy $REFREV, meta-selinux $META_SELINUX_REV"

apply() {
    # $1 directory, then the SRC_URI text to read file://NNNN-*.patch from
    d=$1
    shift
    for p in $(printf '%s\n' "$@" | grep -o 'file://[^ ]*\.patch' | sed 's#file://##'); do
        patch -d "$RP" -p1 -s --no-backup-if-mismatch < "$d/$p"
    done
}
apply "$MSR/refpolicy" "$(cat "$MSR/refpolicy_common.inc")"
apply "$MSR/refpolicy" "$(cat "$MSR/refpolicy-targeted_git.bb")"
apply "$FILES" "$(cat "$BBAPPEND")"

V="NAME=targeted TYPE=mcs DISTRO=debian UBAC=n UNK_PERMS=allow DIRECT_INITRC=y SYSTEMD=y MONOLITHIC=n MLS_SENS=0 MLS_CATS=1024 MCS_CATS=1024 QUIET=y AWK=gawk"
# shellcheck disable=SC2086
make -C "$RP" $V conf >/dev/null

MODS=$(sed -n 's/^TACTIQ_MODULES = "\(.*\)"/\1/p' "$BBAPPEND")
for m in $MODS; do
    cp "$FILES/$m.te" "$FILES/$m.fc" "$FILES/$m.if" "$RP/policy/modules/services/"
    echo "$m = module" >> "$RP/policy/modules.conf"
done

# shellcheck disable=SC2086
make -C "$RP" $V -j"$(nproc)" policy >/dev/null

link
