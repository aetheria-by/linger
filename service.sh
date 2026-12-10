#!/system/bin/sh
MODDIR=${0%/*}
. "$MODDIR/config.sh" || exit 0
LOG=$MODDIR/linger.log
ORIG=$MODDIR/orig.conf

[ -f "$LOG" ] && [ "$(wc -c < "$LOG")" -gt 65536 ] && mv -f "$LOG" "$LOG.old"

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') | $1" >> "$LOG"; }

run_t() {
    if command -v timeout >/dev/null 2>&1; then timeout "$@"; else shift; "$@"; fi
}

dc_get() { run_t 10 device_config get activity_manager "$1" 2>/dev/null; }

dc_put() {
    run_t 10 device_config put activity_manager "$1" "$2" >/dev/null 2>&1
    if [ "$(dc_get "$1")" = "$2" ]; then log "dc $1=$2 ok"; else log "dc $1=$2 FALHOU"; fi
}

# --- Frente A: Doze (device_idle) ---
dc_idle_get() { run_t 10 device_config get device_idle "$1" 2>/dev/null; }

dc_idle_put() {
    run_t 10 device_config put device_idle "$1" "$2" >/dev/null 2>&1
    if [ "$(dc_idle_get "$1")" = "$2" ]; then log "dc device_idle $1=$2 ok"; return 0; else log "dc device_idle $1=$2 FALHOU"; return 1; fi
}

dc_idle_del() { run_t 10 device_config delete device_idle "$1" >/dev/null 2>&1; }

# Fallback pre-Android 12 (SDK < 31): funde uma chave na string global
# device_idle_constants sem apagar as chaves que a ROM ja la tem.
set_idle_const() { # $1=chave $2=valor
    cur=$(run_t 10 settings get global device_idle_constants 2>/dev/null)
    [ "$cur" = "null" ] && cur=""
    case ",$cur," in
        *",$1="*) new=$(echo "$cur" | sed -E "s/(^|,)$1=[^,]*/\1$1=$2/") ;;
        *) [ -n "$cur" ] && new="$cur,$1=$2" || new="$1=$2" ;;
    esac
    run_t 10 settings put global device_idle_constants "$new" >/dev/null 2>&1
    got=$(run_t 10 settings get global device_idle_constants 2>/dev/null)
    case ",$got," in *",$1=$2,"*|*",$1=$2") log "idle_const $1=$2 ok" ;; *) log "idle_const $1=$2 FALHOU" ;; esac
}

pkg_installed() { pm list packages "$1" 2>/dev/null | grep -q "^package:$1$"; }

wl_listed() { run_t 10 dumpsys deviceidle whitelist 2>/dev/null | grep -qF "$1"; }

wl_add() { # $1=pkg
    if command -v cmd >/dev/null 2>&1 && run_t 10 cmd deviceidle whitelist "+$1" >/dev/null 2>&1; then
        log "whitelist +$1 ok"
    elif run_t 10 dumpsys deviceidle whitelist "+$1" >/dev/null 2>&1; then
        log "whitelist +$1 ok (dumpsys)"
    else
        log "whitelist +$1 FALHOU"
    fi
}

appop_get() { # $1=pkg $2=op -> allow|ignore|deny|... ou "unset"
    v=$(run_t 10 cmd appops get "$1" "$2" 2>/dev/null | sed -n "s/^$2: *//p" | head -n 1)
    [ -z "$v" ] && v=unset
    echo "$v"
}

# --- Frente B: arranque rapido ---
dc_get_nb() { run_t 10 device_config get activity_manager_native_boot "$1" 2>/dev/null; }

dc_put_nb() {
    run_t 10 device_config put activity_manager_native_boot "$1" "$2" >/dev/null 2>&1
    if [ "$(dc_get_nb "$1")" = "$2" ]; then log "dc-nb $1=$2 ok"; else log "dc-nb $1=$2 FALHOU (só vale após reboot)"; fi
}

# Primeiro caminho existente para um nó uclamp (cpuctl em cgroup v1,
# cpuset no layout unificado cgroup v2; o caminho varia com o kernel/ROM).
uclamp_path() {
    for base in /dev/cpuctl /dev/cpuset; do
        [ -f "$base/$1/$2" ] && { echo "$base/$1/$2"; return 0; }
    done
    return 1
}

read_node() { [ -f "$1" ] && cat "$1" 2>/dev/null || echo null; }

write_node() {
    # $1=ficheiro $2=valor $3=etiqueta
    [ -f "$1" ] || { log "node $3 ausente ($1)"; return 1; }
    cur=$(cat "$1" 2>/dev/null)
    [ "$cur" = "$2" ] && { log "node $3 já=$2"; return 0; }
    echo "$2" > "$1" 2>/dev/null
    if [ "$(cat "$1" 2>/dev/null)" = "$2" ]; then log "node $3=$2 ok (era $cur)"; else log "node $3=$2 FALHOU (lido: $(cat "$1" 2>/dev/null))"; fi
}

