"""Синтез звуковых ассетов без сторонних библиотек (WAV 16-bit mono)."""
from __future__ import annotations
import math, wave, random
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/audio'
OUT.mkdir(parents=True, exist_ok=True)
SR = 22050
rng = np.random.default_rng(1857)


def save(name, x, amp=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) + 1e-9
    x = x / m * amp
    data = (np.clip(x, -1, 1) * 32767).astype('<i2')
    with wave.open(str(OUT / f'{name}.wav'), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def t(dur):
    return np.arange(int(SR * dur)) / SR


def env(n, a=0.01, r=0.05):
    e = np.ones(n)
    na = max(1, int(SR * a)); nr = max(1, int(SR * r))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr)
    return e


def noise(n):
    return rng.standard_normal(n)


def lowpass(x, k):
    if k <= 1:
        return x
    return np.convolve(x, np.ones(k) / k, mode='same')


def highpass(x, k=40):
    return x - lowpass(x, k)


def loopable(x, fade=0.25):
    n = int(SR * fade)
    y = x.copy()
    y[:n] = y[:n] * np.linspace(0, 1, n) + x[-n:] * np.linspace(1, 0, n)
    return y[:-n]


def make_ambient():
    n = int(SR * 8)
    x = lowpass(noise(n), 180) * (1.0 + 0.35 * np.sin(2 * np.pi * 0.11 * t(8)) + 0.2 * np.sin(2 * np.pi * 0.27 * t(8) + 1.0))
    x += 0.18 * lowpass(noise(n), 25) * np.sin(2 * np.pi * 0.07 * t(8))
    save('ambient_wind', loopable(x, 0.8), 0.55)
    # birds: sparse chirps
    dur = 14.0
    n = int(SR * dur)
    x = np.zeros(n)
    r = random.Random(5)
    for _ in range(22):
        start = r.uniform(0.2, dur - 1.0)
        base = r.uniform(2300, 4800)
        m = int(SR * r.uniform(0.06, 0.20))
        tt = np.arange(m) / SR
        f = base + r.uniform(-900, 1400) * tt / (m / SR) + 150 * np.sin(2 * np.pi * r.uniform(25, 55) * tt)
        ph = 2 * np.pi * np.cumsum(f) / SR
        chirp = np.sin(ph) * np.sin(np.pi * np.arange(m) / m) ** 1.2
        reps = r.randint(1, 4)
        for k in range(reps):
            s = int((start + k * r.uniform(0.16, 0.24)) * SR)
            if s + m < n:
                x[s:s + m] += chirp * r.uniform(0.25, 0.8)
    save('ambient_birds', x, 0.35)
    # city distant hum
    n = int(SR * 10)
    x = lowpass(noise(n), 500) * 0.25 + 0.25 * np.sin(2 * np.pi * 50 * t(10)) + 0.12 * np.sin(2 * np.pi * 100 * t(10))
    x *= (0.8 + 0.2 * np.sin(2 * np.pi * 0.1 * t(10)))
    save('ambient_city', loopable(x, 0.5), 0.3)
    # river noise
    n = int(SR * 6)
    x = highpass(lowpass(noise(n), 14), 30) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.45 * t(6))) + 0.25 * lowpass(noise(n), 60)
    save('ambient_river', loopable(x, 0.4), 0.5)
    # rain
    n = int(SR * 6)
    x = highpass(noise(n), 8) * 0.5 + lowpass(noise(n), 30) * 0.5
    drops = np.zeros(n)
    for _ in range(260):
        s = rng.integers(0, n - 200)
        drops[s:s + 60] += rng.standard_normal(60) * np.linspace(1, 0, 60) * rng.uniform(0.1, 0.5)
    x = x + drops
    save('rain_loop', loopable(x, 0.3), 0.5)


def make_steps():
    def step(kind, seed):
        r = np.random.default_rng(seed)
        n = int(SR * (0.19 if kind != 'grass' else 0.24))
        tt = np.arange(n) / SR
        nz = r.standard_normal(n)
        if kind == 'asphalt':
            x = lowpass(nz, 2) * 0.7 + np.sin(2 * np.pi * 85 * tt) * 0.35
            e = np.exp(-tt * 30)
        elif kind == 'grass':
            x = lowpass(nz, 8) * 0.8 + np.sin(2 * np.pi * 60 * tt) * 0.2
            e = np.exp(-tt * 18) * (0.6 + 0.4 * np.sin(2 * np.pi * 14 * tt) ** 2)
        elif kind == 'wood':
            x = np.sin(2 * np.pi * 130 * tt) * 0.7 + np.sin(2 * np.pi * 290 * tt) * 0.25 + lowpass(nz, 3) * 0.35
            e = np.exp(-tt * 22)
        else:  # tile
            x = np.sin(2 * np.pi * 410 * tt) * 0.35 + np.sin(2 * np.pi * 930 * tt) * 0.2 + lowpass(nz, 2) * 0.55
            e = np.exp(-tt * 34)
        return x * e * env(n, 0.003, 0.03)
    for kind in ('asphalt', 'grass', 'wood', 'tile'):
        for i in range(4):
            save(f'step_{kind}_{i}', step(kind, 100 + i + len(kind) * 7), 0.7)


