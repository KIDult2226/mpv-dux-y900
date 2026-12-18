#!/usr/bin/env python3
"""Sample mpv client colour-management properties over JSON IPC.

Connects to mpv's --input-ipc-server socket, waits until playback has
produced output parameters, queries the source/output video parameters
and VO/colour options, writes one JSON file, and optionally asks mpv to
quit at a given time.

Stdlib only.  Never touches the compositor or the screen.
"""
import argparse
import json
import socket
import time

PROPS = [
    "mpv-version", "ffmpeg-version",
    "current-vo", "gpu-api", "gpu-context", "hwdec-current",
    "vo-configured", "video-format", "video-codec",
    "video-params", "video-out-params",
    "display-swapchain", "display-fps", "estimated-vf-fps",
    "display-width", "display-height", "display-hidpi-scale",
    "osd-dimensions", "window-size", "fullscreen", "fs",
    "current-window-scale",
    "target-colorspace-hint", "target-colorspace-hint-mode",
    "target-colorspace-hint-strict",
    "target-prim", "target-trc", "target-peak", "target-contrast",
    "target-gamut", "dither-depth", "hdr-compute-peak", "gamma-auto",
    "filename", "duration", "time-pos", "video-sync", "pause",
]


class Client:
    def __init__(self, path, timeout=15.0):
        deadline = time.monotonic() + timeout
        while True:
            try:
                self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                self.sock.connect(path)
                break
            except OSError:
                self.sock.close()
                if time.monotonic() >= deadline:
                    raise
                time.sleep(0.1)
        self.buf = b""
        self.rid = 0

    def _send(self, payload):
        self.sock.sendall(json.dumps(payload).encode() + b"\n")

    def get(self, prop):
        self.rid += 1
        rid = self.rid
        self._send({"command": ["get_property", prop], "request_id": rid})
        while True:
            while b"\n" not in self.buf:
                chunk = self.sock.recv(65536)
                if not chunk:
                    raise EOFError("mpv closed the IPC socket")
                self.buf += chunk
            line, self.buf = self.buf.split(b"\n", 1)
            if not line.strip():
                continue
            msg = json.loads(line)
            if msg.get("request_id") != rid:
                continue
            if msg.get("error") == "success":
                return msg.get("data")
            return {"__error__": msg.get("error")}

    def quit(self):
        self._send({"command": ["quit"]})


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--socket", required=True, help="mpv IPC socket")
    ap.add_argument("--out", required=True, help="output JSON path")
    ap.add_argument("--delay", type=float, default=2.5,
                    help="minimum seconds before sampling")
    ap.add_argument("--quit-at", type=float, default=0.0,
                    help="if >0, ask mpv to quit at this elapsed time "
                         "(seconds since probe start; clamped after sample)")
    args = ap.parse_args()

    t0 = time.monotonic()
    result = {
        "schema": 1,
        "socket": args.socket,
        "delay": args.delay,
        "quit_at": args.quit_at,
        "props": {},
    }
    try:
        cli = Client(args.socket)
        while time.monotonic() - t0 < args.delay:
            time.sleep(0.05)
        # Wait briefly until video-out-params is populated (startup).
        props = {}
        for _ in range(40):
            props = {p: cli.get(p) for p in PROPS}
            vop = props.get("video-out-params")
            if isinstance(vop, dict) and vop.get("primaries") not in (
                    None, "", "unknown"):
                break
            if time.monotonic() - t0 > args.delay + 10.0:
                break
            time.sleep(0.25)
        result["sampled_elapsed_s"] = round(time.monotonic() - t0, 3)
        result["props"] = props

        if args.quit_at > 0:
            target = max(args.quit_at, time.monotonic() - t0 + 0.2)
            while time.monotonic() - t0 < target:
                time.sleep(0.05)
            try:
                cli.quit()
                result["quit_sent"] = True
            except OSError:
                result["quit_sent"] = False
    except Exception as exc:  # keep partial evidence on early exit
        result["error"] = f"{type(exc).__name__}: {exc}"

    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(result, f, indent=2, ensure_ascii=False)
        f.write("\n")
    return 0 if "error" not in result else 1


if __name__ == "__main__":
    raise SystemExit(main())
