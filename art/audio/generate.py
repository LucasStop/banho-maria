#!/usr/bin/env python3
"""Gera assets/audio/sfx/ com o Earshot 1.0.0. Uso: python3 art/audio/generate.py [nome ...]

Cada linha de SOUNDS é o pedido inteiro (design ou receita, argumentos e semente) e o
volume. A mesma linha gera o mesmo arquivo.
"""

import array
import json
import math
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"
RATE = 48000
CEILING_DB = -1.5


def scatter(sound, rate, dur, jitter=4, softer=8, **layer):
    spread = {"rate": rate, "dur": dur, "pitch": jitter, "gain": softer}
    return {"sound": sound, "scatter": spread, **layer}


def noise(dur, **layer):
    return {"source": "noise", "color": "brown", "dur": dur, **layer}


def recipe(name, says, *layers, **whole):
    return {"name": name, "says": says, "layers": list(layers), "space": "dry", **whole}


def tune(kind, notes, **more):
    """Som que o catálogo não tem, somado aqui: voz (`sing`) ou assobio (`whistle`).

    Cada nota é [nota MIDI, segundos, vogal ou "" para pausa].
    """
    return {"tune": kind, "notes": notes, **more}


# Melodias próprias, feitas para o jogo.
SERENADE = [
    (55, 0.45, "a"), (59, 0.45, "a"), (62, 0.9, "o"), (60, 0.45, "a"), (59, 0.45, "a"),
    (57, 0.9, "o"), (0, 0.4, ""), (54, 0.45, "a"), (57, 0.45, "a"), (60, 0.9, "o"),
    (59, 0.3, "a"), (57, 0.3, "a"), (55, 1.2, "o"), (0, 0.5, ""),
]
WARM_UP = [(55, 0.22, "i"), (59, 0.22, "i"), (62, 0.22, "i"), (59, 0.22, "i"), (55, 0.4, "i")]
INNOCENT = [
    (84, 0.18, "a"), (86, 0.18, "a"), (88, 0.32, "a"), (0, 0.1, ""), (84, 0.18, "a"),
    (81, 0.18, "a"), (83, 0.45, "a"), (0, 0.6, ""),
]

SPILL = recipe(
    "tub_overflow",
    "water overflowing a bathtub and splashing on a tiled floor",
    {"sound": "hose/spray", "dur": 6, "lowpass": 5000, "gain": -8},
    scatter("splash/small", 5, 6, 4, 8),
)
STEAM = recipe(
    "steam_burst",
    "water thrown on hot sauna stones",
    {"sound": "water/sizzle", "stretch": 1.5},
    {"sound": "swell/air", "pitch": 3, "at": 0.1, "gain": -6},
)
FIRE_LOW = recipe(
    "fire_low",
    "a fire about to go out, last crackles over a warning note",
    scatter("twigs/snap", 9, 0.9, 4, 10, gain=-6),
    {"sound": "warning/pulse", "pitch": -5},
)
FIRE_OUT = recipe(
    "fire_out",
    "a fire going out",
    {"sound": "blow/puff"},
    {"sound": "water/sizzle", "at": 0.15, "gain": -8, "lowpass": 5000},
)
WOOD_IN = recipe(
    "wood_in",
    "a log thrown into a stove",
    {"sound": "knock/hollow", "pitch": -4},
    {"sound": "fire/whoosh", "at": 0.12, "gain": -8},
)
MOP = recipe(
    "mop_loop",
    "a wet mop scrubbing a tiled floor",
    scatter("hands/rub", 1.6, 8, 2, 4, pitch=-3),
    scatter("step/puddle", 1.2, 8, 4, 10, gain=-10, lowpass=3500),
)
SWEEP = recipe("sweep_loop", "a broom sweeping", scatter("broom/sweep", 1.5, 8, 2, 4))
RUB = recipe("rub_loop", "oiled hands rubbing a back", scatter("hands/rub", 1.2, 8, 2, 4, pitch=-2))
SHEET = recipe("sheet_loop", "a bed sheet pulled and smoothed", scatter("cloth/rustle", 1.5, 8, 3, 6))
MIX = recipe("mix_loop", "thick mud stirred in a bowl", scatter("step/mud", 1.8, 8, 4, 6))
FOOT = recipe(
    "foot_tap",
    "someone tapping a foot impatiently",
    {"sound": "step/tile", "events": {"count": 5, "gap": 0.2}},
)
SALTS = recipe(
    "salts",
    "bath salts poured into water, fizzing",
    {"sound": "shaker/roll", "cut": [0, 0.6]},
    {"sound": "bubble/rise", "at": 0.3},
)
WATCH = recipe(
    "watch",
    "a stopwatch clicked and ticking",
    {"sound": "tick/metal"},
    {"sound": "stopwatch/tick", "at": 0.25, "events": {"count": 5, "gap": 0.18}},
)
CLOSED = recipe(
    "closed",
    "a front door closing and the key turning",
    {"sound": "close/door"},
    {"sound": "lock/key", "at": 0.5},
)

