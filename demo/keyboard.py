"""Types on a virtual keyboard with a real US layout, so programs see the
same key codes as from a keyboard (wtype makes up its own).

    python3 keyboard.py STEP...

With $EVENTS, a file, it writes there what is pressed and said, and when
since $T0 (captions.py makes the strip from it).

ctrl+shift+p   a key, with modifiers    3*down      a key three times
type:some text letter by letter         sleep:1.5   seconds
say:some text  a caption for the strip below the film (| breaks the line)
speak:a text   the voice says it (made before by voice.py)
said           wait until it has; say: and speak: wait for it, too
wait:FILE      until the file is there
show:FILE      a picture over the film, until hide
mark:NAME      print NAME and the milliseconds since $T0
hold           stay plugged in and type nothing. A seat whose last keyboard goes
               is set up again, and loses keys: a scene keeps one plugged in.
"""
import os
import subprocess
import sys
import time

import voice
from proto.virtual_keyboard_unstable_v1 import ZwpVirtualKeyboardManagerV1
from proto.wayland import WlSeat
from pywayland.client import Display

# Linux key codes.
KEYS = dict(esc=1, backspace=14, tab=15, enter=28, space=57, f1=59, f2=60, f3=61, f6=64, f12=88, home=102, up=103,
            pageup=104, left=105, right=106, end=107, down=108, pagedown=109, delete=111)
for row, first in (("1234567890-=", 2), ("qwertyuiop[]", 16), ("asdfghjkl;'`", 30),
                   ("\\zxcvbnm,./", 43)):
    KEYS.update((c, first + i) for i, c in enumerate(row))
SHIFTED = dict(zip('!@#$%^&*()_+{}:"~|<>?', "1234567890-=[];'`\\,./"))
MODIFIERS = dict(shift=(42, 1), ctrl=(29, 4), alt=(56, 8), super=(125, 64))

display = Display()
display.connect()
registry = display.get_registry()
found = {}


def announce(reg, name, interface, version):
    for cls in (ZwpVirtualKeyboardManagerV1, WlSeat):
        if interface == cls.name:
            found[cls] = reg.bind(name, cls, 1)


registry.dispatcher["global"] = announce
display.dispatch(block=True)
display.roundtrip()
keyboard = found[ZwpVirtualKeyboardManagerV1].create_virtual_keyboard(found[WlSeat])
keymap = open(os.environ["DEMO_KEYMAP"], "rb").read() + b"\0"
fd = os.memfd_create("keymap")
os.write(fd, keymap)
keyboard.keymap(1, fd, len(keymap))
display.roundtrip()
time.sleep(0.15)
start = time.monotonic()


def now():
    return int((time.monotonic() - start) * 1000)


def press(key, mods=()):
    held = 0
    for m in mods:
        keyboard.key(now(), MODIFIERS[m][0], 1)
        held |= MODIFIERS[m][1]
    keyboard.modifiers(held, 0, 0, 0)
    keyboard.key(now(), KEYS[key], 1)
    display.roundtrip()
    time.sleep(0.012)
    keyboard.key(now(), KEYS[key], 0)
    for m in mods:
        keyboard.key(now(), MODIFIERS[m][0], 0)
    keyboard.modifiers(0, 0, 0, 0)
    display.roundtrip()
    time.sleep(0.012)


def write(text):
    for c in text:
        if c == " ":
            press("space")
        elif c in SHIFTED:
            press(SHIFTED[c], ["shift"])
        else:
            press(c.lower(), ["shift"] if c.isupper() else [])
        time.sleep(0.035)


def event(kind, text=""):
    if "EVENTS" in os.environ:
        with open(os.environ["EVENTS"], "a", encoding="utf-8") as f:
            print(int(time.time() * 1000) - int(os.environ["T0"]), kind, text, file=f)


PAUSE = 0.35  # between two sentences
length = {}
for step in sys.argv[1:]:
    if step.startswith("speak:"):
        file = voice.path(step[6:])
        if not os.path.exists(file):
            sys.exit(f"no voice yet for “{step[6:]}”: see voice.py")
        length[step] = float(subprocess.check_output(
            ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", file]))
over = 0  # when the voice has finished


def said():
    time.sleep(max(0, over - time.monotonic()))


for step in sys.argv[1:]:
    if step == "hold":
        while display.dispatch(block=True) != -1:
            pass
        break
    if step == "said":
        said()
        continue
    if step == "hide":
        event("hide")
        continue
    kind, _, rest = step.partition(":")
    if rest and kind == "mark":
        if rest == "end":
            event("end")
        print(rest, int(time.time() * 1000) - int(os.environ["T0"]), flush=True)
    elif rest and kind == "sleep":
        time.sleep(float(rest))
    elif rest and kind == "type":
        event("type", rest)
        write(rest)
    elif kind == "speak":
        said()
        event("speak", voice.path(rest))
        over = time.monotonic() + length[step] + PAUSE
    elif kind == "wait":
        for _ in range(200):
            if os.path.exists(rest):
                break
            time.sleep(0.1)
    elif kind == "show":
        event("show", rest)
    elif kind == "say":
        said()
        event("say", rest)
    else:
        times, star, keys = step.partition("*")
        times, keys = (int(times), keys) if star and times.isdigit() else (1, step)
        *mods, key = keys.split("+")
        for _ in range(times):
            event("key", keys)
            press(key, mods)
            time.sleep(0.25 if "EVENTS" in os.environ else 0.1)
time.sleep(0.15)
sys.stdout.flush()
os._exit(0)  # pywayland's own clean-up can crash