write_uclamp() {
    # $1=grupo $2=nome $3=valor $4=etiqueta
    p=$(uclamp_path "$1" "$2") || { log "node $4 ausente (sem cpuctl/cpuset)"; return 1; }
    write_node "$p" "$3" "$4"
}

orig_append() {
    # $1=chave $2=valor ("null" se ausente): acrescenta so se a chave faltar.
    grep -q "^$1=" "$ORIG" || echo "$1=$2" >> "$ORIG"
}

# --- Frente C: fluidez (sysfs) ---
write_sysfs() {
    # $1=caminho $2=valor $3=rotulo
    [ -f "$1" ] || return
    echo "$2" > "$1" 2>/dev/null
    if [ "$(cat "$1" 2>/dev/null)" = "$2" ]; then log "fluid $3=$2 ok"; else log "fluid $3=$2 FALHOU"; fi
}

# --- Frente D: bateria (Doze por settings + vigia de tela) ---
idle_str_set() {
    # $1=string atual $2=chave $3=valor -> imprime a string nova (shell puro, sem sed)
    out=""; found=0; rest="$1,"
    while [ -n "$rest" ]; do
        kv=${rest%%,*}
        rest=${rest#*,}
        case "$kv" in
            "") ;;
            "$2="*) out="${out:+$out,}$2=$3"; found=1 ;;
            *) out="${out:+$out,}$kv" ;;
        esac
    done
    [ "$found" = 0 ] && out="${out:+$out,}$2=$3"
    printf '%s' "$out"
}

idle_str_del() {
    # $1=string atual $2=chave -> imprime a string sem a chave (shell puro, sem sed)
    out=""; rest="$1,"
    while [ -n "$rest" ]; do
        kv=${rest%%,*}
        rest=${rest#*,}
        case "$kv" in
            ""|"$2="*) ;;
            *) out="${out:+$out,}$kv" ;;
        esac
    done
    printf '%s' "$out"
}

idle_apply_via_settings() {
    # $1=chave $2=valor: fallback quando o device_config rejeita a escrita.
    # Preserva a string do OEM: so se altera a nossa chave, o resto fica igual.
    cur=$(run_t 10 settings get global device_idle_constants 2>/dev/null)
    [ "$cur" = "null" ] && cur=""
    new=$(idle_str_set "$cur" "$1" "$2")
    run_t 10 settings put global device_idle_constants "$new" >/dev/null 2>&1
    chk=$(run_t 10 settings get global device_idle_constants 2>/dev/null)
    case ",$chk," in
        *",$1=$2,"*) log "idle_constants $1=$2 ok (via settings)"; return 0 ;;
        *) log "idle_constants $1=$2 FALHOU (via settings)"; return 1 ;;
    esac
}

idle_put() {
    # $1=chave $2=valor: escreve nos DOIS sitios (DeviceConfig e settings).
    ok=0
    dc_idle_put "$1" "$2" && ok=1
    idle_apply_via_settings "$1" "$2" && ok=1
    [ "$ok" = 1 ] && return 0 || return 1
}

idle_restore_one() {
    # $1=chave $2=valor original (null = apagar). Repoe nos dois sitios.
    # Chave ausente no backup (orig.conf antigo) -> nao faz nada, nunca apaga as cegas.
    [ -n "$2" ] || return 0
    if [ "$2" = null ]; then
        run_t 10 device_config delete device_idle "$1" >/dev/null 2>&1
        cur=$(run_t 10 settings get global device_idle_constants 2>/dev/null)
        [ "$cur" = "null" ] && cur=""
        new=$(idle_str_del "$cur" "$1")
        if [ -z "$new" ]; then
            run_t 10 settings delete global device_idle_constants >/dev/null 2>&1
        elif [ "$new" != "$cur" ]; then
            run_t 10 settings put global device_idle_constants "$new" >/dev/null 2>&1
        fi
    else
        idle_put "$1" "$2" >/dev/null 2>&1
    fi
}

set_global_checked() {
    run_t 10 settings put global "$1" "$2" >/dev/null 2>&1
    if [ "$(run_t 10 settings get global "$1" 2>/dev/null)" = "$2" ]; then log "settings global $1=$2 ok"; else log "settings global $1=$2 FALHOU"; fi
}

ensure_push_whitelist() {
    # Push/notificacoes: GMS e GSF ficam SEMPRE na whitelist do Doze.
    # So se ADICIONA; nunca se tira nada daqui.
    wl=$(run_t 10 dumpsys deviceidle 2>/dev/null)
    for pkg in $BATTERY_PUSH_PKGS; do
        case "$wl" in
            *"$pkg"*) log "push whitelist: $pkg ja presente" ;;
            *) run_t 10 dumpsys deviceidle whitelist "+$pkg" >/dev/null 2>&1; log "push whitelist: +$pkg aplicado" ;;
        esac
    done
}

