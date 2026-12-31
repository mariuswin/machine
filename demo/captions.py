"""The strip below a film of the series: what is said, and the keys pressed.

    python3 captions.py EVENTS SECONDS WIDTH HEIGHT STRIP VOICE PICTURES > FILM.ass

EVENTS has the lines `MILLISECONDS KIND TEXT` keyboard.py wrote (key, type,
say, speak, and end as the last one), SECONDS is the length of the recording, which
starts a little before the first of them. The strip is STRIP pixels high,
below a picture of WIDTH x HEIGHT. VOICE gets a line `MILLISECONDS FILE` for
each sentence, in the time of the film; PICTURES a line `FROM TO FILE` (seconds)
for each picture laid over it.
"""
import sys

NAMES = dict(left="←", right="→", up="↑", down="↓", enter="Enter", esc="Esc", space="Space", tab="Tab",
             backspace="Backspace", delete="Delete", home="Home", end="End", pageup="PageUp",
             pagedown="PageDown", ctrl="Ctrl", alt="Alt", shift="Shift", super="Super")
LONGEST = 2.2  # seconds a key stays


def name(chord):
    if chord == "+" or chord.endswith("++"):
        chord = chord[:-1] + "plus"
    return " + ".join(NAMES.get(k, k.upper() if len(k) == 1 else k.capitalize()) for k in chord.split("+"))


def clock(t):
    t = max(0, round(t * 100))
    return f"{t // 360000}:{t // 6000 % 60:02}:{t // 100 % 60:02}.{t % 100:02}"


events = []
for line in open(sys.argv[1], encoding="utf-8"):
    ms, kind, text = (line.rstrip("\n").split(" ", 2) + [""])[:3]
    events.append((int(ms) / 1000, kind, text))
seconds, width, height, strip = float(sys.argv[2]), *map(int, sys.argv[3:6])
late = seconds - events[-1][0] - 0.1
events = [(t + late, kind, text) for t, kind, text in events]
with open(sys.argv[6], "w", encoding="utf-8") as f:
    for t, kind, text in events:
        if kind == "speak":
            print(round(t * 1000), text, file=f)

shown = [e for e in events if e[1] in ("show", "hide")]
with open(sys.argv[7], "w", encoding="utf-8") as f:
    for (a, kind, text), (b, _, _) in zip(shown, shown[1:]):
        if kind == "show":
            print(f"{a:.3f} {b:.3f} {text}", file=f)

says = [(t, text) for t, kind, text in events if kind in ("say", "end")]
keys = []  # (from, last pressed, text, times)
for t, kind, text in events:
    if kind not in ("key", "type"):
        continue
    text = name(text) if kind == "key" else f"“{text}”"
    if keys and keys[-1][2] == text and kind == "key" and t - keys[-1][1] < 0.6:
        keys[-1] = (keys[-1][0], t, text, keys[-1][3] + 1)
    else:
        keys.append((t, t, text, 1))

print(f"""[Script Info]
ScriptType: v4.00+
PlayResX: {width}
PlayResY: {height + strip}
WrapStyle: 0

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, OutlineColour, BackColour, Bold, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV
Style: Say,Libertinus Serif,{strip * 0.30:.0f},&H002A2F33,&H00000000,&H00000000,0,1,0,0,4,0,0,0
Style: Key,DejaVu Sans Mono,{strip * 0.24:.0f},&H00E9F3F7,&H00403A34,&H00403A34,0,3,{strip * 0.09:.0f},0,6,0,0,0

[Events]
Format: Layer, Start, End, Style, MarginL, MarginR, MarginV, Text""")


def show(a, b, style, x, text):
    text = text.replace("{", "(").replace("}", ")").replace("|", "\\N")
    print(f"Dialogue: 0,{clock(a)},{clock(b)},{style},0,0,0,{{\\pos({x},{height + strip // 2})}}{text}")


edge = round(width * 0.03)
for (t, text), (after, _) in zip(says, says[1:]):
    if text:
        show(t, after, "Say", edge, text)
for i, (t, last, text, times) in enumerate(keys):
    until = min(last + LONGEST, keys[i + 1][0] if i + 1 < len(keys) else seconds)
    show(t, until, "Key", width - edge, text + (f"  ×{times}" if times > 1 else ""))
