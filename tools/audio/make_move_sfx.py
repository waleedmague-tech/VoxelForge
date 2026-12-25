# Voxel World move SFX generator: the APPROVED "one flowing sound" method (2026-12-01).
# Usage:  python make_move_sfx.py <prompts_file.py> <out_folder_name> [only_name ...]
#   prompts file defines:  SFX = [(name, seconds, prompt), ...]   and   BED = (name, seconds, prompt)  (one bed per move)
# Output: out/<out_folder_name>\<name>.wav  (+ raw\*.pcm cache)
# Then prints, per file: length, clipped samples, ONSET (s to 30 % of peak) -> paste ONSET into VoxelMoveSFX.
# Security: the ElevenLabs key is read ONLY from the .env via dotenv. Never print/open the .env, never put a key in code or chat.
import os, sys, struct, wave, math, runpy, concurrent.futures as cf
from dotenv import load_dotenv
load_dotenv()  # reads ELEVENLABS_API_KEY from a local .env that is never committed
from elevenlabs import ElevenLabs

# Appended to EVERY beat prompt (the fix for "you can hear every sound start and end")
TAIL = " It begins softly without a hard click and ends with a gentle, natural lingering tail that fades smoothly into silence."
EXTRA = 0.7          # seconds added to each beat's duration so the tail can ring out (API min 0.5, max 30)
SR = 44100

def process(out_dir, name, pcm, bed):
    n = len(pcm) // 2
    st = struct.unpack("<%dh" % n, pcm[: n * 2])
    s = [(st[i] + st[i + 1]) / 2 for i in range(0, n - 1, 2)]           # pcm_44100 is STEREO -> mono
    peak = max(1, max(abs(x) for x in s))
    a = next(i for i, x in enumerate(s) if abs(x) > peak * 0.01)       # 1 % head (NOT 25 %: no hard attacks)
    a = max(0, a - int(0.01 * SR))                                       # 10 ms pre-roll
    b = len(s) - next(i for i, x in enumerate(reversed(s)) if abs(x) > peak * 0.003)  # keep tail to 0.3 %
    s = s[a:b]
    g = 0.89 * 32767 / peak                                              # -1 dBFS peak
    fi = int((0.12 if bed else 0.025) * SR)                              # sine fade-in
    fo = max(int(0.25 * SR), int(len(s) * (0.5 if bed else 0.35)))       # long squared fade-out
    fo = min(fo, len(s) - fi - 1)
    L = len(s); out = []
    for i, x in enumerate(s):
        k = g
        if i < fi: k *= math.sin(0.5 * math.pi * i / fi) ** 2
        j = L - i
        if j < fo: k *= (j / fo) ** 2
        out.append(max(-32767, min(32767, int(x * k))))
    with wave.open(os.path.join(out_dir, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(struct.pack("<%dh" % len(out), *out))
    opk = max(1, max(abs(x) for x in out))
    onset = next(i for i, x in enumerate(out) if abs(x) > opk * 0.3) / SR
    clip = sum(1 for x in st if abs(x) >= 32700)
    return f"{name:14s} len={L/SR:.2f}s clipped={clip:5d} ONSET={onset:.3f}", clip

def main():
    cfg = runpy.run_path(sys.argv[1])
    out_dir = os.path.join("out", sys.argv[2])
    raw = os.path.join(out_dir, "raw"); os.makedirs(raw, exist_ok=True)
    only = set(sys.argv[3:])
    jobs = [(n, min(30, d + EXTRA), t + TAIL, False) for n, d, t in cfg["SFX"]]
    if cfg.get("BED"): n, d, t = cfg["BED"]; jobs.append((n, d, t, True))
    client = ElevenLabs()
    def run(j):
        name, dur, text, bed = j
        rp = os.path.join(raw, name + ".pcm")
        best, bc = None, 1e9
        if os.path.exists(rp) and os.path.getsize(rp) > 0 and name not in only:
            best = open(rp, "rb").read()
        else:
            for k, infl in enumerate([0.6, 0.6, 0.4, 0.4, 0.4]):          # retry clipped takes, keep the cleanest
                b = b"".join(client.text_to_sound_effects.convert(text=text, duration_seconds=max(0.5, dur), prompt_influence=infl,
                                                                   model_id="eleven_text_to_sound_v2", output_format="pcm_44100"))
                n2 = len(b) // 2
                c = sum(1 for x in struct.unpack("<%dh" % n2, b[: n2 * 2]) if abs(x) >= 32700)
                if c < bc: best, bc = b, c
                if c <= 5: break
            open(rp, "wb").write(best)
        return process(out_dir, name, best, bed)[0]
    todo = [j for j in jobs if not only or j[0] in only]
    with cf.ThreadPoolExecutor(4) as ex:
        for line in ex.map(run, todo): print(line)

if __name__ == "__main__":
    main()