def make_doors():
    # creak door open
    dur = 0.75
    tt = t(dur)
    f = 190 + 85 * np.sin(2 * np.pi * 0.9 * tt) + 22 * np.sin(2 * np.pi * 23 * tt)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(ph * h) / h for h in (1, 2, 3)) * 0.45
    x += lowpass(noise(len(tt)), 6) * 0.12
    x *= np.sin(np.pi * tt / dur) ** 0.5
    x[-int(SR * 0.03):] *= np.linspace(1, 0, int(SR * 0.03))
    save('door_open', x, 0.55)
    # close: thud + latch
    n = int(SR * 0.35); tt = np.arange(n) / SR
    x = np.sin(2 * np.pi * 78 * tt) * np.exp(-tt * 24) * 0.9 + lowpass(noise(n), 3) * np.exp(-tt * 40) * 0.5
    s = int(SR * 0.06); x[s:s + 300] += noise(300) * np.linspace(1, 0, 300) * 0.35
    save('door_close', x, 0.7)
    # car door
    n = int(SR * 0.3); tt = np.arange(n) / SR
    x = np.sin(2 * np.pi * 62 * tt) * np.exp(-tt * 20) * 0.9 + lowpass(noise(n), 2) * np.exp(-tt * 30) * 0.6
    save('car_door', x, 0.8)


def make_car():
    # engine loop 2s, periodic base 50Hz
    dur = 2.0
    tt = t(dur)
    base = 50.0
    x = sum((0.55 / h) * np.sin(2 * np.pi * base * h * tt + 0.3 * np.sin(2 * np.pi * base * 0.5 * tt)) for h in range(1, 9))
    x += lowpass(noise(len(tt)), 12) * 0.22
    x *= 1.0 + 0.08 * np.sin(2 * np.pi * 25 * tt)
    n = int(SR * 0.15)
    y = x.copy(); y[:n] = y[:n] * np.linspace(0, 1, n) + x[-n:] * np.linspace(1, 0, n)
    save('car_engine_loop', y[:-n], 0.6)
    # horn two tone
    dur = 1.25; tt = t(dur)
    x = (np.sin(2 * np.pi * 392 * tt) + 0.8 * np.sin(2 * np.pi * 494 * tt) + 0.2 * np.sin(2 * np.pi * 784 * tt)) * env(len(tt), 0.02, 0.06)
    save('car_horn', x, 0.6)
    # brake squeak
    dur = 0.65; tt = t(dur)
    f = 1700 + 300 * np.sin(2 * np.pi * 2.2 * tt) - 500 * tt
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * (0.5 + 0.5 * np.sin(2 * np.pi * 11 * tt) ** 2) * env(len(tt), 0.03, 0.15)
    save('brake_squeak', x, 0.4)
    # tire loop
    dur = 3.0; n = int(SR * dur)
    x = lowpass(noise(n), 5) * 0.65 + 0.15 * np.sin(2 * np.pi * 32 * t(dur))
    save('tire_loop', loopable(x, 0.3), 0.45)
    # collision thud
    n = int(SR * 0.5); tt = np.arange(n) / SR
    x = np.sin(2 * np.pi * 55 * tt) * np.exp(-tt * 11) + lowpass(noise(n), 3) * np.exp(-tt * 18) * 0.9 + highpass(noise(n), 30) * np.exp(-tt * 50) * 0.3
    save('collision', x, 0.85)


def make_animals():
    def cluck(seed):
        r = random.Random(seed)
        n = int(SR * r.uniform(0.08, 0.16)); tt = np.arange(n) / SR
        f0 = r.uniform(420, 720)
        f = f0 + r.uniform(-180, 220) * tt / (n / SR)
        x = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * 0.35 + np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5
        x = lowpass(x, 2) * np.exp(-tt * r.uniform(8, 16)) * env(n, 0.004, 0.02)
        return x
    for i in range(3):
        cl = cluck(20 + i)
        sil = np.zeros(int(SR * 0.12))
        save(f'chicken_{i}', np.concatenate([cl, sil, cl * 0.7, sil, cl * 0.85]), 0.5)
    # dog bark
    for i in range(2):
        n = int(SR * 0.28); tt = np.arange(n) / SR
        f = 185 - 45 * tt / 0.28 + 18 * np.sin(2 * np.pi * 38 * tt)
        x = (np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.7 + lowpass(noise(n), 4) * 0.5 + np.sin(2 * np.pi * np.cumsum(f * 2) / SR) * 0.25)
        x *= np.exp(-((tt - 0.06) / 0.075) ** 2) + 0.35 * np.exp(-((tt - 0.19) / 0.05) ** 2)
        save(f'dog_{i}', x * env(n, 0.004, 0.03), 0.65)
    # cow moo
    dur = 1.35; tt = t(dur)
    f = 128 - 24 * tt / dur + 4 * np.sin(2 * np.pi * 5.5 * tt)
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(ph * h) * a for h, a in [(1, 0.7), (2, 0.35), (3, 0.18), (4, 0.08)])
    x += lowpass(noise(len(tt)), 15) * 0.15
    x *= np.sin(np.pi * np.minimum(tt / 0.12, 1) / 2) * np.clip((dur - tt) / 0.3, 0, 1)
    save('cow_0', x, 0.65)


def make_ui():
    n = int(SR * 0.12); tt = np.arange(n) / SR
    x = (np.sin(2 * np.pi * 880 * tt) + 0.4 * np.sin(2 * np.pi * 1320 * tt)) * np.exp(-tt * 32)
    save('ui_click', x, 0.45)
    n = int(SR * 0.25); tt = np.arange(n) / SR
    x = (np.sin(2 * np.pi * 520 * tt) + 0.5 * np.sin(2 * np.pi * 780 * tt)) * np.exp(-tt * 13)
    save('ui_confirm', x, 0.45)


def main():
    make_ambient(); make_steps(); make_doors(); make_car(); make_animals(); make_ui()
    print('audio files:', len(list(OUT.glob('*.wav'))))


if __name__ == '__main__':
    main()
