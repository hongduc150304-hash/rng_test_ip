#!/usr/bin/env python3
"""Khao sat Monte Carlo: bao dong gia va kha nang phat hien (cung quy tac so nguyen voi RTL)."""
import numpy as np, sys, json
from gen_thresholds import thresholds
from golden import W
LUT = np.array([min(max(max(map(len, bin(i)[2:].split('0'))), 1), 4)-1 for i in range(256)])
def decide(b, t):                      # b: (khoi, n) uint8
    n = b.shape[1]; S = b.sum(1, dtype=np.int64); V = 1+(b[:, 1:] != b[:, :-1]).sum(1, dtype=np.int64)
    c = LUT[np.packbits(b, axis=1)]; q = sum(w*(c == i).sum(1, dtype=np.int64)**2 for i, w in enumerate(W))
    s = abs(2*S-n); P = S*(n-S)
    return np.c_[s <= t['T_MONO'], (s < t['T_PRE']) & (abs(n*V-2*P)*n*256 <= t['K_RUNS']*P), q <= t['T_LRUN']]
def rate(b, t):
    d = ~decide(b, t); return [*d.mean(0), d.any(1).mean()]
def gen(rng, kind, p, m, n=1024):
    u = rng.random((m, n), dtype=np.float32)
    if kind == 'bias': return (u < p).astype(np.uint8)
    f = (u >= p); f[:, 0] = u[:, 0] < .5
    return (np.cumsum(f, 1) & 1).astype(np.uint8)
def xorshift(nb):
    x = 0x1ACFFC1D; o = np.empty(nb, np.uint8)
    for i in range(nb):
        x ^= (x << 13) & 0xffffffff; x ^= x >> 17; x ^= (x << 5) & 0xffffffff; o[i] = x >> 31
    return o
if __name__ == "__main__":
    rng = np.random.default_rng(1); T = {a: thresholds(10, a) for a in (.01, .001)}
    r = {}
    for a in T:
        r[f'fa{a}'] = np.mean([rate(gen(rng, 'bias', .5, 20000), T[a]) for _ in range(20)], 0).tolist()
        print("nguon ly tuong 400000 khoi, alpha", a, r[f'fa{a}'])
    X = xorshift(1024*20000).reshape(-1, 1024)
    for a in T:
        r[f'xs{a}'] = rate(X, T[a]); print("xorshift32 20000 khoi, alpha", a, r[f'xs{a}'])
    ps = [round(.5+.01*i, 2) for i in range(16)]; r['ps'] = ps
    for k in ('bias', 'corr'):
        r[k] = [rate(gen(rng, k, p, 5000), T[.001]) for p in ps]
        print(k); [print(p, np.round(q, 3)) for p, q in zip(ps, r[k])]
    json.dump(r, open('power.json', 'w'))
