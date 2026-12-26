"""빗소리·천둥소리와 맑은 날의 바람·먼 폭포·종소리를 합성한다
(설계 docs/superpowers/specs/2026-12-24-weather-sound-design.md, 2026-12-25-shrine-night-windows-and-ambience-design.md).

사용: python make_weather_sounds.py <나갈 폴더>   (numpy·scipy·ffmpeg 필요)
나가는 파일: rain.ogg (12초, 끝과 처음이 이어짐), thunder_near.ogg, thunder_far.ogg,
  wind.ogg (24초, 이어짐), waterfall_far.ogg (14초, 이어짐), bell.ogg
"""
import subprocess
import sys
import tempfile
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import fftconvolve

SR = 44100
rng = np.random.default_rng(7)


def shaped_noise(n, curve):
    """주파수마다 크기를 curve(Hz) 로 정한 잡음. FFT 로 만들어 끝과 처음이 저절로 이어진다"""
    f = np.fft.rfftfreq(n, 1 / SR)
    spec = curve(f) * np.exp(2j * np.pi * rng.random(len(f)))
    spec[0] = 0
    x = np.fft.irfft(spec, n)
    return x / np.sqrt(np.mean(x ** 2))


def band(f, low, high, slope=2):
    f = np.maximum(f, 1.0)
    return 1 / (1 + (low / f) ** slope) / (1 + (f / high) ** slope) / np.sqrt(f)


def rain(seconds=12):
    n = SR * seconds
    out = np.zeros((n, 2))
    common = shaped_noise(n, lambda f: band(f, 500, 5000))
    for ch in range(2):
        out[:, ch] = 0.5 * common + 0.8 * shaped_noise(n, lambda f: band(f, 500, 5000))
    # 돌에 떨어지는 물방울: 짧게 울리고 사라지는 높은 음 (끝을 넘으면 앞으로 돌려 이음새를 없앤다)
    for _ in range(seconds * 260):
        length = int(SR * rng.uniform(.004, .018))
        t = np.arange(length) / SR
        pitch = rng.uniform(1400, 5200)
        drop = np.sin(2 * np.pi * pitch * (1 + 6 * t) * t) * np.exp(-t * rng.uniform(300, 800))
        at = (rng.integers(n) + np.arange(length)) % n
        size, pan = rng.exponential(.55), rng.random()
        out[at, 0] += drop * size * (1 - pan) * 1.4
        out[at, 1] += drop * size * pan * 1.4
    return out


def thunder(seconds, crack, bursts, top):
    n = int(SR * seconds)
    t = np.arange(n) / SR
    # 우르릉: 낮은 잡음에 불규칙한 덩어리를 씌운다
    shape = np.zeros(n)
    for start, size, fall in bursts:
        k = np.maximum(t - start, 0)
        shape += size * (1 - np.exp(-k * 14)) * np.exp(-k / fall)
    wobble = shaped_noise(n, lambda f: (f < 7) * 1.0) * .35 + 1
    out = np.zeros((n, 2))
    common = shaped_noise(n, lambda f: band(f, 45, top, 4))
    for ch in range(2):
        own = shaped_noise(n, lambda f: band(f, 45, top, 4))
        out[:, ch] = (.8 * common + .45 * own) * shape * np.clip(wobble, .2, 2)
    # 가까운 번개의 갈라지는 소리
    if crack:
        c = shaped_noise(n, lambda f: band(f, 300, 2200, 2))
        gate = sum(s * (t >= a) * np.exp(-np.maximum(t - a, 0) * d) for a, s, d in
                   ((.0, 1., 26), (.05, .7, 20), (.13, .8, 14), (.24, .4, 8)))
        out += (c * gate * crack)[:, None]
    # 산에 부딪혀 되돌아오는 울림
    m = int(SR * 1.8)
    tail = shaped_noise(m, lambda f: band(f, 60, 700)) * np.exp(-np.arange(m) / SR * 3.2)
    tail /= np.sqrt(np.sum(tail ** 2))
    for ch in range(2):
        out[:, ch] += .5 * fftconvolve(out[:, ch], tail)[:n]
    fade = np.clip((seconds - t) / 1.5, 0, 1) ** 2 * np.clip(t / .004, 0, 1)
    return out * fade[:, None]


