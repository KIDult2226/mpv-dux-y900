#!/usr/bin/env bash
# mpv 0.42 / libplacebo / Wayland HDR30 check for the mojito panel.
#
# Plays the corrected 10-bit PQ test clips in the active niri session with
# --vo=gpu-next (NOT vo=null) and captures client-side colour-management
# evidence: mpv JSON IPC properties (source video-params, output
# video-out-params, VO/GPU, target-colour options, swapchain), the full
# verbose mpv log, and read-only wayland-info / niri output snapshots.
#
# It never changes HDR/WCG settings, never restarts anything, never
# injects input, and never captures the screen.  Playback is a normal
# foreground mpv window; quit it with q (or use --auto-exit SEC).
#
# Usage:
#   ./mpv_hdr30_check.sh [options]
#     --clip NAME      gray | color | gray-mdcv | color-mdcv | all
#                      (repeatable; default: gray color)
#     --mode MODE      auto | source | target          (default auto)
#                      auto: source if wp_color_manager_v1 is advertised,
#                      else target.  source = true HDR passthrough hint
#                      (compositor handles source PQ/BT.2020); refused if
#                      the compositor lacks wp_color_manager_v1.
#     --delay SEC      seconds before IPC sampling       (default 2.5)
#     --auto-exit SEC  quit mpv at this time; 0 = wait for q (default 0)
#     --out DIR        evidence root
#                      (default $HOME/.cache/y900-daily/hdr30/mpv/evidence)
#     --no-fs          windowed instead of --fs
#     --dry-run        print environment/commands; launch nothing
#     --dir DIR        clip directory (default: script's own directory)
#
# Optional env: MPV_WAYLAND_DEBUG=1 -> WAYLAND_DEBUG=client to
# <clip>.wayland.log (verbose protocol trace; can be large).
set -euo pipefail

here=$(cd -- "$(dirname -- "$0")" && pwd)
clip_dir=$here
out_root="$HOME/.cache/y900-daily/hdr30/mpv/evidence"
mode_sel=auto
delay=2.5
auto_exit=0
use_fs=1
dry=0
declare -a clips=()
declare -a clip_args=()

die() { echo "ERROR: $*" >&2; exit 2; }

add_clip() {
    case "$1" in
        gray)        clip_args+=("gray_hdr264.mkv") ;;
        color)       clip_args+=("color_hdr264.mkv") ;;
        gray-mdcv)   clip_args+=("gray_hdr264_mdcv.mkv") ;;
        color-mdcv)  clip_args+=("color_hdr264_mdcv.mkv") ;;
        all)         clip_args+=(gray_hdr264.mkv color_hdr264.mkv \
                                 gray_hdr264_mdcv.mkv color_hdr264_mdcv.mkv) ;;
        *.mkv)       clip_args+=("$1") ;;
        *)           die "unknown clip '$1'" ;;
    esac
}

while (($#)); do
    case "$1" in
        --clip)       add_clip "${2-}"; shift 2 ;;
        --mode)       mode_sel=${2-}; shift 2 ;;
        --delay)      delay=${2-}; shift 2 ;;
        --auto-exit)  auto_exit=${2-}; shift 2 ;;
        --out)        out_root=${2-}; shift 2 ;;
        --dir)        clip_dir=$(cd -- "${2-}" && pwd); shift 2 ;;
        --no-fs)      use_fs=0; shift ;;
        --dry-run)    dry=1; shift ;;
        -h|--help)    sed -n '2,38p' "$0"; exit 0 ;;
        *)            die "unknown option '$1'" ;;
    esac
done

