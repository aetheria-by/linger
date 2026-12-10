#!/system/bin/sh
MODDIR=${0%/*}
. "$MODDIR/config.sh" || exit 0
apply_props
apply_fluid_props
