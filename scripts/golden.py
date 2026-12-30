#!/usr/bin/env python3
"""Mo hinh chuan (so thuc, theo cong thuc P-value cua SP 800-22).
 python golden.py            : kiem tra vet can nguong so nguyen + sinh vector cho tb_golden.v"""
import numpy as np, math, os
from scipy.special import erfc, gammaincc
from gen_thresholds import thresholds, PI
W = [round(4096/p) for p in PI]

def stats(b):
    b = np.asarray(b); n = len(b)
    S = int(b.sum()); V = 1 + int((b[1:] != b[:-1]).sum())
    v = [0]*4
    for seg in b.reshape(-1, 8):
        v[min(max(max(map(len, "".join(map(str, seg)).split("0"))), 1), 4)-1] += 1
    e = np.flatnonzero(np.r_[True, b[1:] != b[:-1], True])
    return S, V, v, int(np.diff(e).max())

def pvalues(n, S, V, v):
    pm = erfc(abs(2*S-n)/math.sqrt(2*n)); pi = S/n
    pr = 0.0 if abs(pi-.5) >= 2/math.sqrt(n) else erfc(abs(V-2*n*pi*(1-pi))/(2*math.sqrt(2*n)*pi*(1-pi)))
    N = n//8; x = sum((vi-N*p)**2/(N*p) for vi, p in zip(v, PI))
    return pm, pr, gammaincc(1.5, x/2)

def integer(n, S, V, v, t):
    P = S*(n-S); s = abs(2*S-n)
    return (s <= t['T_MONO'],
            s < t['T_PRE'] and abs(n*V-2*P)*n*256 <= t['K_RUNS']*P,
            sum(w*x*x for w, x in zip(W, v)) <= t['T_LRUN'])

def exhaustive(k):
    n = 1 << k; N = n//8
    for a in (.01, .001):
        t = thresholds(k, a); S = np.arange(n+1); s = abs(2*S-n)
        bad_m = int(((erfc(s/math.sqrt(2*n)) >= a) != (s <= t['T_MONO'])).sum())
        S, V = np.meshgrid(np.arange(1, n), np.arange(1, n+1), indexing='ij')
        P = S*(n-S); pi = S/n; pre = abs(pi-.5) < 2/math.sqrt(n)
        f = pre & (erfc(abs(V-2*n*pi*(1-pi))/(2*math.sqrt(2*n)*pi*(1-pi))) >= a)
        g = (abs(2*S-n) < t['T_PRE']) & (abs(n*V-2*P)*n*256 <= t['K_RUNS']*P)
        bad_r = int((f != g).sum()); tot_r = f.size
        v0, v1, v2 = np.meshgrid(*[np.arange(N+1)]*3, indexing='ij')
        m = v0+v1+v2 <= N; vv = [v0[m], v1[m], v2[m]]; vv.append(N-sum(vv))
        x = sum((vi-N*p)**2/(N*p) for vi, p in zip(vv, PI))
        f = gammaincc(1.5, x/2) >= a
        g = sum(w*vi.astype(np.int64)**2 for w, vi in zip(W, vv)) <= t['T_LRUN']
        print(f"n={n} alpha={a}: sai lech monobit {bad_m}/{n+1}, runs {bad_r}/{tot_r}, longest {int((f!=g).sum())}/{f.size}")

def source(rng, kind, n):
    u = rng.random(n)
    if kind == 0: return (u < .5).astype(int)
    if kind == 1: return (u < .54).astype(int)          # lech
    b = np.empty(n, int); b[0] = u[0] < .5              # tuong quan
    flip = u >= (.54 if kind == 2 else .46)
    return (b[0] + np.r_[0, np.cumsum(flip[1:])]) % 2

if __name__ == "__main__":
    for k in (7, 10): exhaustive(k)
    ex = "11001100000101010110110001001100111000000000001001001101010100010001001111010110100000001101011111001100111001101101100010110010"
    b = np.array(list(map(int, ex))); S, V, v, m = stats(b)
    print("Vi du NIST n=128:", S, V, v, m, [round(float(p), 6) for p in pvalues(128, S, V, v)])
    here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tb")
    rng = np.random.default_rng(2026); T = [thresholds(10, a) for a in (.01, .001)]
    cnt = np.zeros((2, 3), int); NB = 4000; tot = [0, 0]
    with open(here+"/golden_bits.hex", "w") as fb, open(here+"/golden_exp.txt", "w") as fe:
        for i in range(NB):
            b = source(rng, i % 4, 1024); al = int(rng.integers(2))
            S, V, v, m = stats(b)
            d = [int(p >= (.01, .001)[al]) for p in pvalues(1024, S, V, v)]
            assert tuple(d) == tuple(map(int, integer(1024, S, V, v, T[al])))
            tot[al] += 1; cnt[al] += 1-np.array(d)
            fb.write(f"{int(''.join(map(str, b)), 2):0256x}\n")
            fe.write(" ".join(map(str, [al, S, V, *v, m, *d]))+"\n")
    print("Vector:", NB, "khoi; so khoi theo alpha", tot, "so lan truot (mono, runs, longest):", cnt.tolist())
