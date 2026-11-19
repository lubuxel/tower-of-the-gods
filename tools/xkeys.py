#!/usr/bin/env python3
"""Dev helper for tests/repro_new_run.tscn: sends REAL X11 key events
(XTest via XWayland, so they go through ibus like a real keyboard)."""
import ctypes, os, time
ROOT = os.path.join(os.path.dirname(__file__), "..", "build", "repro")
x11 = ctypes.CDLL("libX11.so.6"); xt = ctypes.CDLL("libXtst.so.6")
x11.XOpenDisplay.restype = ctypes.c_void_p
x11.XStringToKeysym.restype = ctypes.c_ulong
x11.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
xt.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
x11.XFlush.argtypes = [ctypes.c_void_p]
dpy = x11.XOpenDisplay(None)

def key(name, hold=0.04):
    kc = x11.XKeysymToKeycode(dpy, x11.XStringToKeysym(name.encode()))
    xt.XTestFakeKeyEvent(dpy, kc, 1, 0); x11.XFlush(dpy); time.sleep(hold)
    xt.XTestFakeKeyEvent(dpy, kc, 0, 0); x11.XFlush(dpy); time.sleep(0.05)

def wait(step):
    p = os.path.join(ROOT, step)
    for _ in range(600):
        if os.path.exists(p): return True
        time.sleep(0.1)
    raise SystemExit("timeout waiting for " + step)

def done(step):
    open(os.path.join(ROOT, step + "_done"), "w").write("ok")

wait("type"); time.sleep(0.3)
for ch in os.environ.get("XKEYS_TYPE", "toan").split(","): key(ch)
done("type")
wait("move"); time.sleep(0.3)
key("d", hold=1.0)
done("move")
print("keys sent")