if ((${#clip_args[@]} == 0)); then
    clip_args=(gray_hdr264.mkv color_hdr264.mkv)
fi
for name in "${clip_args[@]}"; do
    clips+=("$clip_dir/$name")
done
for c in "${clips[@]}"; do [[ -f "$c" ]] || die "missing clip: $c"; done

[[ $(id -u) -ne 0 ]] || die "run as the ordinary desktop user, not root"

# ---- active Wayland session environment (needed when invoked over SSH)
if [[ -z ${XDG_RUNTIME_DIR:-} ]]; then
    export XDG_RUNTIME_DIR="/run/user/$(id -u)"
fi
if [[ -z ${WAYLAND_DISPLAY:-} ]]; then
    for s in "$XDG_RUNTIME_DIR"/wayland-*; do
        if [[ -S "$s" ]]; then
            export WAYLAND_DISPLAY=$(basename -- "$s")
            break
        fi
    done
fi
[[ -n ${WAYLAND_DISPLAY:-} && -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]] \
    || die "no Wayland socket for user (WAYLAND_DISPLAY='${WAYLAND_DISPLAY:-}')"
if [[ -z ${NIRI_SOCKET:-} ]]; then
    for s in "$XDG_RUNTIME_DIR"/niri.*.sock; do
        if [[ -S "$s" ]]; then export NIRI_SOCKET="$s"; break; fi
    done
fi
export DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}

say() { printf '\n== %s\n' "$*"; }

say "preflight (read-only)"
echo "user=$(id -un) uid=$(id -u) kernel=$(uname -r)"
echo "WAYLAND_DISPLAY=$WAYLAND_DISPLAY XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR"
echo "NIRI_SOCKET=${NIRI_SOCKET:-<none>}"
ec=$(cat /sys/fs/ext4/sda16/errors_count 2>/dev/null || echo unknown)
echo "sda16 errors_count=$ec"
if [[ $ec =~ ^[0-9]+$ ]] && ((ec != 0)); then
    die "sda16 errors_count=$ec != 0; stopping before playback"
fi
uptime
free -m 2>/dev/null | sed -n '1,2p' || true
awk 'BEGIN{m=0} {if($1+0>m){m=$1+0; n=FILENAME}} END{if(m>0) printf "max thermal_zone temp=%.1f C (%s)\n", m/1000, n}' \
    /sys/class/thermal/thermal_zone*/temp 2>/dev/null || true
df -h "$HOME" | tail -1 || true

say "clip integrity"
if [[ -f "$clip_dir/SHA256SUMS" ]]; then
    (cd -- "$clip_dir" && sha256sum -c SHA256SUMS) || die "clip checksum mismatch"
else
    echo "no SHA256SUMS in $clip_dir"
fi

say "Wayland colour-management capability"
wli_file=/dev/null
if ((! dry)); then
    stamp=$(date +%Y%m%d-%H%M%S)
    evid="$out_root/$stamp"
    mkdir -p "$evid"
    wli_file="$evid/wayland-info.txt"
    {
        echo "WAYLAND_DISPLAY=$WAYLAND_DISPLAY"
        echo "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR"
        echo "NIRI_SOCKET=${NIRI_SOCKET:-}"
        echo "kernel=$(uname -r)"
    } > "$evid/env.txt"
    wayland-info > "$wli_file" 2>&1 || true
    if [[ -n ${NIRI_SOCKET:-} ]]; then
        niri msg outputs > "$evid/niri-outputs-before.txt" 2>&1 || true
        niri msg --json outputs > "$evid/niri-outputs-before.json" 2>&1 || true
    fi
fi
wli_out=$(wayland-info 2>/dev/null || true)
if grep -q "wp_color_manager_v1" <<<"$wli_out"; then
    have_cm=1
else
    have_cm=0
fi
printf '%s\n' "$wli_out" | grep -i -E "wp_color|wp_color_manager|wp_color_management" \
    || echo "wp_color_manager_v1 NOT advertised by the compositor"

case "$mode_sel" in
    auto)
        if ((have_cm)); then
            mode=source
        else
            mode=target
        fi
        ;;
    source)
        if ((! have_cm)); then
            die "--mode source needs wp_color_manager_v1, but the compositor does not advertise it"
        fi
        mode=source
        ;;
    target) mode=target ;;
    *) die "invalid --mode '$mode_sel'" ;;
esac
if ((have_cm)); then
    echo "have wp_color_manager_v1 -> hint mode=$mode"
else
    echo "NO wp_color_manager_v1: HDR/WCG passthrough cannot be negotiated."
    echo "Using hint mode=target (libplacebo tone-maps to SDR; honest fallback)."
fi

mpv_common=(
    --no-config --terminal=no
    --vo=gpu-next --gpu-context=wayland --gpu-api=auto
    --hwdec=no --no-audio --no-sub --osd-level=0
    --target-colorspace-hint=yes "--target-colorspace-hint-mode=$mode"
    --dither-depth=auto --hdr-compute-peak=auto
    --loop-file=inf
)
((use_fs)) && mpv_common+=(--fs)