is_screen_off() {
    # 0 = tela desligada E sem carregador; 1 = tela ligada ou a carregar.
    st=$(run_t 10 dumpsys deviceidle 2>/dev/null)
    case "$st" in
        *"mScreenOn=false"*)
            case "$st" in
                *"mCharging=true"*) return 1 ;;
                *) return 0 ;;
            esac
            ;;
        *"mScreenOn=true"*) return 1 ;;
    esac
    # Fallback: PowerManager (mWakefulness=Asleep/Dozing = tela apagada)
    case "$(run_t 10 dumpsys power 2>/dev/null | grep -m1 'mWakefulness=')" in
        *"mWakefulness=Awake"*) return 1 ;;
        *"mWakefulness="*) return 0 ;;
    esac
    return 1
}

# --- Backup dos valores originais (todas as frentes) ---
# Chaves device_idle geridas pelo modulo (Frente A: 6; Frente D: 3).
# A chave light_idle_maintenance_max_budget e da Frente A (300000, compromisso);
# a Frente D nao a mexe para as duas nao lutarem por ela.
IDLE_KEYS="light_idle_maintenance_min_budget light_idle_maintenance_max_budget idle_pending_to min_deep_maintenance_time idle_to max_idle_to light_after_inactive_to inactive_to idle_after_inactive_to"

backup_retain_conf() {
    # Frente A: estado por pacote (ficheiro separado, uma linha por pacote).
    : > "$MODDIR/orig_retain.conf"
    for pkg in $RETAIN_PKGS; do
        pkg_installed "$pkg" || continue
        wl_listed "$pkg" && w=1 || w=0
        b=$(run_t 10 am get-standby-bucket "$pkg" 2>/dev/null); [ -z "$b" ] && b=unknown
        r=$(appop_get "$pkg" RUN_ANY_IN_BACKGROUND)
        k=$(appop_get "$pkg" WAKE_LOCK)
        echo "$pkg|wl=$w|bucket=$b|runany=$r|wakelock=$k" >> "$MODDIR/orig_retain.conf"
    done
}

backup_sugov_conf() {
    # Frente C: backup dos tunables sysfs (um por linha: policy up down).
    {
        for p in /sys/devices/system/cpu/cpufreq/policy*/schedutil/up_rate_limit_us; do
            [ -f "$p" ] || continue
            pol=${p%/schedutil/up_rate_limit_us}
            echo "$pol $(cat "$pol/schedutil/up_rate_limit_us" 2>/dev/null) $(cat "$pol/schedutil/down_rate_limit_us" 2>/dev/null)"
        done
    } > "$MODDIR/orig-sugov.conf"
}

