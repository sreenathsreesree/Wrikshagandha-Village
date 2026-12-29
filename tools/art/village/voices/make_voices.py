"""Gives the village's people their voices: every line they say, from its script here
(malli.txt, keeper.txt: the game's own words, each phrase with its feeling), said by a
voice made for Hindi with English written in Indian sounds, then made older.

  python make_voices.py MODEL_DIR OUT_DIR WHO [part of parts]        (ONLY="some words" makes only the lines with those words, NEW=1 only those not there yet)

MODEL_DIR holds kokoro-v1.0.onnx (as kokoro.onnx) and voices-v1.0.bin (as voices.bin) of the
Kokoro-82M voices (Apache 2.0); they are not kept here. Files are named by the words
themselves (first twelve letters of their MD5), so VillageVoice finds them by the line.
"""
import hashlib, os, re, subprocess, sys, tempfile, zlib, numpy as np

SR = 24000
SAY = {"today": "ʈuɖˈeː", "of": "ɔf", "to": "ʈˈuː", "do": "ɖˈuː", "you": "jˈuː", "the": "də", "whose": "hˈuːz", "when": "ʋˈɛn", "where": "ʋˈeːɾ", "why": "ʋˈaːɪ", "an": "ɛn", "that": "dˈɛːʈ", "was": "ʋˌɔz", "have": "hˌɛːʋ", "what": "ʋˈɔʈ", "because": "bɪkˈɔːz",
       "water": "ʋˈaːʈəɾ", "a": "ʌ", "malli": "mˈʌlːi", "anu": "ˈʌnuː", "ravi": "ɾˈʌʋi", "kumar": "kʊmˈaːɾ", "banyan": "bˈʌnjən", "close": "klˈoːz", "live": "lˈɪʋ", "his": "hˈɪz", "is": "ɪz", "as": "ɛːz", "has": "hˌɛːz", "warm": "wˈɔːɾm"}
SOUNDS = (("tʃ", "ʧ"), ("dʒ", "ʤ"), ("ʌʉ", "aːʊ"), ("aɪ", "aːɪ"), ("ʉː", "uː"), ("ʉ", "ʊ"), ("θ", "tʰ"), ("ð", "δ"), ("t", "ʈ"), ("ʈʰ", "tʰ"), ("d", "ɖ"), ("δ", "d"), ("ɹ", "ɾ"), ("r", "ɾ"), ("v", "ʋ"), ("w", "ʋ"), ("ɒ", "ɔ"), ("ɜ", "əɾ"), ("ɐ", "ʌ"), ("ʍ", "ʋ"), ("ˈəɾɖ", "ˈʌɾɖ"), ("ˈəɾs", "ˈʌɾs"))
#            speed pitch tune loud breath rest after (s)
FEEL = dict(plain=(1.0, 1.0, 1.15, 1.0, 0, .36), amused=(1.04, 1.06, 1.55, 1.05, 0, .45), wonder=(.86, 1.05, 1.45, .85, .12, .60), tender=(.88, .97, 1.05, .80, .15, .55), sad=(.80, .92, .80, .75, .18, .75),
            firm=(.92, .96, 1.25, 1.18, -.05, .60), call=(1.06, 1.12, 1.6, 1.2, -.05, .4), low=(.84, .90, .9, .72, .2, .7))
WHO = dict(keeper=("hm_psi", .84, dict(pitch=.92, tune=1.15, shake=.022, shake_hz=4.6, rough=.007, throat=.97, dull=1.5, breath=.26)),
           malli=("hf_alpha", .92, dict(pitch=.90, tune=1.15, shake=.014, shake_hz=5.0, rough=.006, throat=.96, dull=1.2, breath=.16)),
           meera=("hf_beta", .96, dict(pitch=.95, tune=1.15, shake=.004, shake_hz=5.0, rough=.003, throat=.98, dull=.5, breath=.08)),
           ravi=("hm_omega", .95, dict(pitch=.96, tune=1.12, shake=.003, shake_hz=4.6, rough=.004, throat=.99, dull=.5, breath=.08)),
           kumar=("hm_psi", 1.02, dict(pitch=1.08, tune=1.2, shake=.002, shake_hz=4.8, rough=.003, throat=1.05, dull=.2, breath=.06)),
           anu=("hf_beta", 1.05, dict(pitch=1.32, tune=1.35, shake=.002, shake_hz=5.5, rough=.002, throat=1.20, dull=0., breath=.05)),
           villager=("hf_alpha", 1.0, dict(pitch=1.04, tune=1.25, shake=.003, shake_hz=5.0, rough=.003, throat=1.02, dull=.2, breath=.06)),
           villager2=("hm_omega", .90, dict(pitch=.88, tune=1.08, shake=.007, shake_hz=4.5, rough=.005, throat=.95, dull=.8, breath=.12)),
           villager3=("hm_psi", 1.04, dict(pitch=.99, tune=1.35, shake=.002, shake_hz=4.8, rough=.006, throat=.97, dull=0., breath=.03)),
           villager4=("hf_beta", .93, dict(pitch=.90, tune=1.10, shake=.005, shake_hz=4.8, rough=.003, throat=.95, dull=.6, breath=.10)),
           villager5=("hf_alpha", .82, dict(pitch=.97, tune=1.25, shake=.030, shake_hz=5.4, rough=.008, throat=.99, dull=1.2, breath=.22)),
           villager6=("hf_beta", 1.06, dict(pitch=1.20, tune=1.30, shake=.002, shake_hz=5.5, rough=.004, throat=1.16, dull=0., breath=.05)),
           villager7=("hf_alpha", 1.0, dict(pitch=1.46, tune=1.35, shake=.002, shake_hz=5.5, rough=.002, throat=1.26, dull=0., breath=.07)))


