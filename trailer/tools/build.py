"""Builds the Rata Glotona trailer (v4: launch-trailer grammar, six worlds, six bosses) for both projects from one bar-locked timeline:
music bed, effects bed, and every HyperFrames scene for 16:9 (./) and 9:16 (./vertical).

Run: python3 tools/build.py   (then `npx hyperframes check`, render, and tools/finish.py)
"""
import json, os, wave
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GODOT = os.path.join(ROOT, "..", "godot", "assets")
SR = 48000

# ---------------------------------------------------------------- the clock (bars of the game's own music)
TB = 60 / 90; TBAR = 4 * TB        # title theme
KB = 60 / 118; KBAR = 4 * KB       # kitchen theme
BB = 60 / 144; BBAR = 4 * BB       # boss theme
T_TITLE = 3 * TBAR                 # 8.000  main title lands
K0 = 4 * TBAR                      # 10.667 montage starts
VERBS = [("COME", "bite", 0.3, "k"), ("ESCÓNDETE", "tension", 0.5, "r"), ("PISA", "stomp", 0.1, "k"),
         ("TREPA", "climb", 0.2, "r"), ("ROMPE", "crate", 0.1, "k"), ("ABRE PUERTAS", "gate", 0.1, "r")]
STREAK = K0 + 6 * KBAR
WORLDS = K0 + 7 * KBAR
B0 = K0 + 10 * KBAR                # 31.006 boss theme
BCLIPS = B0 + 3 * BBAR             # after the rule card and the roster: three new bosses at work
BKO = B0 + 7 * BBAR                # 42.673 El Gato goes down on a downbeat
C0 = B0 + 8 * BBAR                 # 44.339 title theme again
FEAT = C0 + TBAR
END = C0 + 2 * TBAR
TOTAL = C0 + 4 * TBAR              # 55.006
WB = 2 * KB                        # each world gets half a bar
WORLD_LIST = [("LA COCINA", "wcocina"), ("EL ALMACÉN", "walmacen"), ("EL CALLEJÓN", "wcallejon"),
              ("EL MERCADO", "wmercado"), ("LAS ALCANTARILLAS", "walcant"), ("LA AZOTEA", "wazotea")]
BOSSES = [("CHEF GRASIENTO", "boss0", 73, 64), ("EL ENCARGADO", "boss1", 73, 64), ("DON GRASA", "boss2", 75, 67),
          ("LA FRUTERA", "boss3", 73, 64), ("LA EXTERMINADORA", "boss4", 73, 64), ("EL GATO", "boss5", 80, 52)]
# the three new bosses at work: (name, level, clip, media start, start, end); El Gato's K.O. lands on BKO
BOSS_CLIPS = [("LA FRUTERA", 20, "bfrutera", 0.45, BCLIPS, BCLIPS + BBAR), ("LA EXTERMINADORA", 25, "bexterm", 0.7, BCLIPS + BBAR, BCLIPS + 2 * BBAR),
              ("EL GATO", 30, "bgato", 0.05, BCLIPS + 2 * BBAR, C0)]


def r3(x):
    return round(x, 3)


# ---------------------------------------------------------------- audio
def load(path):
    w = wave.open(path); sr = w.getframerate(); ch = w.getnchannels(); sw = w.getsampwidth(); raw = w.readframes(w.getnframes()); w.close()
    a = np.frombuffer(raw, dtype={2: np.int16, 4: np.int32}[sw]).astype(np.float64) / (32768.0 if sw == 2 else 2147483648.0)
    a = a.reshape(-1, ch).mean(axis=1)
    if sr != SR:
        a = np.interp(np.arange(int(len(a) * SR / sr)) * sr / SR, np.arange(len(a)), a)
    return a


def place(bed, clip, t, gain=1.0):
    i = int(round(t * SR)); j = min(len(bed), i + len(clip))
    if j > i:
        bed[i:j] += clip[: j - i] * gain