backup_orig() {
    if [ -f "$ORIG" ]; then
        # Upgrade de versao anterior: acrescenta as chaves novas que faltam.
        backup_orig_missing
        backup_orig_b
        [ -f "$MODDIR/orig_retain.conf" ] || backup_retain_conf
        [ -f "$MODDIR/orig-sugov.conf" ] || backup_sugov_conf
        return
    fi
    command -v device_config >/dev/null 2>&1 || return
    v1=$(dc_get max_cached_processes);  [ "$v1" = "$MAX_CACHED" ]  && v1=null
    v2=$(dc_get max_phantom_processes); [ "$v2" = "$MAX_PHANTOM" ] && v2=null
    v3=$(dc_get use_compaction)
    v4=$(run_t 10 settings get global settings_enable_monitor_phantom_procs 2>/dev/null)
    [ "$v4" = "false" ] && v4=null
    # Frente D: Bateria Adaptativa, App Standby, whitelist de push, string de Doze.
    b6=$(run_t 10 settings get global adaptive_battery_management_enabled 2>/dev/null)
    [ "$b6" = "null" ] && b6=null
    b7=$(run_t 10 settings get global app_standby_enabled 2>/dev/null)
    [ "$b7" = "null" ] && b7=null
    b8=0; run_t 10 dumpsys deviceidle 2>/dev/null | grep -q "com.google.android.gms" && b8=1
    b9=0; run_t 10 dumpsys deviceidle 2>/dev/null | grep -q "com.google.android.gsf" && b9=1
    c1=$(run_t 10 settings get global device_idle_constants 2>/dev/null)
    [ "$c1" = "null" ] && c1=null
    c2=$(run_t 10 settings get global device_idle_constants_user 2>/dev/null)
    [ "$c2" = "null" ] && c2=null
    # Frente C: props de fluidez (getprop vazio -> null; o || nao apanha vazio).
    fp_latch=$(getprop debug.sf.latch_unsignaled 2>/dev/null); [ -z "$fp_latch" ] && fp_latch=null
    fp_bp=$(getprop debug.sf.disable_backpressure 2>/dev/null); [ -z "$fp_bp" ] && fp_bp=null
    fp_dirty=$(getprop debug.hwui.render_dirty_regions 2>/dev/null); [ -z "$fp_dirty" ] && fp_dirty=null
    fp_ctx=$(getprop ro.surface_flinger.use_context_priority 2>/dev/null); [ -z "$fp_ctx" ] && fp_ctx=null
    fp_maxbuf=$(getprop ro.surface_flinger.max_frame_buffer_acquired_buffers 2>/dev/null); [ -z "$fp_maxbuf" ] && fp_maxbuf=null
    fp_idle=$(getprop ro.surface_flinger.set_idle_timer_ms 2>/dev/null); [ -z "$fp_idle" ] && fp_idle=null
    cbm=$(cat /sys/module/cpu_boost/parameters/input_boost_ms 2>/dev/null); [ -z "$cbm" ] && cbm=null
    {
        echo "ORIG_MAXC=${v1:-null}"
        echo "ORIG_PHANTOM=${v2:-null}"
        echo "ORIG_COMPACT=${v3:-null}"
        echo "ORIG_MONITOR=${v4:-null}"
        # Frentes A + D: chaves device_idle (null = nao definido, repor com delete).
        for k in $IDLE_KEYS; do
            v=$(dc_idle_get "$k"); [ -z "$v" ] && v=null
            echo "ORIG_IDLE_${k}=${v}"
        done
        echo "ORIG_IDLE_CONSTANTS='${c1:-null}'"
        echo "ORIG_IDLE_CONSTS_USER='${c2:-null}'"
        echo "ORIG_ADAPTIVE_BATTERY=${b6:-null}"
        echo "ORIG_APP_STANDBY=${b7:-null}"
        echo "ORIG_GMS_WHITELIST=${b8:-0}"
        echo "ORIG_GSF_WHITELIST=${b9:-0}"
        # Frente C: props de fluidez.
        echo "ORIG_FLUID_LATCH=$fp_latch"
        echo "ORIG_FLUID_BACKPRESSURE=$fp_bp"
        echo "ORIG_FLUID_DIRTY=$fp_dirty"
        echo "ORIG_FLUID_CTXPRIO=$fp_ctx"
        echo "ORIG_FLUID_MAXBUF=$fp_maxbuf"
        echo "ORIG_FLUID_IDLE=$fp_idle"
        echo "ORIG_CPU_BOOST_MS=$cbm"
    } > "$ORIG"
    backup_retain_conf
    backup_sugov_conf
    log "backup dos valores originais salvo"
}

