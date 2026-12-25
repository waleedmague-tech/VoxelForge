import os, struct, wave, math, sys
D = sys.argv[1]
for f in sorted(os.listdir(os.path.join(D, "raw"))):
    pcm = open(os.path.join(D, "raw", f), "rb").read()
    n = len(pcm)//2; st = struct.unpack("<%dh" % n, pcm[:n*2])
    clip = sum(1 for x in st if abs(x) >= 32700)
    w = wave.open(os.path.join(D, f.replace(".pcm", ".wav"))); fr = w.readframes(w.getnframes()); m = struct.unpack("<%dh" % (len(fr)//2), fr)
    rms = math.sqrt(sum(x*x for x in m)/len(m)) / 32767
    win = 441; loud = [math.sqrt(sum(x*x for x in m[i:i+win])/win)/32767 for i in range(0, len(m)-win, win)]
    quiet = sum(1 for v in loud if v < 0.01) / max(1, len(loud))
    print(f"{f[:-4]:10s} rawlen={n/2/44100:.2f}s clipped={clip:4d} rms={20*math.log10(rms+1e-9):6.1f}dB quietFrac={quiet:.2f}")