def save(path, a):
    a = np.clip(a, -1, 1)
    st = np.repeat((a * 32767).astype(np.int16)[:, None], 2, axis=1)
    w = wave.open(path, "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(st.tobytes()); w.close()


def music_bed():
    m = os.path.join(GODOT, "music")
    st = {n: load(os.path.join(m, n + ".wav")) for n in ["title_base", "title_top", "cocina_base", "cocina_top", "boss_base", "boss_top"]}
    bed = np.zeros(int(TOTAL * SR) + SR)
    seg = lambda a, t0, t1: a[int(t0 * SR): int(t1 * SR)]
    place(bed, seg(st["title_base"], 0, 4 * TBAR), 0, 0.9)                     # cold open: the base alone
    place(bed, seg(st["title_top"], 3 * TBAR, 4 * TBAR), T_TITLE, 1.0)          # the melody arrives with the title
    kit = st["cocina_base"] + st["cocina_top"]
    kit = np.concatenate([kit, kit])
    place(bed, seg(kit, 0, 10 * KBAR), K0)
    boss = st["boss_base"] + st["boss_top"]
    place(bed, seg(boss, 0, 8 * BBAR), B0)
    place(bed, seg(st["title_base"] + st["title_top"], 0, 4 * TBAR), C0)
    n0, n1 = int((TOTAL - 1.8) * SR), int(TOTAL * SR)
    bed[n0:n1] *= np.linspace(1, 0, n1 - n0); bed[n1:] = 0
    bed = bed[: int(TOTAL * SR)]
    save(os.path.join(ROOT, "assets", "music_bed.wav"), bed / max(1e-6, np.abs(bed).max()) * 0.85)


def riser(dur=1.15):
    n = int(dur * SR); t = np.arange(n) / SR
    rng = np.random.default_rng(7)
    noise = rng.standard_normal(n)
    # a band of noise that sweeps up and swells into the hit (simple one-pole filters, cutoff rising)
    out = np.zeros(n); lp = 0.0; hp = 0.0
    for i in range(n):
        fc = 300 + 5000 * (i / n) ** 2; a = 1 - np.exp(-2 * np.pi * fc / SR)
        lp += a * (noise[i] - lp); hp = lp - 0.5 * hp
        out[i] = hp
    tone = np.sin(2 * np.pi * np.cumsum(120 + 900 * (t / dur) ** 2) / SR) * 0.4
    env = (t / dur) ** 2.2
    return (out * 0.6 + tone) * env


def sfx_bed():
    s = lambda n: load(os.path.join(GODOT, "sfx", n + ".wav"))
    tick, slam, crash, stomp, whoosh, combo, roar, ui, dash = (s(n) for n in ["tick", "slam", "crash", "stomp", "whoosh", "combo", "roar", "ui", "dash"])
    bed = np.zeros(int(TOTAL * SR) + SR)
    f = 1 / 30
    for txt, t0, dt in [("La hamburguesería cierra.", 1.1, 0.035), ("Pero alguien", 5.5, 0.04), ("sigue con hambre.", 6.25, 0.04)]:
        for i, ch in enumerate(txt):
            if ch != " ":
                place(bed, tick, t0 + i * dt + f, 0.35 + 0.1 * (i % 3))
    place(bed, riser(), T_TITLE - 1.15, 0.5)
    place(bed, slam, T_TITLE + f, 1.0); place(bed, crash, T_TITLE + f, 0.6)
    hits = [stomp, slam]
    for i in range(6):
        place(bed, hits[i % 2], K0 + i * KBAR + f, 0.7)
        place(bed, [whoosh, dash][i % 2], K0 + i * KBAR + KB - 0.06, 0.35)
    for k in range(4):
        place(bed, combo, STREAK + k * KB + f, 0.6)
    for k in range(len(WORLD_LIST)):
        place(bed, [whoosh, dash][k % 2], WORLDS + k * WB - 0.05, 0.4)
    place(bed, roar, B0 + f, 0.6); place(bed, stomp, B0 + BB + f, 0.6)
    for k in range(len(BOSSES)):
        place(bed, slam, B0 + BBAR + k * BB + f, 0.65)
    place(bed, crash, B0 + BBAR + 5 * BB + f, 0.5)
    for k in range(3):
        place(bed, [whoosh, dash, whoosh][k], BCLIPS + k * BBAR - 0.05, 0.45)
    place(bed, whoosh, C0 - 0.05, 0.5)
    place(bed, stomp, FEAT + f, 0.7); place(bed, stomp, FEAT + 2 * TB + f, 0.7)
    place(bed, slam, END + 0.5 + f, 0.9); place(bed, ui, END + 1.3 + f, 0.8)
    bed = bed[: int(TOTAL * SR)]
    save(os.path.join(ROOT, "assets", "sfx_bed.wav"), bed / max(1e-6, np.abs(bed).max()) * 0.85)


# ---------------------------------------------------------------- compositions
FONT = '@font-face { font-family: "Pixelify Sans"; src: url("assets/fonts/PixelifySans.ttf"); font-weight: 400 700; }'
INK, SHADOW, RED, BLACK = "#efe2c0", "#120f0b", "#c4483e", "#0b0907"


def fit(text, maxw, maxsize):
    return int(min(maxsize, maxw / (len(text) * 0.7)))  # Pixelify Sans bold caps run about 0.7 em wide


class Fmt:
    def __init__(self, vertical):
        self.v = vertical
        self.W, self.H = (1080, 1920) if vertical else (1920, 1080)
        self.p = "v-" if vertical else ""
        self.maxw = 740 if vertical else 1600  # vertical: inside TikTok's side margins and Shorts' rail
        self.mid = 600 if vertical else 540        # vertical: above TikTok's right-hand rail, inside the 168-1330 band
        self.game_top = 210 if vertical else 0      # where the gameplay square sits


def scene(F, name, dur, body, css, tl):
    id_ = F.p + name
    return f'''<template>
  <style>
    {FONT}
    #root {{ position: absolute; inset: 0; }}
    .card {{ position: absolute; inset: 0; background-image: repeating-linear-gradient(0deg, rgba(0,0,0,0.16) 0 4px, transparent 4px 8px); }}
    .k {{ background-color: {BLACK}; }}
    .r {{ background-color: {RED}; }}
    .line {{ position: absolute; left: 0; width: 100%; text-align: center; }}
    .t {{ display: inline-block; padding: 0 12px 12px 0; font-family: "Pixelify Sans"; font-weight: 700; line-height: 1; letter-spacing: 0.02em; color: {INK}; white-space: nowrap; }}
    .r .t {{ text-shadow: 8px 8px 0 #5a1a16; }}
    .k .t, .ov .t {{ text-shadow: 8px 8px 0 {SHADOW}; }}
    {css}
  </style>
  <div id="root" data-composition-id="{id_}" data-width="{F.W}" data-height="{F.H}">
{body}
  </div>
  <script>
    (() => {{
      const tl = gsap.timeline({{ paused: true }});
{tl}
      window.__timelines["{id_}"] = tl;
    }})();
  </script>
</template>
'''


def stamp(sel, t, s0=1.3):
    return f'      tl.fromTo("{sel}", {{ scale: {s0} }}, {{ scale: 1, duration: 0.1, ease: "steps(3)" }}, {r3(t)});'


def push(sel, t, dur, s1=1.06):
    """A slow push-in across a held card, so a title hold is never a still frame."""
    return f'      tl.fromTo("{sel}", {{ scale: 1 }}, {{ scale: {s1}, duration: {r3(dur)}, ease: "none" }}, {r3(t)});'


def typed(sel, t, n, dt):
    return f'      tl.fromTo("{sel}", {{ clipPath: "inset(0 100% 0 0)" }}, {{ clipPath: "inset(0 0% 0 0)", duration: {r3(n * dt)}, ease: "steps({n})" }}, {r3(t)});'


def plate(F, id_, t, dur, name, sub, top):
    """A world or boss name plate: the name big, a short tag under it in the game's pale gold."""
    P = F.p
    nsz = fit(name, F.maxw, 110 if F.v else 130)
    ssz = 38 if F.v else 46
    al = "left: 0; width: 100%; text-align: center;" if F.v else "left: 160px;"
    return f'''    <div id="{P}{id_}" class="clip ov" data-start="{r3(t)}" data-duration="{r3(dur)}" style="position: absolute; top: {top}px; {al}">
      <div><span id="{P}{id_}n" class="t" style="font-size: {nsz}px">{name}</span></div>
      <div style="margin-top: 14px"><span id="{P}{id_}s" class="t" style="font-size: {ssz}px; color: #d8c49a">{sub}</span></div>
    </div>'''


def build(F):
    P, W, H = F.p, F.W, F.H
    out = {}
    # 1. cold open: black card typed, then words over the darkened kitchen
    big = 200 if F.v else 220
    l2 = 56 if F.v else 64
    ov = 76 if F.v else 96
    ovtop = 330 if F.v else 300
    out["intro"] = (0, 8.0, scene(F, "intro", 8.0, f'''
    <div id="{P}i-card" class="clip card k" data-start="0" data-duration="{r3(TBAR)}">
      <div class="line" style="top: {F.mid - big}px"><span id="{P}i-time" class="t" style="font-size: {big}px">23<span id="{P}i-colon">:</span>59</span></div>
      <div class="line" style="top: {F.mid + 40}px"><span id="{P}i-close" class="t" style="font-size: {l2}px">La hamburguesería cierra.</span></div>
    </div>
    <div id="{P}i-ov1" class="clip ov line" data-start="5.5" data-duration="{r3(8.0 - 5.5)}" style="top: {ovtop}px"><span id="{P}i-ov1t" class="t" style="font-size: {ov}px">Pero alguien</span></div>
    <div id="{P}i-ov2" class="clip ov line" data-start="6.25" data-duration="{r3(8.0 - 6.25)}" style="top: {ovtop + ov + 24}px"><span id="{P}i-ov2t" class="t" style="font-size: {ov}px">sigue con hambre.</span></div>''', "",
        "\n".join([push(f"#{P}i-card .line", 0, TBAR, 1.08), f'      tl.set("#{P}i-colon", {{ opacity: 1 }}, 0); tl.set("#{P}i-colon", {{ opacity: 0 }}, {r3(TB)}); tl.set("#{P}i-colon", {{ opacity: 1 }}, {r3(2 * TB)}); tl.set("#{P}i-colon", {{ opacity: 0 }}, {r3(3 * TB)});', typed(f"#{P}i-close", 1.1, 25, 0.035), typed(f"#{P}i-ov1t", 5.5, 12, 0.04), typed(f"#{P}i-ov2t", 6.25, 17, 0.04)])))
    # 2. main title: the stacked burger and the name, on the hit
    S = 264 if F.v else 300
    tsize = fit("GLOTONA", 540, 190) if F.v else fit("RATA GLOTONA", F.maxw, 210)
    title_html = (f'RATA<br><em style="font-style: normal; color: {RED}">GLOTONA</em>' if F.v else f'RATA <em style="font-style: normal; color: {RED}">GLOTONA</em>')
    btop = F.mid - S - 60
    out["maintitle"] = (T_TITLE, TBAR, scene(F, "maintitle", TBAR, f'''
    <div id="{P}mt-card" class="clip card k" data-start="0" data-duration="{r3(TBAR)}">
      <div id="{P}mt-shk" style="position: absolute; inset: 0">
      <div id="{P}mt-bw" style="position: absolute; left: {(W - S) // 2}px; top: {btop}px; width: {S}px; height: {S}px"><div id="{P}mt-b" style="width: {S}px; height: {S}px; background: url('assets/sprites/bstack.png') 0 0 / {S * 16}px {S}px no-repeat; image-rendering: pixelated"></div></div>
      <div class="line" style="top: {F.mid + 10}px"><span id="{P}mt-t" class="t" style="font-size: {tsize}px; line-height: 1.05">{title_html}</span></div>
      </div>
      <div id="{P}mt-flash" style="position: absolute; inset: 0; background: {RED}"></div>
    </div>''', "",
        "\n".join([push(f"#{P}mt-shk", 0.27, TBAR - 0.27), stamp(f"#{P}mt-t", 0, 1.5), stamp(f"#{P}mt-bw", 0, 1.4),
                   "\n".join(f'      tl.set("#{P}mt-shk", {{ x: {x}, y: {y} }}, {r3(i / 30)});' for i, (x, y) in enumerate([(14, -10), (-12, 8), (10, -6), (-8, 6), (5, -3), (-3, 2), (1, -1), (0, 0)])),
                   f'      tl.fromTo("#{P}mt-flash", {{ opacity: 1 }}, {{ opacity: 0, duration: 0.067, ease: "steps(2)" }}, 0);',
                   f'      tl.fromTo("#{P}mt-b", {{ backgroundPosition: "0px 0px" }}, {{ backgroundPosition: "-{S * 15}px 0px", duration: 0.533, ease: "steps(15)", repeat: 4 }}, 0);'])))
    # 3. verbs: one beat of a giant word, three beats of the action
    body, tl = [], []
    for i, (word, _, _, g) in enumerate(VERBS):
        t = K0 + i * KBAR - K0
        size = fit(word, F.maxw, 260 if F.v else 330)
        body.append(f'''    <div id="{P}vb{i}" class="clip card {g}" data-start="{r3(t)}" data-duration="{r3(KB)}"><div class="line" style="top: {F.mid - size // 2}px"><span id="{P}vb{i}t" class="t" style="font-size: {size}px">{word}</span></div></div>''')
        tl.append(stamp(f"#{P}vb{i}t", t))
    out["verbs"] = (K0, 6 * KBAR, scene(F, "verbs", 6 * KBAR, "\n".join(body), "", "\n".join(tl)))
    # 4. streak: x2..x5 stamped on the beats over the run
    body, tl = [], []
    for k in range(4):
        sz = 200 if F.v else 260
        top = 300 if F.v else 120
        left = "left: 0; width: 100%; text-align: center;" if F.v else "right: 160px; text-align: right;"
        body.append(f'''    <div id="{P}st{k}" class="clip ov" data-start="{r3(k * KB)}" data-duration="{r3(KB if k < 3 else KB)}" style="position: absolute; top: {top}px; {left}"><span id="{P}st{k}t" class="t" style="font-size: {sz}px; color: {INK if k < 3 else RED}">x{k + 2}</span></div>''')
        tl.append(stamp(f"#{P}st{k}t", k * KB, 1.6))
    out["streak"] = (STREAK, KBAR, scene(F, "streak", KBAR, "\n".join(body), "", "\n".join(tl)))
    # 5. worlds: a name plate per world
    body, tl = [], []
    for k, (name, _) in enumerate(WORLD_LIST):
        t = k * WB
        sub = f"{k + 1}/{len(WORLD_LIST)}"
        body.append(plate(F, f"w{k}", t, WB, name, sub, 300 if F.v else 700))
        tl += [typed(f"#{P}w{k}n", t + 0.03, len(name), 0.014), typed(f"#{P}w{k}s", t + 0.2, len(sub), 0.03)]
    out["worlds"] = (WORLDS, 3 * KBAR, scene(F, "worlds", 3 * KBAR, "\n".join(body), "", "\n".join(tl)))
    # 6. bosses: the rule, then the three of them on the beats
    s1 = fit("NIVELES", 540, 170) if F.v else fit("CADA 5 NIVELES", F.maxw, 190)
    rule2 = "CADA 5<br>NIVELES" if F.v else "CADA 5 NIVELES"
    body = [f'''    <div id="{P}bc" class="clip card k" data-start="0" data-duration="{r3(BBAR)}">
      <div class="line" style="top: {F.mid - s1 - 40}px"><span id="{P}bc1" class="t" style="font-size: {s1}px">UN JEFE</span></div>
      <div class="line" style="top: {F.mid + 10}px"><span id="{P}bc2" class="t" style="font-size: {s1}px; line-height: 1.05; color: {RED}">{rule2}</span></div>
    </div>''']
    tl = [push(f"#{P}bc .line", 0, BBAR), stamp(f"#{P}bc1", 0), f'      tl.fromTo("#{P}bc2", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.001 }}, {r3(BB)});', stamp(f"#{P}bc2", BB)]
    for k, (name, spr, fw, fh) in enumerate(BOSSES):
        t = BBAR + k * BB
        dur = BB if k < len(BOSSES) - 1 else 3 * BB  # the roster ends on El Gato, held for the rest of the bar
        sc = 6
        nsz = fit(max(name.split(" "), key=len), F.maxw, 130) if F.v else fit(name, F.maxw, 130)
        shown = name.replace(" ", "<br>") if F.v else name
        body.append(f'''    <div id="{P}bp{k}" class="clip card r" data-start="{r3(t)}" data-duration="{r3(dur)}">
      <div id="{P}bp{k}s" style="position: absolute; left: {(W - fw * sc) // 2}px; top: {F.mid - fh * sc + 40}px; width: {fw * sc}px; height: {fh * sc}px; background: url('assets/sprites/{spr}.png') 0 0 / {fw * sc * 13}px {fh * sc}px no-repeat; image-rendering: pixelated"></div>
      <div class="line" style="top: {F.mid + 70}px"><span id="{P}bp{k}t" class="t" style="font-size: {nsz}px; line-height: 1.05">{shown}</span></div>
    </div>''')
        tl.append(push(f"#{P}bp{k} .line", t, dur, 1.05))
        tl.append(stamp(f"#{P}bp{k}t", t))
        tl.append(f'      tl.fromTo("#{P}bp{k}s", {{ y: 60 }}, {{ y: 0, duration: 0.1, ease: "steps(3)" }}, {r3(t)});')
        if dur > BB:  # the held card breathes: idle0/idle1 on the beats
            for j in range(1, round(dur / BB)):
                tl.append(f'      tl.set("#{P}bp{k}s", {{ backgroundPosition: "{-fw * sc * (j % 2)}px 0px" }}, {r3(t + j * BB)});')
    out["bosses"] = (B0, 3 * BBAR, scene(F, "bosses", 3 * BBAR, "\n".join(body), "", "\n".join(tl)))
    # 6b. name plates over the three new bosses at work (the HUD is up in these shots: plates sit under it)
    body, tl = [], []
    for k, (name, lvl, _, _, a, b) in enumerate(BOSS_CLIPS):
        t = a - BCLIPS
        sub = f"NIVEL {lvl}"
        body.append(plate(F, f"bk{k}", t, min(b - a, BBAR), name, sub, 330 if F.v else 190))
        tl += [typed(f"#{P}bk{k}n", t + 0.05, len(name), 0.016), typed(f"#{P}bk{k}s", t + 0.3, len(sub), 0.02)]
    out["bossplates"] = (BCLIPS, C0 - BCLIPS, scene(F, "bossplates", C0 - BCLIPS, "\n".join(body), "", "\n".join(tl)))
    # 7. claim over the alley run, words on half-beats
    rows = ["¿HASTA QUÉ", "NIVEL LLEGAS?"] if F.v else ["¿HASTA QUÉ NIVEL LLEGAS?"]
    csz = min(fit(r, F.maxw, 150) for r in rows)
    body, tl, wi = [], [], 0
    top = 300 if F.v else 420
    for ri, row in enumerate(rows):
        spans = []
        for w in row.split(" "):
            spans.append(f'<span id="{P}cw{wi}" style="display: inline-block">{w}</span>')
            tl.append(f'      tl.fromTo("#{P}cw{wi}", {{ opacity: 0 }}, {{ opacity: 1, duration: 0.001 }}, {r3(0.1 + wi * TB / 2)});')
            wi += 1
        body.append(f'''    <div class="line" style="top: {top + ri * int(csz * 1.15)}px"><span class="t" style="font-size: {csz}px">{" ".join(spans)}</span></div>''')
    out["claim"] = (C0, TBAR, scene(F, "claim", TBAR, f'''    <div id="{P}cl" class="clip ov" data-start="0" data-duration="{r3(TBAR)}" style="position: absolute; inset: 0">
{chr(10).join(body)}
    </div>''', "", "\n".join(tl)))
    # 8. features: two full cards
    body, tl = [], []
    for k, (a, b, g) in enumerate([("NIVELES", "INFINITOS", "k"), ("RETO", "DIARIO", "r")]):
        t = k * 2 * TB
        sz = fit("INFINITOS", F.maxw, 220 if F.v else 260)
        body.append(f'''    <div id="{P}f{k}" class="clip card {g}" data-start="{r3(t)}" data-duration="{r3(2 * TB)}">
      <div class="line" style="top: {F.mid - sz - 20}px"><span id="{P}f{k}a" class="t" style="font-size: {sz}px">{a}</span></div>
      <div class="line" style="top: {F.mid + 20}px"><span id="{P}f{k}b" class="t" style="font-size: {sz}px">{b}</span></div>
    </div>''')
        tl += [push(f"#{P}f{k} .line", t, 2 * TB, 1.07), stamp(f"#{P}f{k}a", t), stamp(f"#{P}f{k}b", t + TB / 2)]
    out["features"] = (FEAT, TBAR, scene(F, "features", TBAR, "\n".join(body), "", "\n".join(tl)))
    # 9. end card over the dark kitchen
    S2 = 264
    wsz = fit("GLOTONA", 540, 140) if F.v else fit("RATA GLOTONA", F.maxw * 0.62, 130)
    word = "RATA<br>GLOTONA" if F.v else "RATA GLOTONA"
    csz2 = 42 if F.v else 54
    cta = "PRONTO EN IPHONE" if F.v else "PRÓXIMAMENTE EN IPHONE"
    ebtop = F.mid - S2 - 80
    out["endcard"] = (END, TOTAL - END, scene(F, "endcard", TOTAL - END, f'''
    <div id="{P}e-bw" class="clip" data-start="0.2" data-duration="{r3(TOTAL - END - 0.2)}" style="position: absolute; left: {(W - S2) // 2}px; top: {ebtop}px; width: {S2}px; height: {S2}px"><div id="{P}e-b" style="width: {S2}px; height: {S2}px; background: url('assets/sprites/bstack.png') 0 0 / {S2 * 16}px {S2}px no-repeat; image-rendering: pixelated; transform-origin: 50% 100%"></div></div>
    <div id="{P}e-w" class="clip ov line" data-start="0.766" data-duration="{r3(TOTAL - END - 0.766)}" style="top: {F.mid - 40}px"><span id="{P}e-wt" class="t" style="font-size: {wsz}px; line-height: 1.05">{word}</span></div>
    <div id="{P}e-c" class="clip line" data-start="1.3" data-duration="{r3(TOTAL - END - 1.3)}" style="top: {F.mid + wsz * (2.3 if F.v else 1)}px"><span id="{P}e-cb" data-var-text="cta" style="display: inline-block; padding: 20px 36px 26px; background: {RED}; box-shadow: inset 0 -8px 0 #7a2620, 0 0 0 4px #0e0b08; font: 700 {csz2}px/1 'Pixelify Sans'; color: #fff1dc; letter-spacing: 0.02em; text-shadow: 4px 4px 0 #5a1a16; white-space: nowrap">{cta}</span></div>''', "",
        "\n".join([f'      tl.fromTo("#{P}e-b", {{ y: -{ebtop + S2 + 40} }}, {{ y: 0, duration: 0.3, ease: "power2.in" }}, 0.2);',
                   f'      tl.fromTo("#{P}e-b", {{ scaleY: 0.78, scaleX: 1.12 }}, {{ scaleY: 1, scaleX: 1, duration: 0.133, ease: "steps(2)" }}, 0.5);',
                   f'      tl.fromTo("#{P}e-b", {{ backgroundPosition: "0px 0px" }}, {{ backgroundPosition: "-{S2 * 15}px 0px", duration: 0.533, ease: "steps(15)", repeat: 9 }}, 0.2);',
                   typed(f"#{P}e-wt", 0.766, 12, 0.022), stamp(f"#{P}e-cb", 1.3, 1.15)])))
    return out


def root_html(F, scenes):
    P = F.p
    folder = "v" if F.v else "h"
    close = "vc" if F.v else "hc"   # close-ups that follow the rat: the verbs and the streak
    clips = [("hook", 2.6667, 8.0, 0.4, folder)]
    for i, (_, clip, media, _) in enumerate(VERBS):
        t = K0 + i * KBAR + KB
        clips.append((clip, t, t + 3 * KB, media, close))
    clips.append(("streak", STREAK, STREAK + KBAR, 0.2, close))
    for k, (_, clip) in enumerate(WORLD_LIST):
        clips.append((clip, WORLDS + k * WB, WORLDS + (k + 1) * WB, 0.2, folder))
    for _, _, clip, media, a, b in BOSS_CLIPS:
        clips.append((clip, a, b, media, folder))
    clips.append(("claim", C0, FEAT, 2.4, folder))
    clips.append(("endbg", END, TOTAL, 0.0, folder))
    vids = "\n".join(f'''        <video id="{P}c{i}-{c}" class="clip shot" src="assets/{fo}/{c}.mp4" data-start="{r3(a)}" data-duration="{r3(b - a) - 0.0001:.4f}" data-media-start="{m}" data-has-audio="true" data-volume="0.7" playsinline data-track-index="1" style="z-index: {i + 1}"></video>''' for i, (c, a, b, m, fo) in enumerate(clips))
    hosts = "\n".join(f'''      <div id="{P}{n}" data-composition-id="{P}{n}" data-composition-src="compositions/{P}{n}.html" data-start="{r3(s)}" data-duration="{r3(d)}" data-track-index="{10 + i}" data-track-kind="graphics" data-width="{F.W}" data-height="{F.H}" style="z-index: {40 + i}"></div>''' for i, (n, (s, d, _)) in enumerate(scenes.items()))
    box = f"position: absolute; left: 0; top: {F.game_top}px; width: 1080px; height: 1080px;" if F.v else "position: absolute; inset: 0;"
    floor = '''      #floor { position: absolute; left: 0; top: 1290px; width: 1080px; height: 630px;
        background: linear-gradient(#5a3a24 0 8px, #2a1c12 8px 16px, transparent 16px), repeating-linear-gradient(0deg, #120e0a 0 4px, transparent 4px 48px),
          repeating-linear-gradient(90deg, #120e0a 0 4px, transparent 4px 96px), #1b1510; }''' if F.v else ""
    vars_ = json.dumps([{"id": "cta", "type": "string", "label": "Llamada a la acción", "default": "PRONTO EN IPHONE" if F.v else "PRÓXIMAMENTE EN IPHONE"}], ensure_ascii=False)
    return f'''<!doctype html>
<html lang="es" data-composition-variables='{vars_}'>
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width={F.W}, height={F.H}" />
    <script src="https://cdn.jsdelivr.net/npm/gsap@3.15.0/dist/gsap.min.js"></script>
    <style>
      /* Rata Glotona trailer v4 (SPEC.md); generated by tools/build.py: edit the generator, not this file. */
      * {{ margin: 0; padding: 0; box-sizing: border-box; }}
      html, body {{ width: {F.W}px; height: {F.H}px; overflow: hidden; background: #0e0c09; }}
      #root {{ position: relative; width: 100%; height: 100%; overflow: hidden; background: #0e0c09; }}
      #shake {{ {box} }}
      .shot {{ position: absolute; left: 0; top: 0; width: 100%; height: 100%; object-fit: contain; image-rendering: pixelated; }}
{floor}
    </style>
  </head>
  <body>
    <div id="root" data-composition-id="main" data-start="0" data-duration="{r3(TOTAL)}" data-width="{F.W}" data-height="{F.H}" data-fps="30">
{'      <div id="floor"></div>' if F.v else ''}
      <div id="shake">
{vids}
      </div>
      <audio id="bed" src="assets/music_bed.wav" data-start="0" data-duration="{r3(TOTAL)}" data-volume="0.6" data-track-index="30"></audio>
      <audio id="fx" src="assets/sfx_bed.wav" data-start="0" data-duration="{r3(TOTAL)}" data-volume="0.9" data-track-index="31"></audio>
{hosts}
    </div>
    <script>
      window.__timelines = window.__timelines || {{}};
      const tl = gsap.timeline({{ paused: true }});
      window.__timelines["main"] = tl;
    </script>
  </body>
</html>
'''


if __name__ == "__main__":
    music_bed(); sfx_bed()
    for vertical in (False, True):
        F = Fmt(vertical)
        base = os.path.join(ROOT, "vertical") if vertical else ROOT
        comp = os.path.join(base, "compositions")
        for f in os.listdir(comp):
            if f.endswith(".html"):
                os.remove(os.path.join(comp, f))
        scenes = build(F)
        for n, (_, _, html) in scenes.items():
            open(os.path.join(comp, F.p + n + ".html"), "w").write(html)
        open(os.path.join(base, "index.html"), "w").write(root_html(F, scenes))
    print("built", round(TOTAL, 3), "s")