# nome: (pedido, semente, volume em dBFS, duração máxima em s)
# O volume é o maior RMS em 50 ms; nas repetições, o RMS do arquivo inteiro.
SOUNDS = {
    **{f"step_{i}": (["--sound", "step/tile", "--size", "0.3"], 40 + i, -27.0, 0.3) for i in (1, 2, 3)},
    # Pegar e largar, por tipo de objeto.
    "take_towel": (["--sound", "cloth/rustle"], 11, -20.0, 0.35),
    "put_towel": (["--sound", "land/soft"], 12, -20.0, 0.3),
    "take_salts": (["--sound", "tick/glass"], 13, -21.0, 0.3),
    "put_salts": (["--sound", "bottle/clink"], 14, -21.0, 0.3),
    "take_mop": (["--sound", "hands/rub"], 15, -22.0, 0.3),
    "put_mop": (["--sound", "tock/wood"], 16, -20.0, 0.3),
    "take_wood": (["--sound", "knock/wood"], 17, -19.0, 0.3),
    "put_wood": (["--sound", "knock/hollow"], 18, -18.0, 0.35),
    "take_bucket": (["--sound", "tick/metal"], 19, -20.0, 0.3),
    "put_bucket": (["--sound", "pot/clang"], 20, -21.0, 0.5),
    # Lavanderia.
    "washer_loop": (["--sound", "washing_machine/spin"], 21, -31.0, 6.0),
    "washed": (["--sound", "timer/done", "--voice", "marimba"], 22, -18.0, 1.0),
    "dried": (["--sound", "cloth/flag"], 23, -20.0, 0.7),
    # Banheira.
    "tap_loop": (["--sound", "faucet/run"], 24, -29.0, 2.0),
    "bath_full": (["--sound", "warning/pulse", "--voice", "marimba", "--pitch", "A5"], 81, -14.0, 0.7),
    "spill_loop": (SPILL, 25, -24.0, 4.0),
    "salts": (SALTS, 26, -19.0, 1.0),
    "drain": (["--sound", "drain/gurgle"], 27, -21.0, 3.0),
    # Sauna.
    "fire_loop": (["--sound", "fire/small"], 28, -33.0, 8.0),
    "wood_in": (WOOD_IN, 29, -17.0, 1.2),
    "steam": (STEAM, 30, -17.0, 1.8),
    "fire_low": (FIRE_LOW, 31, -15.0, 1.0),
    "fire_out": (FIRE_OUT, 32, -17.0, 0.9),
    "sweep_loop": (SWEEP, 33, -28.0, 4.0),
    "mop_loop": (MOP, 34, -28.0, 4.0),
    # Massagem e lama.
    "take_rosemary": (["--sound", "bottle/clink"], 80, -21.0, 0.35),
    "put_rosemary": (["--sound", "tock/wood"], 81, -20.0, 0.3),
    "take_lavender": (["--sound", "tick/glass"], 82, -21.0, 0.3),
    "put_lavender": (["--sound", "bottle/clink"], 83, -21.0, 0.3),
    "take_mud": (["--sound", "step/mud"], 84, -19.0, 0.5),
    "put_mud": (["--sound", "step/mud"], 85, -20.0, 0.45),
    "oil": (["--sound", "cork/pop"], 86, -19.0, 0.6),
    "rub_loop": (RUB, 87, -28.0, 4.0),
    "sheet_loop": (SHEET, 88, -27.0, 4.0),
    "mud_in": (["--sound", "splash/plunge"], 89, -18.0, 0.7),
    "mix_loop": (MIX, 90, -27.0, 4.0),
    "rinse": (["--sound", "splash/big"], 91, -18.0, 1.3),
    # O spa.
    "arrive": (["--sound", "bell/shop"], 35, -20.0, 1.2),
    "paid": (["--sound", "cash_register/open"], 36, -17.0, 1.3),
    "stormed": (["--sound", "door/slam"], 37, -14.0, 0.7),
    "foot_tap": (FOOT, 38, -16.0, 1.2),
    "work_done": (["--sound", "success/triad", "--voice", "marimba"], 69, -15.0, 1.2),
    "last_minute": (["--sound", "bell/bike"], 39, -18.0, 1.2),
    "closed": (CLOSED, 40, -17.0, 1.3),
    "dash": (["--sound", "whoosh/airy"], 55, -24.0, 0.3),
    "ping": (["--sound", "notify/single", "--voice", "marimba"], 41, -18.0, 0.6),
    # Manias: `hello_` toca na porta, antes de a mania pesar.
    "hello_singer": (tune("sing", WARM_UP), 0, -18.0, 2.0),
    "hello_hasty": (WATCH, 42, -18.0, 1.3),
    "hello_chilly": (["--sound", "teeth/chatter"], 43, -18.0, 1.2),
    "hello_fickle": (tune("sing", [(52, 0.35, "m"), (0, 0.08, ""), (55, 0.5, "m")]), 0, -18.0, 1.0),
    "hello_thrifty": (["--sound", "coin/drop"], 44, -18.0, 1.0),
    "hello_sleepy": (["--sound", "yawn/person"], 45, -18.0, 2.4),
    "sing_loop": (tune("sing", SERENADE), 0, -25.0, 8.0),
    "chilly": (["--sound", "teeth/chatter"], 46, -17.0, 1.6),
    "fickle": (tune("sing", [(59, 0.18, "a"), (55, 0.4, "a")]), 0, -18.0, 0.8),
    "whistle_loop": (tune("whistle", INNOCENT), 0, -28.0, 3.0),
    "snore_loop": (["--sound", "snore/person"], 47, -25.0, 2.6),
    "wake": (["--sound", "gasp/breath"], 48, -18.0, 0.8),
    # Interface: as mesmas linhas do Palco Abaixo.
    "ui_move": (["--sound", "tick/wood"], 71, -24.0, 0.12),
    "ui_confirm": (["--sound", "success/fifth", "--voice", "marimba"], 72, -17.0, 0.6),
    "ui_back": (["--sound", "back/step", "--voice", "marimba"], 73, -19.0, 0.3),
    "ui_error": (["--sound", "error/double", "--voice", "marimba"], 74, -17.0, 0.5),
}