say "planned playback"
echo "mpv: $(mpv --version 2>/dev/null | head -2 | tr '\n' ' ')"

idx=0
for f in "${clips[@]}"; do
    base=$(basename -- "$f" .mkv)
    echo "--- $f"
    printf '  mpv'; printf ' %q' "${mpv_common[@]}"; echo " $f"
    if ((dry)); then
        idx=$((idx + 1))
        continue
    fi

    log="$evid/${base}.log"
    props="$evid/${base}.props.json"
    sock="$XDG_RUNTIME_DIR/mpv-hdr30-$$-${idx}.sock"
    rm -f -- "$sock"
    cmdline=("${mpv_common[@]}" --input-ipc-server="$sock"
             --log-file="$log" --msg-level=all=v -- "$f")
    printf '%s' "mpv" > "$evid/${base}.cmd.txt"
    for a in "${cmdline[@]}"; do printf ' %q' "$a" >> "$evid/${base}.cmd.txt"; done
    echo >> "$evid/${base}.cmd.txt"

    # Snapshot niri output state while the window is actually mapped.
    (
        sleep "$delay"
        if [[ -n ${NIRI_SOCKET:-} ]]; then
            { echo "== niri during $base"; niri msg outputs; } \
                > "$evid/${base}.niri-during.txt" 2>&1 || true
        fi
    ) &
    snap_pid=$!

    if [[ -n ${MPV_WAYLAND_DEBUG:-} ]]; then
        WAYLAND_DEBUG=client mpv "${cmdline[@]}" \
            2> "$evid/${base}.wayland.log" &
    else
        mpv "${cmdline[@]}" 2> "$evid/${base}.stderr.log" &
    fi
    mpv_pid=$!

    probe_args=(--socket "$sock" --out "$props" --delay "$delay")
    if (( auto_exit > 0 )); then
        probe_args+=(--quit-at "$auto_exit")
    fi
    python3 "$here/mpv_hdr30_probe.py" "${probe_args[@]}" &
    probe_pid=$!

    mpv_rc=0
    wait "$mpv_pid" || mpv_rc=$?
    wait "$probe_pid" || true
    wait "$snap_pid" || true
    rm -f -- "$sock"
    echo "mpv exit=$mpv_rc"

    python3 - "$props" <<'PY' || true
import json, sys
try:
    d = json.load(open(sys.argv[1]))
except Exception as e:
    print(f"  props: unreadable ({e})")
    raise SystemExit(0)
if "error" in d:
    print("  probe error:", d["error"])
p = d.get("props", {})
for tag in ("video-params", "video-out-params"):
    v = p.get(tag)
    if isinstance(v, dict) and "__error__" not in v:
        keys = ("pixelformat", "w", "h", "colormatrix", "colorlevels",
                "primaries", "gamma", "sig-peak", "min-luma", "max-luma",
                "max-cll", "max-fall", "light")
        print(f"  {tag}: " + " ".join(f"{k}={v.get(k)}" for k in keys))
    else:
        print(f"  {tag}: {v}")
print("  vo=%s gpu-api=%s gpu-context=%s hwdec=%s" % (
    p.get("current-vo"), p.get("gpu-api"), p.get("gpu-context"),
    p.get("hwdec-current")))
print("  hint=%s mode=%s strict=%s target-prim=%s target-trc=%s target-peak=%s" % (
    p.get("target-colorspace-hint"), p.get("target-colorspace-hint-mode"),
    p.get("target-colorspace-hint-strict"), p.get("target-prim"),
    p.get("target-trc"), p.get("target-peak")))
print("  swapchain=%s" % (p.get("display-swapchain"),))
PY

    if [[ -f "$log" ]]; then
        grep -i -E 'colou?r|primar|transfer|hdr|tone|peak|max-cll|max-fall|image.description|swapchain|swap chain|wp_color|target|gpu-api|vulkan|opengl' \
            "$log" > "$evid/${base}.color-lines.txt" || true
        echo "  color log lines: $(wc -l < "$evid/${base}.color-lines.txt") (full log: $log)"
    else
        echo "  WARNING: mpv log not written"
    fi
    idx=$((idx + 1))
done

if ((! dry)); then
    if [[ -n ${NIRI_SOCKET:-} ]]; then
        niri msg outputs > "$evid/niri-outputs-after.txt" 2>&1 || true
    fi
    say "evidence directory"
    echo "$evid"
fi