def slow_curve(n, waves):
    """끝과 처음이 이어지는 느린 물결 (0~1). waves = (한 바퀴에 몇 번, 크기, 시작 위치)"""
    t = np.arange(n) / n
    x = sum(size * np.sin(2 * np.pi * (k * t + at)) for k, size, at in waves)
    return (x - x.min()) / (x.max() - x.min())


def wind(seconds=24):
    n = SR * seconds
    out = np.zeros((n, 2))
    gust = slow_curve(n, [(2, 1, .1), (3, .7, .6), (5, .45, .3), (7, .3, .8)])
    low = shaped_noise(n, lambda f: band(f, 90, 420, 3))
    mid = shaped_noise(n, lambda f: band(f, 350, 1100, 3))
    leaf = shaped_noise(n, lambda f: band(f, 2200, 6500, 3))  # 잎 스치는 소리는 바람보다 조금 늦게
    for ch in range(2):
        own = shaped_noise(n, lambda f: band(f, 90, 700, 3))
        out[:, ch] = (low * (.35 + .65 * gust) + .5 * mid * gust ** 2 + .16 * leaf * np.roll(gust, SR // 3) ** 3
                      + .4 * own * (.3 + .7 * gust))
    return out


def waterfall(seconds=14):
    n = SR * seconds
    out = np.zeros((n, 2))
    common = shaped_noise(n, lambda f: band(f, 180, 1300))
    sway = .88 + .12 * slow_curve(n, [(3, 1, 0), (5, .6, .4)])
    for ch in range(2):
        out[:, ch] = (.8 * common + .5 * shaped_noise(n, lambda f: band(f, 180, 1300))) * sway
    return out


def bell(seconds=11):
    """절의 큰 종. 높은 울림이 먼저 사라지고 낮은 울림이 끝까지 남는다 (사용자 결정: 끊지 않고 이어짐)"""
    n = int(SR * seconds)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for ratio, size, fall in ((.5, .5, .3), (1, 1, .42), (1.19, .55, .7), (1.5, .35, 1.1), (2, .6, 1.2),
                              (2.52, .3, 1.8), (3.01, .22, 2.4), (4.1, .14, 3.5), (5.4, .08, 5)):
        for off in (-.35, .35):  # 살짝 어긋난 두 음이 웅웅거림을 만든다
            x += .5 * size * np.sin(2 * np.pi * (146 * ratio + off) * t + rng.random() * 6) * np.exp(-t * fall)
    x *= np.clip(t / .006, 0, 1)
    m = int(SR * 1.5)
    tail = shaped_noise(m, lambda f: band(f, 80, 900)) * np.exp(-np.arange(m) / SR * 4)
    x = x + .22 * fftconvolve(x, tail / np.sqrt(np.sum(tail ** 2)))[:n]
    x *= np.clip((seconds - t) / 4, 0, 1) ** 1.5
    return np.stack([x, x], 1)


def save(name, x, folder, peak=None, rms_db=None):
    x = x * (peak / np.abs(x).max() if peak else 10 ** (rms_db / 20) / np.sqrt(np.mean(x ** 2)))
    assert np.abs(x).max() <= 1, name + " 소리가 깨진다"
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "a.wav"
        wavfile.write(wav, SR, (x * 32767).astype(np.int16))
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "4",
                        "-map_metadata", "-1", str(Path(folder) / name)], check=True)
    print(name, "길이 %.1f초" % (len(x) / SR), "최대 %.2f" % np.abs(x).max(), "평균 %.1fdB" % (20 * np.log10(np.sqrt(np.mean(x ** 2)))))


if __name__ == "__main__":
    save("rain.ogg", rain(), sys.argv[1], rms_db=-22)
    save("thunder_near.ogg", thunder(6.5, .9, ((0, 1, .5), (.35, .9, .9), (1.3, .6, 1.0), (2.4, .35, 1.2)), 260), sys.argv[1], peak=.85)
    save("thunder_far.ogg", thunder(7.5, 0, ((0, .6, .9), (.8, 1, 1.1), (2.0, .6, 1.2), (3.2, .35, 1.3)), 150), sys.argv[1], peak=.7)
    save("wind.ogg", wind(), sys.argv[1], rms_db=-24)
    save("waterfall_far.ogg", waterfall(), sys.argv[1], rms_db=-26)
    save("bell.ogg", bell(), sys.argv[1], peak=.6)