# Os três primeiros formantes de cada vogal de homem, em Hz, e a largura deles.
VOWELS = {
    "a": (730, 1090, 2440), "o": (450, 800, 2830), "i": (300, 2200, 2950), "m": (250, 1000, 2200),
}
WIDTHS = (90, 110, 170)


def perform(want):
    """Canta ou assobia as notas; cada uma entra com o tom escorregando da anterior."""
    out, phase, before = [], 0.0, None
    whistles = want["tune"] == "whistle"
    for note, seconds, vowel in want["notes"]:
        count = int(seconds * RATE)
        if not vowel:
            out += [0.0] * count
            before = None
            continue
        pitch = 440 * 2 ** ((note - 69) / 12)
        start = before or pitch * 0.94
        before = pitch
        parts = [(1, 1.0), (2, 0.04)] if whistles else []
        if not whistles:
            for k in range(1, int(5000 / pitch)):
                peaks = zip(VOWELS[vowel], WIDTHS, (1.0, 0.6, 0.25))
                loud = sum(g / (1 + ((k * pitch - f) / w) ** 2) for f, w, g in peaks)
                # Boca fechada: só o nariz passa, e quase nada acima de 600 Hz.
                closed = 1 / (1 + (k * pitch / 600) ** 4) if vowel == "m" else 1
                parts.append((k, (loud + 0.02) * closed / k**0.5))
        for i in range(count):
            time = i / RATE
            slide = min(1.0, time / 0.07)
            sway = 0.25 * min(1.0, time / 0.3) * math.sin(2 * math.pi * 5.6 * time)
            phase += (start + (pitch - start) * slide) * 2 ** (sway / 12) / RATE
            edge = min(1.0, time / 0.03, (seconds - time) / 0.05)
            turn = 2 * math.pi * phase
            out.append(edge * sum(g * math.sin(turn * k) for k, g in parts))
    return out