def sounds(text):
    """English as an Indian speaker says it: from a rolling northern English, with the tongue curled for t and d."""
    import phonemizer
    out = []
    for w in re.findall(r"[A-Za-z']+|[^A-Za-z']+", text.replace("-", " ")):
        if not re.match(r"[A-Za-z']", w): out.append(w); continue
        if w.lower() in SAY: out.append(SAY[w.lower()]); continue
        if w.lower().endswith("'s") and w.lower()[:-2] in SAY: out.append(SAY[w.lower()[:-2]] + "z"); continue
        p = phonemizer.phonemize(w, language="en-gb-scotland", backend="espeak", with_stress=True).strip(); p = p.replace("a:", "aː").replace("eʲ", "i"); p = re.sub(r"e$", "i", p)
        if p.endswith("ɪ") and not p.endswith(("aɪ", "ɔɪ")): p = p[:-1] + "i"
        for a, b in SOUNDS: p = p.replace(a, b)
        p = re.sub(r"əɾ(?=ɾ)", "ə", p); p = re.sub(r"a(?!ː)", "ɛː", p); p = re.sub(r"e(?=ɾ)", "eː", p); out.append(re.sub(r"o(?=ɾ)", "oː", p))
    return re.sub(r"\s+", " ", "".join(out)).strip()


def aged(a, p, rng):
    """The same words in an older throat: a slow shake, small unevenness, more breath, less brightness, the end of each phrase let go."""
    import pyworld as pw
    from scipy.ndimage import gaussian_filter1d as soft
    a = a.astype(float); f0, t = pw.harvest(a, SR, f0_floor=60, f0_ceil=420); sp = pw.cheaptrick(a, f0, t, SR); ap = pw.d4c(a, f0, t, SR); n = len(t); hz = np.linspace(0, SR / 2, sp.shape[1]); on = f0 > 0; mid = np.median(f0[on]) if on.any() else 120
    f = np.where(on, mid * (np.maximum(f0, 1) / mid) ** p["tune"] * p["pitch"], 0); shake = np.sin(np.cumsum(2 * np.pi * (p["shake_hz"] + 3 * soft(rng.normal(size=n), 40)) * .005) + rng.uniform(0, 6)); env = np.linspace(.5, 1.5, n)
    f = f * (1 + p["shake"] * shake * env + .096 * soft(rng.normal(size=n), 30) + p["rough"] * rng.normal(size=n)); src = np.clip(hz / p["throat"], 0, SR / 2); sp = np.array([np.interp(src, hz, s) for s in sp]) * 10 ** (-p["dull"] * np.log2(np.maximum(hz, 900) / 900) / 10)[None]
    ap = np.sqrt(np.clip(1 - (1 - ap ** 2) * (1 - p["breath"] * np.clip((hz - 500) / 3500, .12, 1)[None]), 1e-6, 1)); s = np.arange(n) * .005; g = (1 + .10 * shake * env + .05 * rng.normal(size=n)) * (.55 + .45 * np.clip((n * .005 - s) / .45, 0, 1)) * (.6 + .4 * np.clip(s / .08, 0, 1))
    return pw.synthesize(np.ascontiguousarray(f), np.ascontiguousarray(sp * (g ** 2)[:, None]), np.ascontiguousarray(ap), SR)


def say(k, line, who, seed):
    from scipy.signal import butter, sosfilt
    voice, speed, body = WHO[who]; rng = np.random.default_rng(seed); out = [np.zeros(int(.06 * SR))]; parts = re.findall(r"\[(\w+)\]\s*([^\[]+)", line)
    for i, (feel, q) in enumerate(parts):
        f = FEEL[feel]; p = dict(body, pitch=body["pitch"] * f[1], tune=body["tune"] * f[2] / 1.15, breath=float(np.clip(body["breath"] + f[4], 0, .7)))
        a, _ = k.create(sounds(q), voice=k.get_voice_style(voice), speed=speed * f[0] * rng.uniform(.97, 1.03), is_phonemes=True); on = np.where(abs(a) > .01)[0]; y = aged(a[max(0, on[0] - 400):on[-1] + 1200], p, rng)
        out += [y / np.sqrt((y ** 2).mean()) * .09 * f[3], np.zeros(int(SR * (f[5] * rng.uniform(.85, 1.2) if i < len(parts) - 1 else .15)))]
    y = sosfilt(butter(2, 65, "hp", fs=SR, output="sos"), np.concatenate(out)); return np.tanh(y * 1.7) * .8


def main():
    models, to, who = sys.argv[1:4]; part, parts = (int(sys.argv[4]), int(sys.argv[5])) if len(sys.argv) > 5 else (0, 1); os.makedirs(f"{to}/{who}", exist_ok=True)
    import soundfile as sf
    from kokoro_onnx import Kokoro
    k = Kokoro(models + "/kokoro.onnx", models + "/voices.bin")
    for i, l in enumerate(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), who + ".txt"), encoding="utf-8").read().splitlines()):
        if i % parts != part or os.environ.get("ONLY", "") not in l: continue
        words = re.sub(r"\[\w+\] ?", "", l).strip(); file = f"{to}/{who}/{hashlib.md5(words.encode()).hexdigest()[:12]}.ogg"
        if os.environ.get("NEW") and os.path.exists(file): continue
        y = say(k, l, who, zlib.crc32(words.encode()))
        with tempfile.NamedTemporaryFile(suffix=".wav") as w: sf.write(w.name, y, SR); subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", w.name, "-c:a", "libvorbis", "-q:a", "2", file], check=True)
    print(who, part, "done")


if __name__ == "__main__": main()
