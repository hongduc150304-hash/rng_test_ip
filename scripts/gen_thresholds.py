#!/usr/bin/env python3
"""Sinh nguong so nguyen cho rng_test_ip. Dung: python gen_thresholds.py [LOG2N]"""
import sys, math
from scipy.special import erfcinv
from scipy.stats import chi2
PI = (0.2148, 0.3672, 0.2305, 0.1875)          # SP 800-22 muc 2.4, M=8, K=3

def thresholds(log2n, alpha):
    n = 1 << log2n; N = n // 8; c = erfcinv(alpha)
    return dict(T_MONO=math.floor(c*math.sqrt(2*n)),
                T_PRE=math.ceil(4*math.sqrt(n)),
                K_RUNS=round(2*math.sqrt(2*n)*c*256),
                T_LRUN=math.floor(N*(N+chi2.isf(alpha, 3))*4096))

if __name__ == "__main__":
    k = int(sys.argv[1]) if len(sys.argv) > 1 else 10
    assert 7 <= k <= 12, "LOG2N phai trong 7..12"
    print("W =", [round(4096/p) for p in PI])
    print(f".LOG2N({k}), .T_PRE({thresholds(k,.01)['T_PRE']}),")
    for s, a in (("A", .01), ("B", .001)):
        t = thresholds(k, a)
        print(f".T_MONO_{s}({t['T_MONO']}), .K_RUNS_{s}({t['K_RUNS']}), .T_LRUN_{s}(36'd{t['T_LRUN']}),  // alpha={a}")