def render(want, seed, folder):
    """Chama o Earshot e devolve as amostras mono em -1..1."""
    if isinstance(want, dict) and "tune" in want:
        return perform(want)
    path = Path(folder) / "take.wav"
    args = want
    if isinstance(want, dict):
        source = Path(folder) / "recipe.json"
        source.write_text(json.dumps(want))
        args = ["--recipe", str(source)]
    command = ["earshot", "make", *args, "--seed", str(seed), "--mono", "-o", str(path)]
    subprocess.run(command, check=True, capture_output=True, stdin=subprocess.DEVNULL)
    # O Earshot grava PCM de 24 bits, que o módulo wave só entrega como bytes.
    with wave.open(str(path), "rb") as file:
        assert (file.getframerate(), file.getnchannels(), file.getsampwidth()) == (RATE, 1, 3)
        data = file.readframes(file.getnframes())
    return [
        int.from_bytes(data[i : i + 3], "little", signed=True) / 2**23
        for i in range(0, len(data), 3)
    ]


def db(value):
    return 20 * math.log10(max(value, 1e-9))


def rms(samples):
    return math.sqrt(sum(s * s for s in samples) / max(len(samples), 1))


def loudest(samples, window=RATE // 20):
    starts = range(0, max(len(samples) - window, 0) + 1, window // 4)
    return max(rms(samples[i : i + window]) for i in starts)


def loop(samples, length):
    """Sobrepõe a sobra do fim ao começo, com potência constante: a emenda vira áudio contínuo."""
    frames, fade = int(length * RATE), RATE
    skip = RATE // 2  # o começo do Earshot entra com as camadas ainda se formando
    part = samples[skip : skip + frames + fade]
    assert len(part) == frames + fade, "render curto demais para a repetição"
    out = part[:frames]
    for i in range(fade):
        angle = math.pi / 2 * i / fade
        out[i] = part[i] * math.sin(angle) + part[frames + i] * math.cos(angle)
    return out


def level(samples, low=0.5, high=2.0):
    """Aplana o volume em janelas de 0,5 s: um acento isolado entregaria a repetição,
    e no jogo o volume vem do peso."""
    hop, total = RATE // 4, len(samples)
    count = total // hop
    target = rms(samples)
    gains = []
    for n in range(count):
        window = [samples[(n * hop - hop // 2 + i) % total] for i in range(hop * 2)]
        gains.append(min(max(target / max(rms(window), 1e-9), low), high))
    out = []
    for i, sample in enumerate(samples):
        position = i / total * count - 0.5
        left = math.floor(position)
        mix = position - left
        out.append(sample * (gains[left % count] * (1 - mix) + gains[(left + 1) % count] * mix))
    return out


def trim(samples, length):
    peak = max(abs(s) for s in samples)
    over = [i for i, s in enumerate(samples) if abs(s) > peak * 0.01]
    start = max(over[0] - RATE // 1000, 0)
    out = samples[start : min(over[-1] + 1, start + int(length * RATE))]
    cut = start + len(out) < over[-1]
    head, tail = RATE // 1000, min(len(out) // 3 if cut else RATE // 50, len(out) // 3)
    for i in range(head):
        out[i] *= i / head
    for i in range(tail):
        out[-1 - i] *= i / tail
    return out


def gain_to(samples, target_db, looping):
    """Leva ao volume pedido; o que passar do teto é arredondado, sem corte seco."""
    measure = rms if looping else loudest
    ceiling = 10 ** (CEILING_DB / 20)
    knee = ceiling * 0.6
    gain = 10 ** (target_db / 20) / measure(samples)
    for _ in range(3):
        out = []
        for s in samples:
            value = s * gain
            if abs(value) > knee:
                over = math.tanh((abs(value) - knee) / (ceiling - knee))
                value = math.copysign(knee + (ceiling - knee) * over, value)
            out.append(value)
        gain *= 10 ** (target_db / 20) / measure(out)
    return out


def write(path, samples):
    with wave.open(str(path), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes(array.array("h", [round(s * 32767) for s in samples]).tobytes())


def main(names):
    OUT.mkdir(parents=True, exist_ok=True)
    for name in names or SOUNDS:
        want, seed, target, length = SOUNDS[name]
        looping = name.endswith("_loop")
        with tempfile.TemporaryDirectory() as folder:
            samples = render(want, seed, folder)
        if looping and isinstance(want, dict) and "tune" in want:
            pass  # começa e acaba em silêncio: já repete sem emenda
        elif looping:
            # nivelado só de leve: a repetição não pode denunciar um acento
            samples = level(loop(samples, length), 0.7, 1.4)
        else:
            samples = trim(samples, length)
        samples = gain_to(samples, target, looping)
        write(OUT / f"{name}.wav", samples)
        print(f"{name}: {len(samples) / RATE:.3f} s, pico {db(max(map(abs, samples))):.1f} dBFS")


if __name__ == "__main__":
    main(sys.argv[1:])
