#!/usr/bin/env python3
"""Live dictation for Dictate.qml: transcribe phrase by phrase as you pause.

Reads 16 kHz mono s16 from parec (or --input WAV, for tests), cuts the stream
at pauses with an energy gate, sends each phrase to the local whisper-server,
and prints one line per result on stdout:

    T <text>    a transcribed phrase (also typed with wtype when --type)
    E <msg>     a phrase that failed; dictation carries on

SIGINT/SIGTERM stop the take: the phrase in progress is still transcribed,
then it exits 0. Stdlib only.
"""
import argparse
import array
import io
import json
import math
import re
import signal
import subprocess
import sys
import urllib.error
import urllib.request
import uuid
import wave

RATE = 16000
FRAME = RATE * 30 // 1000          # 30 ms of samples
FRAME_BYTES = FRAME * 2
PAUSE_FRAMES = 20                  # 600 ms of quiet ends a phrase
PREROLL_FRAMES = 10                # keep 300 ms before the first loud frame
MIN_SPEECH_FRAMES = 8              # under 240 ms of speech is a click, not a word
MAX_FRAMES = 20 * 1000 // 30       # force a cut at 20 s of unbroken speech
FLOOR_MIN = 120.0                  # RMS floor for a dead-quiet (or muted) mic
GATE = 3.0                         # loud = this many times the noise floor
CONTEXT_CHARS = 200                # previous text sent as whisper's prompt

stop = False


def on_signal(signum, frame):
    global stop
    stop = True
    if source is not None:
        source.terminate()


def rms(chunk):
    a = array.array("h", chunk)
    return math.sqrt(sum(s * s for s in a) / len(a)) if a else 0.0


def clean(text):
    # whisper tags non-speech ([BLANK_AUDIO], [Music]) and breaks per segment.
    return re.sub(r"\s+", " ", re.sub(r"\[[^\]]*\]|\([^)]*\)", " ", text)).strip()


def transcribe(server, pcm, prompt):
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm)
    b = uuid.uuid4().hex
    fields = [("response_format", "text"), ("temperature", "0")]
    if prompt:
        fields.append(("prompt", prompt))
    body = b"".join(
        f'--{b}\r\nContent-Disposition: form-data; name="{k}"\r\n\r\n{v}\r\n'.encode()
        for k, v in fields)
    body += (f'--{b}\r\nContent-Disposition: form-data; name="file"; filename="a.wav"\r\n'
             f"Content-Type: audio/wav\r\n\r\n").encode() + buf.getvalue() + f"\r\n--{b}--\r\n".encode()
    req = urllib.request.Request(server, data=body,
                                 headers={"Content-Type": f"multipart/form-data; boundary={b}"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return clean(r.read().decode("utf-8", "replace"))


def emit(kind, text):
    print(kind, text, flush=True)


def main():
    global source
    ap = argparse.ArgumentParser()
    ap.add_argument("--server", default="http://127.0.0.1:8178/inference")
    ap.add_argument("--type", action="store_true", help="type each phrase with wtype")
    ap.add_argument("--input", help="read this 16 kHz mono WAV instead of the mic")
    args = ap.parse_args()

    if args.input:
        w = wave.open(args.input, "rb")
        read = lambda: w.readframes(FRAME)
    else:
        source = subprocess.Popen(
            ["parec", "--format=s16le", f"--rate={RATE}", "--channels=1", "--latency-msec=30"],
            stdout=subprocess.PIPE)
        read = lambda: source.stdout.read(FRAME_BYTES)

    said = ""
    floor = None
    pre, seg = [], []
    speech = quiet = 0

    def flush():
        nonlocal said, seg, speech, quiet
        if speech >= MIN_SPEECH_FRAMES:
            # Keep a little of the trailing pause; whisper likes a soft ending.
            pcm = b"".join(seg[:len(seg) - max(0, quiet - 7)])
            try:
                text = transcribe(args.server, pcm, said[-CONTEXT_CHARS:])
            except (urllib.error.URLError, OSError) as e:
                emit("E", f"whisper: {getattr(e, 'reason', e)}")
                text = ""
            if text:
                out = (" " if said else "") + text
                said += out
                emit("T", text)
                if args.type:
                    subprocess.run(["wtype", "-"], input=out.encode(), check=False)
        seg, speech, quiet = [], 0, 0

    while True:
        chunk = read()
        if len(chunk) < FRAME_BYTES:
            break
        level = rms(chunk)
        if floor is None:
            floor = max(level, FLOOR_MIN)
        loud = level > max(floor, FLOOR_MIN) * GATE
        if seg:
            seg.append(chunk)
            if loud:
                speech += 1
                quiet = 0
            else:
                quiet += 1
            if quiet >= PAUSE_FRAMES or len(seg) >= MAX_FRAMES:
                flush()
        elif loud:
            seg = pre + [chunk]
            pre, speech, quiet = [], 1, 0
        else:
            # The floor learns only from quiet frames, so talking can't raise it.
            floor = 0.95 * floor + 0.05 * level
            pre = (pre + [chunk])[-PREROLL_FRAMES:]
        if stop:
            break

    # The take ended mid-phrase: that phrase still counts.
    if seg:
        flush()
    if source is not None:
        source.terminate()
        source.wait()


source = None
signal.signal(signal.SIGINT, on_signal)
signal.signal(signal.SIGTERM, on_signal)
if __name__ == "__main__":
    main()
