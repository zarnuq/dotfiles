#!/usr/bin/env python3
"""Capture one agent-desk window as a PPM, for the bar's hover preview.

    agent-window.py RUNTIME WINDOW_ID OUT.ppm

Reads the window straight from the session's compositor (ext-image-copy-capture
on its toplevel), so it works on a covered window or another desktop without
switching there, and never queues behind the agent in the supervisor.
Not `grim -T`: 1.5.0 rounds a 24-bit row up to 4 bytes, which wlroots refuses
("Invalid stride") for most widths not divisible by 4.
"""
import json
import mmap
import os
import socket
import struct
import sys

LIST = "ext_foreign_toplevel_list_v1"
SOURCE = "ext_foreign_toplevel_image_capture_source_manager_v1"
COPY = "ext_image_copy_capture_manager_v1"
# wl_shm format -> bytes per pixel, offsets of R, G, B in memory
FORMATS = {0: (4, 2, 1, 0), 1: (4, 2, 1, 0)}
FORMATS |= {int.from_bytes(k, "little"): v for k, v in {
    b"XB24": (4, 0, 1, 2), b"AB24": (4, 0, 1, 2), b"BG24": (3, 0, 1, 2), b"RG24": (3, 2, 1, 0)}.items()}


class Wayland:
    def __init__(self, path):
        self.sock = socket.socket(socket.AF_UNIX)
        self.sock.settimeout(3)
        self.sock.connect(path)
        self.buf = b""
        self.last = 1

    def new(self):
        self.last += 1
        return self.last

    def send(self, obj, op, *args, fd=None):
        body = b""
        for a in args:
            if isinstance(a, str):
                raw = a.encode() + b"\0"
                body += struct.pack("<I", len(raw)) + raw + b"\0" * (-len(raw) % 4)
            else:
                body += struct.pack("<I", a)
        msg = struct.pack("<II", obj, (8 + len(body)) << 16 | op) + body
        if fd is None:
            self.sock.sendall(msg)
        else:
            socket.send_fds(self.sock, [msg], [fd])

    def event(self):
        while True:
            if len(self.buf) >= 8:
                obj, word = struct.unpack_from("<II", self.buf)
                if len(self.buf) >= word >> 16:
                    body, self.buf = self.buf[8:word >> 16], self.buf[word >> 16:]
                    if obj == 1 and word & 0xffff == 0:
                        sys.exit("compositor: " + text(body[8:]))
                    return obj, word & 0xffff, body
            data = self.sock.recv(65536)
            if not data:
                sys.exit("compositor closed the connection")
            self.buf += data

    def roundtrip(self):
        """Every event up to now."""
        done = self.new()
        self.send(1, 0, done)
        while (e := self.event())[0] != done:
            yield e


def text(body):
    return body[4:3 + struct.unpack_from("<I", body)[0]].decode(errors="replace")


def ints(body):
    return struct.unpack(f"<{len(body) // 4}I", body)


def pick(tops, windows, win):
    """The toplevel handle of `win`. Both lists are in creation order, so among
    windows that look alike it is the one with the same rank."""
    for keys in (("appId", "title"), ("appId",)):  # a title can change in between
        def same(w):
            return all((w.get(k) or "") == (win.get(k) or "") for k in keys)
        ids = sorted(w["id"] for w in windows if same(w))
        handles = [h for h, t in tops.items() if same(t)]
        if len(ids) == len(handles):
            return handles[ids.index(win["id"])]
    sys.exit("window not found")


def offset(extra, light):
    """Where the window starts in a capture `extra` px larger than it. Popups and
    shadows outside the window are part of the capture (Firefox keeps a stray
    surface 300 px up and left) on black, so: the placement holding the most light."""
    return max((0, extra // 2, extra), key=light) if extra > 0 else 0


def main():
    runtime, wid, out = sys.argv[1], int(sys.argv[2]), sys.argv[3]
    with open(f"{runtime}/status.json") as f:
        windows = json.load(f)["windows"]
    with open(f"{runtime}/environment.json") as f:
        env = json.load(f)
    win = next((w for w in windows if w["id"] == wid), None) or sys.exit("window is gone")

    wl = Wayland(os.path.join(env["XDG_RUNTIME_DIR"], env["WAYLAND_DISPLAY"]))
    registry = wl.new()
    wl.send(1, 1, registry)
    names = {text(b[4:]): ints(b[:4])[0] for o, op, b in wl.roundtrip() if o == registry and op == 0}
    bound = {}
    for name in ("wl_shm", SOURCE, COPY, LIST):
        if name not in names:
            sys.exit(f"compositor has no {name}")
        bound[name] = wl.new()
        wl.send(registry, 0, names[name], name, 1, bound[name])
    tops = {}
    for obj, op, body in wl.roundtrip():
        if obj == bound[LIST] and op == 0:
            tops[ints(body)[0]] = {}
        elif obj in tops and op in (2, 3):
            tops[obj][{2: "title", 3: "appId"}[op]] = text(body)

    source, session = wl.new(), wl.new()
    wl.send(bound[SOURCE], 0, source, pick(tops, windows, win))
    wl.send(bound[COPY], 0, session, source, 0)
    width = height = 0
    fmt = None
    while True:
        obj, op, body = wl.event()
        if obj != session:
            continue
        if op == 0:
            width, height = ints(body)
        elif op == 1 and fmt is None and ints(body)[0] in FORMATS:
            fmt = ints(body)[0]
        elif op == 4:
            break
        elif op == 5:
            sys.exit("capture stopped")
    if fmt is None or not width or not height:
        sys.exit("nothing to capture")

    bpp, *rgb = FORMATS[fmt]
    stride = -(-width * bpp // 12) * 12  # whole pixels and whole words
    fd = os.memfd_create("agent-window")
    os.ftruncate(fd, stride * height)
    pool, buffer, frame = wl.new(), wl.new(), wl.new()
    wl.send(bound["wl_shm"], 0, pool, stride * height, fd=fd)
    wl.send(pool, 0, buffer, 0, width, height, stride, fmt)
    wl.send(session, 0, frame)
    wl.send(frame, 1, buffer)
    wl.send(frame, 2, 0, 0, width, height)
    wl.send(frame, 3)
    while True:
        obj, op, _ = wl.event()
        if obj == frame and op == 3:
            break
        if obj == frame and op == 4:
            sys.exit("capture failed")

    data = mmap.mmap(fd, stride * height)
    w, h = min(width, win["width"]), min(height, win["height"])
    rows = range(0, height, 8)
    x = offset(width - w, lambda x: sum(sum(data[y * stride + x * bpp:y * stride + (x + w) * bpp:bpp]) for y in rows))
    y = offset(height - h, lambda y: sum(sum(data[r * stride:r * stride + width * bpp:bpp]) for r in range(y, y + h, 4)))
    pixels = b"".join(data[r * stride + x * bpp:r * stride + (x + w) * bpp] for r in range(y, y + h))
    if (bpp, rgb) != (3, [0, 1, 2]):
        packed = bytearray(w * h * 3)
        for i, c in enumerate(rgb):
            packed[i::3] = pixels[c::bpp]
        pixels = packed
    with open(out, "wb", opener=lambda p, f: os.open(p, f, 0o600)) as f:
        f.write(b"P6 %d %d 255\n" % (w, h))
        f.write(pixels)


if __name__ == "__main__":
    main()
