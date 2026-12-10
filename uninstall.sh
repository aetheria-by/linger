#!/system/bin/sh
MODDIR=${0%/*}
[ -f "$MODDIR/orig.conf" ] && . "$MODDIR/orig.conf"

restore_dc() {
    if [ -z "$2" ] || [ "$2" = null ]; then
        device_config delete activity_manager "$1" >/dev/null 2>&1
    else
        device_config put activity_manager "$1" "$2" >/dev/null 2>&1
    fi
}

restore_dc max_cached_processes "$ORIG_MAXC"
restore_dc max_phantom_processes "$ORIG_PHANTOM"
restore_dc use_compaction "$ORIG_COMPACT"

if [ -z "$ORIG_MONITOR" ] || [ "$ORIG_MONITOR" = null ]; then
    settings delete global settings_enable_monitor_phantom_procs >/dev/null 2>&1
else
    settings put global settings_enable_monitor_phantom_procs "$ORIG_MONITOR" >/dev/null 2>&1
fi

# --- Frentes A + D: repor constantes de Doze (delete = volta ao padrao da ROM) ---
# Sem valor no backup, nao faz nada (nunca apaga as cegas).
restore_idle() {
    [ -n "$2" ] || return 0
    if [ "$2" = null ]; then
        device_config delete device_idle "$1" >/dev/null 2>&1
    else
        device_config put device_idle "$1" "$2" >/dev/null 2>&1
    fi
}

restore_idle light_idle_maintenance_min_budget "$ORIG_IDLE_light_idle_maintenance_min_budget"
restore_idle light_idle_maintenance_max_budget "$ORIG_IDLE_light_idle_maintenance_max_budget"
restore_idle idle_pending_to "$ORIG_IDLE_idle_pending_to"
restore_idle min_deep_maintenance_time "$ORIG_IDLE_min_deep_maintenance_time"
restore_idle idle_to "$ORIG_IDLE_idle_to"
restore_idle max_idle_to "$ORIG_IDLE_max_idle_to"
restore_idle light_after_inactive_to "$ORIG_IDLE_light_after_inactive_to"
restore_idle inactive_to "$ORIG_IDLE_inactive_to"
restore_idle idle_after_inactive_to "$ORIG_IDLE_idle_after_inactive_to"

# A string completa de device_idle_constants repoe-se por inteiro a partir do
# snapshot do install; so se a string nao existir no backup e que se apaga a chave.
if [ -n "$ORIG_IDLE_CONSTANTS" ]; then
    if [ "$ORIG_IDLE_CONSTANTS" = null ]; then
        settings delete global device_idle_constants >/dev/null 2>&1
    else
        settings put global device_idle_constants "$ORIG_IDLE_CONSTANTS" >/dev/null 2>&1
    fi
fi
if [ -n "$ORIG_IDLE_CONSTS_USER" ]; then
    if [ "$ORIG_IDLE_CONSTS_USER" = null ]; then
        settings delete global device_idle_constants_user >/dev/null 2>&1
    else
        settings put global device_idle_constants_user "$ORIG_IDLE_CONSTS_USER" >/dev/null 2>&1
    fi
fi

# --- Frente A: repor estado por pacote (whitelist, bucket, appops) ---
if [ -f "$MODDIR/orig_retain.conf" ]; then
    while IFS='|' read -r pkg w b r k; do
        [ -z "$pkg" ] && continue
        # whitelist: so remover se fomos nos a adicionar (wl=0)
        case "$w" in wl=0) cmd deviceidle whitelist "-$pkg" >/dev/null 2>&1 \
            || dumpsys deviceidle whitelist "-$pkg" >/dev/null 2>&1 ;; esac
        # bucket: 5 (exempted) e unknown nao sao reponiveis por am
        bn=$(echo "$b" | sed 's/^bucket=//')
        case "$bn" in
            10) cmd_b=active ;; 20) cmd_b=working_set ;; 30) cmd_b=frequent ;;
            40) cmd_b=rare ;; 45) cmd_b=restricted ;; 50) cmd_b=never ;;
            *) cmd_b="" ;;
        esac
        [ -n "$cmd_b" ] && am set-standby-bucket "$pkg" "$cmd_b" >/dev/null 2>&1
        # appops: unset -> default (volta ao padrao do sistema)
        rv=$(echo "$r" | sed 's/^runany=//'); [ "$rv" = unset ] && rv=default
        kv=$(echo "$k" | sed 's/^wakelock=//'); [ "$kv" = unset ] && kv=default
        cmd appops set "$pkg" RUN_ANY_IN_BACKGROUND "$rv" >/dev/null 2>&1
        cmd appops set "$pkg" WAKE_LOCK "$kv" >/dev/null 2>&1
    done < "$MODDIR/orig_retain.conf"
fi

# --- Frente A: memory limiter (Android 17+, estado de fabrica = ignore none) ---
sdk=$(getprop ro.build.version.sdk)
[ "$sdk" -ge 37 ] 2>/dev/null && am memory-limiter ignore none >/dev/null 2>&1

# --- Frente B: restauro do arranque rapido ---
restore_dc_nb() {
    if [ -z "$2" ] || [ "$2" = null ]; then
        device_config delete activity_manager_native_boot "$1" >/dev/null 2>&1
    else
        device_config put activity_manager_native_boot "$1" "$2" >/dev/null 2>&1
    fi
}

restore_node() {
    # $1=grupo $2=ficheiro $3=valor original (null/ausente = sem restauro)
    [ -z "$3" ] || [ "$3" = null ] && return
    for base in /dev/cpuctl /dev/cpuset; do
        [ -f "$base/$1/$2" ] && echo "$3" > "$base/$1/$2" 2>/dev/null && return
    done
}

restore_stune() {
    # $1=grupo $2=ficheiro $3=valor original (null/ausente = sem restauro)
    [ -z "$3" ] || [ "$3" = null ] && return
    [ -f "/dev/stune/$1/$2" ] && echo "$3" > "/dev/stune/$1/$2" 2>/dev/null
}

restore_dc use_freezer "$ORIG_FREEZER_DC"
restore_dc_nb use_freezer "$ORIG_FREEZER_NB"
restore_dc process_start_async "$ORIG_PROC_ASYNC"
restore_dc content_provider_retain_time "$ORIG_CP_RETAIN"

if [ -z "$ORIG_FREEZER_SET" ] || [ "$ORIG_FREEZER_SET" = null ]; then
    settings delete global cached_apps_freezer >/dev/null 2>&1
else
    settings put global cached_apps_freezer "$ORIG_FREEZER_SET" >/dev/null 2>&1
fi

restore_node top-app cpu.uclamp.min "$ORIG_UCLAMP_TOP_MIN"
restore_node top-app cpu.uclamp.latency_sensitive "$ORIG_UCLAMP_TOP_LAT"
restore_node foreground cpu.uclamp.min "$ORIG_UCLAMP_FG_MIN"
restore_node foreground cpu.uclamp.latency_sensitive "$ORIG_UCLAMP_FG_LAT"
restore_stune top-app schedtune.boost "$ORIG_STUNE_TOP_BOOST"
restore_stune top-app schedtune.prefer_idle "$ORIG_STUNE_TOP_IDLE"
restore_stune foreground schedtune.boost "$ORIG_STUNE_FG_BOOST"
restore_stune foreground schedtune.prefer_idle "$ORIG_STUNE_FG_IDLE"
rm -f "$MODDIR/.dexopt_boot"

# --- Frente C: restauro da fluidez ---
restore_prop() {
    # $1=chave $2=valor original (null = nao existia antes do modulo)
    if [ -z "$2" ] || [ "$2" = null ]; then
        resetprop -d "$1" >/dev/null 2>&1 || resetprop "$1" "" >/dev/null 2>&1
    else
        resetprop "$1" "$2" >/dev/null 2>&1
    fi
}

if command -v resetprop >/dev/null 2>&1; then
    restore_prop debug.sf.latch_unsignaled "$ORIG_FLUID_LATCH"
    restore_prop debug.sf.disable_backpressure "$ORIG_FLUID_BACKPRESSURE"
    restore_prop debug.hwui.render_dirty_regions "$ORIG_FLUID_DIRTY"
    restore_prop ro.surface_flinger.use_context_priority "$ORIG_FLUID_CTXPRIO"
    restore_prop ro.surface_flinger.max_frame_buffer_acquired_buffers "$ORIG_FLUID_MAXBUF"
    restore_prop ro.surface_flinger.set_idle_timer_ms "$ORIG_FLUID_IDLE"
fi

# sysfs: repor por policy a partir de orig-sugov.conf (se existir)
if [ -f "$MODDIR/orig-sugov.conf" ]; then
    while read -r pol up down; do
        [ -f "$pol/schedutil/up_rate_limit_us" ] && echo "$up" > "$pol/schedutil/up_rate_limit_us" 2>/dev/null
        [ -f "$pol/schedutil/down_rate_limit_us" ] && echo "$down" > "$pol/schedutil/down_rate_limit_us" 2>/dev/null
    done < "$MODDIR/orig-sugov.conf"
fi
if [ -n "$ORIG_CPU_BOOST_MS" ] && [ "$ORIG_CPU_BOOST_MS" != null ]; then
    [ -f /sys/module/cpu_boost/parameters/input_boost_ms ] && echo "$ORIG_CPU_BOOST_MS" > /sys/module/cpu_boost/parameters/input_boost_ms 2>/dev/null
fi

# --- Frente D: repor Bateria Adaptativa, App Standby e whitelist de push ---
restore_global() {
    # $1=chave $2=valor original (null = apagar)
    if [ -z "$2" ] || [ "$2" = null ]; then
        settings delete global "$1" >/dev/null 2>&1
    else
        settings put global "$1" "$2" >/dev/null 2>&1
    fi
}

restore_global adaptive_battery_management_enabled "$ORIG_ADAPTIVE_BATTERY"
restore_global app_standby_enabled "$ORIG_APP_STANDBY"

# So se remove da whitelist o que o modulo adicionou: se o pacote JA estava
# na whitelist antes do modulo (backup = 1), fica. A remocao so afeta a
# whitelist de utilizador; a whitelist de sistema (onde o GMS vive por defeito)
# nao e alterada por este comando.
[ "$ORIG_GMS_WHITELIST" = 0 ] && dumpsys deviceidle whitelist -com.google.android.gms >/dev/null 2>&1
[ "$ORIG_GSF_WHITELIST" = 0 ] && dumpsys deviceidle whitelist -com.google.android.gsf >/dev/null 2>&1