backup_orig_missing() {
    # Acrescenta ao orig.conf as chaves novas (Frentes A/C/D) que uma versao
    # anterior do modulo nao guardou. So acrescenta as que faltam.
    command -v device_config >/dev/null 2>&1 || return
    for k in $IDLE_KEYS; do
        grep -q "^ORIG_IDLE_${k}=" "$ORIG" || { v=$(dc_idle_get "$k"); [ -z "$v" ] && v=null; echo "ORIG_IDLE_${k}=$v" >> "$ORIG"; }
    done
    grep -q "^ORIG_IDLE_CONSTANTS=" "$ORIG" || { v=$(run_t 10 settings get global device_idle_constants 2>/dev/null); [ "$v" = "null" ] && v=null; echo "ORIG_IDLE_CONSTANTS='${v:-null}'" >> "$ORIG"; }
    grep -q "^ORIG_IDLE_CONSTS_USER=" "$ORIG" || { v=$(run_t 10 settings get global device_idle_constants_user 2>/dev/null); [ "$v" = "null" ] && v=null; echo "ORIG_IDLE_CONSTS_USER='${v:-null}'" >> "$ORIG"; }
    grep -q "^ORIG_ADAPTIVE_BATTERY=" "$ORIG" || { v=$(run_t 10 settings get global adaptive_battery_management_enabled 2>/dev/null); [ "$v" = "null" ] && v=null; echo "ORIG_ADAPTIVE_BATTERY=${v:-null}" >> "$ORIG"; }
    grep -q "^ORIG_APP_STANDBY=" "$ORIG" || { v=$(run_t 10 settings get global app_standby_enabled 2>/dev/null); [ "$v" = "null" ] && v=null; echo "ORIG_APP_STANDBY=${v:-null}" >> "$ORIG"; }
    grep -q "^ORIG_GMS_WHITELIST=" "$ORIG" || { v=0; run_t 10 dumpsys deviceidle 2>/dev/null | grep -q "com.google.android.gms" && v=1; echo "ORIG_GMS_WHITELIST=$v" >> "$ORIG"; }
    grep -q "^ORIG_GSF_WHITELIST=" "$ORIG" || { v=0; run_t 10 dumpsys deviceidle 2>/dev/null | grep -q "com.google.android.gsf" && v=1; echo "ORIG_GSF_WHITELIST=$v" >> "$ORIG"; }
    for kv in "ORIG_FLUID_LATCH:debug.sf.latch_unsignaled" "ORIG_FLUID_BACKPRESSURE:debug.sf.disable_backpressure" "ORIG_FLUID_DIRTY:debug.hwui.render_dirty_regions" "ORIG_FLUID_CTXPRIO:ro.surface_flinger.use_context_priority" "ORIG_FLUID_MAXBUF:ro.surface_flinger.max_frame_buffer_acquired_buffers" "ORIG_FLUID_IDLE:ro.surface_flinger.set_idle_timer_ms"; do
        key=${kv%%:*}; prop=${kv#*:}
        grep -q "^$key=" "$ORIG" || { v=$(getprop "$prop" 2>/dev/null); [ -z "$v" ] && v=null; echo "$key=$v" >> "$ORIG"; }
    done
    grep -q "^ORIG_CPU_BOOST_MS=" "$ORIG" || { v=$(cat /sys/module/cpu_boost/parameters/input_boost_ms 2>/dev/null); [ -z "$v" ] && v=null; echo "ORIG_CPU_BOOST_MS=$v" >> "$ORIG"; }
    log "backup orig (frentes A/C/D) verificado"
}

backup_orig_b() {
    # Frente B: acrescenta so as chaves em falta (migracao de orig.conf antigo).
    [ -f "$ORIG" ] || return
    command -v device_config >/dev/null 2>&1 || return
    v=$(dc_get use_freezer);                   [ "$v" = "true" ] && v=null; orig_append ORIG_FREEZER_DC "${v:-null}"
    v=$(dc_get_nb use_freezer);                [ "$v" = "true" ] && v=null; orig_append ORIG_FREEZER_NB "${v:-null}"
    v=$(dc_get process_start_async);           [ "$v" = "true" ] && v=null; orig_append ORIG_PROC_ASYNC "${v:-null}"
    v=$(dc_get content_provider_retain_time);  [ "$v" = "$CP_RETAIN_MS" ] && v=null; orig_append ORIG_CP_RETAIN "${v:-null}"
    v=$(run_t 10 settings get global cached_apps_freezer 2>/dev/null)
    [ "$v" = "enabled" ] && v=null; orig_append ORIG_FREEZER_SET "${v:-null}"
    p=$(uclamp_path top-app cpu.uclamp.min);            [ -n "$p" ] && orig_append ORIG_UCLAMP_TOP_MIN "$(read_node "$p")"
    p=$(uclamp_path top-app cpu.uclamp.latency_sensitive); [ -n "$p" ] && orig_append ORIG_UCLAMP_TOP_LAT "$(read_node "$p")"
    p=$(uclamp_path foreground cpu.uclamp.min);         [ -n "$p" ] && orig_append ORIG_UCLAMP_FG_MIN "$(read_node "$p")"
    p=$(uclamp_path foreground cpu.uclamp.latency_sensitive); [ -n "$p" ] && orig_append ORIG_UCLAMP_FG_LAT "$(read_node "$p")"
    [ -f /dev/stune/top-app/schedtune.boost ] && orig_append ORIG_STUNE_TOP_BOOST "$(read_node /dev/stune/top-app/schedtune.boost)"
    [ -f /dev/stune/top-app/schedtune.prefer_idle ] && orig_append ORIG_STUNE_TOP_IDLE "$(read_node /dev/stune/top-app/schedtune.prefer_idle)"
    [ -f /dev/stune/foreground/schedtune.boost ] && orig_append ORIG_STUNE_FG_BOOST "$(read_node /dev/stune/foreground/schedtune.boost)"
    [ -f /dev/stune/foreground/schedtune.prefer_idle ] && orig_append ORIG_STUNE_FG_IDLE "$(read_node /dev/stune/foreground/schedtune.prefer_idle)"
    log "backup orig (frente B) verificado"
}

apply_framework() {
    if command -v device_config >/dev/null 2>&1; then
        dc_put max_cached_processes $MAX_CACHED
        dc_put max_phantom_processes $MAX_PHANTOM
        [ "$DISABLE_COMPACTION" = 1 ] && dc_put use_compaction false
    else
        log "device_config indisponivel"
    fi
    run_t 10 settings put global settings_enable_monitor_phantom_procs false 2>/dev/null
}

# --- Frente B: arranque rapido ---
apply_uclamp() {
    # uclamp moderno (cpuctl/cpuset); fallback legado SchedTune (stune).
    if uclamp_path top-app cpu.uclamp.min >/dev/null 2>&1; then
        write_uclamp top-app cpu.uclamp.min "$UCLAMP_TOP_MIN" uclamp_top_min
        write_uclamp top-app cpu.uclamp.latency_sensitive 1 uclamp_top_lat
        write_uclamp foreground cpu.uclamp.min "$UCLAMP_FG_MIN" uclamp_fg_min
        write_uclamp foreground cpu.uclamp.latency_sensitive 1 uclamp_fg_lat
    elif [ -d /dev/stune ]; then
        write_node /dev/stune/top-app/schedtune.boost 10 stune_top_boost
        write_node /dev/stune/top-app/schedtune.prefer_idle 1 stune_top_idle
        write_node /dev/stune/foreground/schedtune.boost 0 stune_fg_boost
        write_node /dev/stune/foreground/schedtune.prefer_idle 1 stune_fg_idle
    else
        log "sem cpuctl/cpuset nem stune (uclamp n/a neste kernel)"
    fi
}

apply_fast_launch() {
    [ "$FAST_LAUNCH" = 1 ] || { log "fast_launch desligado"; return; }
    if command -v device_config >/dev/null 2>&1; then
        dc_put use_freezer true
        dc_put_nb use_freezer true
        dc_put process_start_async true
        dc_put content_provider_retain_time $CP_RETAIN_MS
    else
        log "device_config indisponivel (fast_launch)"
    fi
    v=$(run_t 10 settings get global cached_apps_freezer 2>/dev/null)
    if [ "$v" != "enabled" ]; then
        run_t 10 settings put global cached_apps_freezer enabled 2>/dev/null
        if [ "$(run_t 10 settings get global cached_apps_freezer 2>/dev/null)" = "enabled" ]; then
            log "settings cached_apps_freezer=enabled ok"
        else
            log "settings cached_apps_freezer=enabled FALHOU (lido: $v)"
        fi
    else
        log "settings cached_apps_freezer já=enabled"
    fi
    apply_uclamp
}

check_uclamp() {
    [ "$FAST_LAUNCH" = 1 ] || return
    p=$(uclamp_path top-app cpu.uclamp.min)
    if [ -n "$p" ] && [ "$(cat "$p" 2>/dev/null)" != "$UCLAMP_TOP_MIN" ]; then
        log "uclamp divergiu, reaplicando"
        apply_uclamp
    fi
}

apply_kernel() {
    echo $SWAPPINESS > /proc/sys/vm/swappiness 2>/dev/null
    echo $DIRTY_RATIO > /proc/sys/vm/dirty_ratio 2>/dev/null
    echo $DIRTY_BG_RATIO > /proc/sys/vm/dirty_background_ratio 2>/dev/null
    echo $VFS_CACHE_PRESSURE > /proc/sys/vm/vfs_cache_pressure 2>/dev/null
    echo $PAGE_CLUSTER > /proc/sys/vm/page-cluster 2>/dev/null
}

# --- Frente A: retencao com a tela desligada ---
apply_screen_off() {
    [ "$SCREEN_OFF_RETENTION" = 1 ] || { log "screen-off retention desligada (SCREEN_OFF_RETENTION=0)"; return; }
    sdk=$(getprop ro.build.version.sdk)
    if [ "$sdk" -ge 31 ] 2>/dev/null && command -v device_config >/dev/null 2>&1; then
        dc_idle_put light_idle_maintenance_min_budget $IDLE_LIGHT_MAINT_MIN
        dc_idle_put light_idle_maintenance_max_budget $IDLE_LIGHT_MAINT_MAX
        dc_idle_put idle_pending_to $IDLE_PENDING_TO
        dc_idle_put min_deep_maintenance_time $IDLE_MIN_DEEP_MAINT
        dc_idle_put idle_to $IDLE_TO
        dc_idle_put max_idle_to $IDLE_MAX_TO
    elif [ "$sdk" -lt 31 ] 2>/dev/null; then
        set_idle_const light_idle_maintenance_min_budget $IDLE_LIGHT_MAINT_MIN
        set_idle_const light_idle_maintenance_max_budget $IDLE_LIGHT_MAINT_MAX
        set_idle_const idle_pending_to $IDLE_PENDING_TO
        set_idle_const min_deep_maintenance_time $IDLE_MIN_DEEP_MAINT
        set_idle_const idle_to $IDLE_TO
        set_idle_const max_idle_to $IDLE_MAX_TO
    else
        log "device_config indisponivel, Doze suave nao aplicado"
    fi
    for pkg in $RETAIN_PKGS; do
        pkg_installed "$pkg" || { log "retain: $pkg nao instalado, salto"; continue; }
        wl_listed "$pkg" || wl_add "$pkg"
        b=$(run_t 10 am get-standby-bucket "$pkg" 2>/dev/null)
        if [ "$b" != "10" ]; then
            run_t 10 am set-standby-bucket "$pkg" active >/dev/null 2>&1
            [ "$(run_t 10 am get-standby-bucket "$pkg" 2>/dev/null)" = "10" ] \
                && log "bucket $pkg=active ok" || log "bucket $pkg=active FALHOU (era $b)"
        fi
        [ "$(appop_get "$pkg" RUN_ANY_IN_BACKGROUND)" != "allow" ] \
            && run_t 10 cmd appops set "$pkg" RUN_ANY_IN_BACKGROUND allow >/dev/null 2>&1
        [ "$(appop_get "$pkg" WAKE_LOCK)" != "allow" ] \
            && run_t 10 cmd appops set "$pkg" WAKE_LOCK allow >/dev/null 2>&1
    done
}

# --- Frente C: fluidez (sysfs) ---
apply_fluid_sysfs() {
    # Governador reactivo ao toque + input boost.
    # So mexe onde o no existe e onde o governador JA E schedutil.
    # Nunca muda o governador, nunca inventa frequencias.
    [ "$FLUID_60" = 1 ] || return
    [ "$FLUID_TOUCH_BOOST" = 1 ] || return
    for p in /sys/devices/system/cpu/cpufreq/policy*/schedutil/up_rate_limit_us; do
        [ -f "$p" ] || continue
        pol=${p%/schedutil/up_rate_limit_us}
        [ "$(cat "$pol/scaling_governor" 2>/dev/null)" = "schedutil" ] || continue
        write_sysfs "$pol/schedutil/up_rate_limit_us" 500 "schedutil_up"
        write_sysfs "$pol/schedutil/down_rate_limit_us" 20000 "schedutil_down"
    done
    # cpu_boost e Qualcomm-especifico; a frequencia de boost NAO se toca
    # (especifica de cada SoC). So se alonga a duracao do boost existente.
    if [ -f /sys/module/cpu_boost/parameters/input_boost_ms ]; then
        write_sysfs /sys/module/cpu_boost/parameters/input_boost_ms 80 "cpu_boost_ms"
    else
        log "fluid cpu_boost ausente, salto"
    fi
}

# --- Frente D: bateria (perfis de tela) ---
apply_battery_base() {
    # Base persistente (independente da tela): Bateria Adaptativa + App Standby + push livre.
    [ "$BATTERY_SCREEN_OFF" = 1 ] || return 0
    set_global_checked adaptive_battery_management_enabled 1
    set_global_checked app_standby_enabled 1
    ensure_push_whitelist
}

apply_battery_off() {
    # Perfil tela desligada: Doze entra mais cedo, manutencoes mais curtas.
    # (light_idle_maintenance_max_budget e da Frente A e nao se mexe aqui.)
    [ "$BATTERY_SCREEN_OFF" = 1 ] || return 0
    idle_put light_after_inactive_to $BATTERY_LIGHT_AFTER_INACTIVE_TO
    idle_put inactive_to $BATTERY_INACTIVE_TO
    idle_put idle_after_inactive_to $BATTERY_IDLE_AFTER_INACTIVE_TO
    ensure_push_whitelist
    log "battery: perfil tela-desligada aplicado"
}

apply_battery_on() {
    # Perfil tela ligada: repoe os valores originais do aparelho.
    # Sem guarda de flag de proposito: repor originais e sempre seguro, e e isto
    # que limpa valores antigos quando a frente e desligada (BATTERY_SCREEN_OFF=0).
    [ -f "$ORIG" ] && . "$ORIG"
    idle_restore_one light_after_inactive_to "$ORIG_IDLE_light_after_inactive_to"
    idle_restore_one inactive_to "$ORIG_IDLE_inactive_to"
    idle_restore_one idle_after_inactive_to "$ORIG_IDLE_idle_after_inactive_to"
    log "battery: perfil tela-ligada aplicado (originais repostos)"
}

reinit_lmkd() {
    resetprop lmkd.reinit 0
    setprop lmkd.reinit 1
    log "lmkd reinit forcado (0->1)"
}

memlimiter() {
    command -v am >/dev/null 2>&1 || return
    sdk=$(getprop ro.build.version.sdk)
    if [ "$MEMLIMIT_IGNORE" = 1 ] && [ "$sdk" -ge 37 ] 2>/dev/null; then
        run_t 10 am memory-limiter ignore all >/dev/null 2>&1
        log "memory-limiter ignore all (sdk=$sdk)"
    elif [ "$MEMLIMIT_IGNORE" = 1 ]; then
        log "memory-limiter ignore pedido mas sdk=$sdk < 37, sem efeito"
    fi
    if [ "$sdk" -ge 37 ] 2>/dev/null; then
        st=$(run_t 10 am memory-limiter status 2>&1 | head -n 12)
        log "memory-limiter: $(echo "$st" | tr '\n' ' ' | cut -c1-300)"
    fi
}

# --- Frente B: dexopt uma vez por arranque ---
dexopt_once() {
    [ "$FAST_LAUNCH" = 1 ] && [ "$FAST_DEXOPT" = 1 ] || return
    command -v cmd >/dev/null 2>&1 || { log "dexopt: cmd indisponivel"; return; }
    command -v pgrep >/dev/null 2>&1 && pgrep dex2oat >/dev/null 2>&1 && { log "dexopt: dex2oat já a correr, a saltar"; return; }
    bt=$(grep '^btime' /proc/stat 2>/dev/null | awk '{print $2}')
    mark="$MODDIR/.dexopt_boot"
    if [ -n "$bt" ] && [ -f "$mark" ] && [ "$(cat "$mark" 2>/dev/null)" = "$bt" ]; then
        log "dexopt: já feito neste arranque, a saltar"
        return
    fi
    lvl=$(run_t 10 dumpsys battery 2>/dev/null | grep '^  level:' | tr -dc '0-9')
    chg=$(run_t 10 dumpsys battery 2>/dev/null | grep -E 'powered: true' | head -n 1)
    if [ -n "$lvl" ] && [ "$lvl" -lt "$DEXOPT_MIN_BATT" ] && [ -z "$chg" ]; then
        log "dexopt: bateria $lvl% sem carregador, a saltar"
        return
    fi
    log "dexopt: bg-dexopt-job a começar (bateria ${lvl:-?}%)"
    run_t 3600 cmd package bg-dexopt-job >/dev/null 2>&1
    log "dexopt: bg-dexopt-job terminou (rc=$?)"
    [ -n "$bt" ] && echo "$bt" > "$mark" 2>/dev/null
}

# --- Frente D: vigia da tela ---
screen_watch_loop() {
    # Vigia a tela (poll de BATTERY_POLL_SEC s) e troca o perfil de Doze na transicao.
    # Corre em background; o watchdog de 600 s do max_cached_processes continua
    # no loop principal do service.sh, intocado.
    state="unknown"
    while true; do
        sleep $BATTERY_POLL_SEC
        if is_screen_off; then new="off"; else new="on"; fi
        if [ "$new" != "$state" ]; then
            state="$new"
            if [ "$state" = "off" ]; then apply_battery_off; else apply_battery_on; fi
        fi
    done
}

apply_all() {
    apply_props
    apply_framework
    apply_fast_launch
    apply_kernel
    apply_screen_off
    apply_fluid_props
    apply_fluid_sysfs
    reinit_lmkd
    memlimiter
    apply_battery_base
}

log "start (sdk=$(getprop ro.build.version.sdk))"

i=0
until [ "$(getprop sys.boot_completed)" = "1" ]; do
    i=$((i + 1))
    [ $i -gt 120 ] && { log "boot_completed nao veio em 10min, abortando"; exit 0; }
    sleep 5
done
sleep 10
backup_orig
backup_orig_b
apply_all
sleep 30
apply_all
log "done"
( sleep $DEXOPT_DELAY_S; dexopt_once ) &
[ "$BATTERY_SCREEN_OFF" = 1 ] && screen_watch_loop &
[ "$BATTERY_SCREEN_OFF" = 1 ] || apply_battery_on

while true; do
    sleep 600
    if command -v device_config >/dev/null 2>&1 && [ "$(dc_get max_cached_processes)" != "$MAX_CACHED" ]; then
        log "device_config divergiu, reaplicando"
        apply_framework
    fi
    if [ "$SCREEN_OFF_RETENTION" = 1 ]; then
        drift=0
        for k in light_idle_maintenance_min_budget light_idle_maintenance_max_budget idle_pending_to min_deep_maintenance_time idle_to max_idle_to; do
            case "$k" in
                light_idle_maintenance_min_budget) want=$IDLE_LIGHT_MAINT_MIN ;;
                light_idle_maintenance_max_budget) want=$IDLE_LIGHT_MAINT_MAX ;;
                idle_pending_to) want=$IDLE_PENDING_TO ;;
                min_deep_maintenance_time) want=$IDLE_MIN_DEEP_MAINT ;;
                idle_to) want=$IDLE_TO ;;
                max_idle_to) want=$IDLE_MAX_TO ;;
            esac
            [ "$(dc_idle_get "$k")" != "$want" ] && drift=1
        done
        [ $drift = 1 ] && { log "device_idle divergiu, reaplicando"; apply_screen_off; } || apply_screen_off
    fi
    check_uclamp
    if [ "$FLUID_60" = 1 ] && [ "$FLUID_TOUCH_BOOST" = 1 ]; then
        for p in /sys/devices/system/cpu/cpufreq/policy*/schedutil/up_rate_limit_us; do
            [ -f "$p" ] || break
            if [ "$(cat "$p" 2>/dev/null)" != "500" ]; then
                log "fluid schedutil divergiu, reaplicando"
                apply_fluid_sysfs
            fi
            break
        done
    fi
done
