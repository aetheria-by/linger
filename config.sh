#!/system/bin/sh

MAX_CACHED=160
BG_LIMIT=160
MAX_PHANTOM=512
DISABLE_COMPACTION=0

LMK_CRITICAL=300
LMK_KILL_TIMEOUT_MS=200

SWAPPINESS=10
DIRTY_RATIO=20
DIRTY_BG_RATIO=10
VFS_CACHE_PRESSURE=50
PAGE_CLUSTER=0

# Frente A: 1 = ignora o memory limiter no Android 17 (am memory-limiter
# ignore all). Antes era 0 (so fazia log do status).
MEMLIMIT_IGNORE=1

# --- Frente A: retencao com a tela desligada ---
# 1 = aplica Doze suave + whitelist/buckets/appops dos pacotes em RETAIN_PKGS.
# 0 = frente desligada (o resto do modulo continua igual).
SCREEN_OFF_RETENTION=1

# Doze suave (device_idle, em ms). So estas 6 chaves mudam; o resto fica no
# padrao da ROM. Valores da Frente A, exceto IDLE_LIGHT_MAINT_MAX (ver nota).
IDLE_LIGHT_MAINT_MIN=120000
# Compromisso do coordenador: a Frente A queria 600000 e a Frente D queria
# 180000 para esta chave. Fica o padrao AOSP (300000): chega para sincronizar
# e nao estende o radio. A Frente A e dona desta chave; a Frente D nao a mexe.
IDLE_LIGHT_MAINT_MAX=300000
IDLE_PENDING_TO=600000
IDLE_MIN_DEEP_MAINT=60000
IDLE_TO=1800000
IDLE_MAX_TO=10800000

# Pacotes a reter com a tela desligada (Doze whitelist + bucket active +
# appops em allow). Lista do utilizador, separada por espacos. Por omissao
# vazia: so as constantes globais de Doze se aplicam. Exemplos:
# RETAIN_PKGS="com.whatsapp org.telegram.messenger org.thoughtcrime.securesms com.google.android.gm"
RETAIN_PKGS=""

# --- Frente B: arranque rapido (FAST_LAUNCH) ---
FAST_LAUNCH=1
FAST_DEXOPT=1
DEXOPT_DELAY_S=300
DEXOPT_MIN_BATT=25
UCLAMP_TOP_MIN=30
UCLAMP_FG_MIN=30
CP_RETAIN_MS=60000

# --- Frente C: fluidez a 60 Hz (ritmo de frames, nao velocidade) ---
# NUNCA mexer aqui nas escalas de animacao (window/transition/animator).
FLUID_60=1
# 1 = fila de frames com 2 buffers (menos ~16,7 ms de latencia); 0 = default do vendor (3).
FLUID_DOUBLE_BUFFER=1
# 1 = SF nao baixa a taxa de actualizacao em parado (custa bateria); 0 = comportamento normal.
FLUID_NO_IDLE_DROP=0
# 1 = schedutil reactivo + input boost (se os nos sysfs existirem); 0 = nao toca no CPU.
FLUID_TOUCH_BOOST=1

# --- Frente D: economia de bateria com a tela desligada (default ligada) ---
BATTERY_SCREEN_OFF=1
BATTERY_POLL_SEC=60
BATTERY_LIGHT_AFTER_INACTIVE_TO=60000
BATTERY_INACTIVE_TO=600000
BATTERY_IDLE_AFTER_INACTIVE_TO=900000
BATTERY_PUSH_PKGS="com.google.android.gms com.google.android.gsf"

apply_props() {
    resetprop ro.config.low_ram false
    resetprop ro.sys.fw.bg_apps_limit $BG_LIMIT
    resetprop ro.vendor.qti.sys.fw.bg_apps_limit $BG_LIMIT 2>/dev/null
    resetprop ro.vendor.qti.sys.fw.bservice_limit 64 2>/dev/null
    resetprop ro.vendor.qti.sys.fw.bservice_enable true 2>/dev/null

    resetprop ro.lmk.use_psi true
    resetprop ro.lmk.use_minfree_levels false
    resetprop ro.lmk.low 1001
    resetprop ro.lmk.medium 900
    resetprop ro.lmk.critical $LMK_CRITICAL
    resetprop ro.lmk.psi_partial_stall_ms 120
    resetprop ro.lmk.psi_complete_stall_ms 800
    resetprop ro.lmk.kill_heaviest_task false
    resetprop ro.lmk.thrashing_limit 100
    resetprop ro.lmk.swap_util_max 100
    resetprop ro.lmk.kill_timeout_ms $LMK_KILL_TIMEOUT_MS
}

apply_fluid_props() {
    # Frente C: fluidez a 60 Hz. As ro.* so pegam se aplicadas em
    # post-fs-data.sh (antes do SurfaceFlinger arrancar); a re-aplicacao
    # em service.sh e apenas reafirmacao, sem efeito ate ao proximo boot.
    # As debug.* sao lidas no arranque do SF / de cada app.
    [ "$FLUID_60" = 1 ] || return
    resetprop debug.sf.latch_unsignaled 1
    resetprop debug.sf.disable_backpressure 1
    resetprop debug.hwui.render_dirty_regions true
    resetprop ro.surface_flinger.use_context_priority true
    if [ "$FLUID_DOUBLE_BUFFER" = 1 ]; then
        resetprop ro.surface_flinger.max_frame_buffer_acquired_buffers 2
    fi
    if [ "$FLUID_NO_IDLE_DROP" = 1 ]; then
        resetprop ro.surface_flinger.set_idle_timer_ms 0
    fi
}
