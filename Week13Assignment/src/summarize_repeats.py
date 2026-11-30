#!/usr/bin/env python3
"""Summarize scores.csv from several simulation runs (one directory per seed).

Usage: python3 src/summarize_repeats.py runs/ > results/repeat_summary.csv
"""
import csv
import glob
import math
import os
import sys

runs = sorted(glob.glob(os.path.join(sys.argv[1], "seed*", "scores.csv")),
              key=lambda p: int(os.path.basename(os.path.dirname(p))[4:]))
metrics = ["TP", "FP", "TN", "FN", "precision", "recall", "F1", "MCC", "observed_FDR"]
data = {}
w = csv.writer(sys.stdout)
w.writerow(["seed", "method"] + metrics)
for path in runs:
    seed = os.path.basename(os.path.dirname(path))[4:]
    for r in csv.DictReader(open(path)):
        if r["genes"] != "all genes":
            continue
        w.writerow([seed, r["method"]] + [r[m] for m in metrics])
        data.setdefault(r["method"], []).append([float(r[m]) for m in metrics])
for method, vals in data.items():
    n = len(vals)
    mean = [sum(c) / n for c in zip(*vals)]
    sd = [math.sqrt(sum((x - m) ** 2 for x in c) / (n - 1)) if n > 1 else 0.0 for c, m in zip(zip(*vals), mean)]
    w.writerow(["mean", method] + [round(x, 4) for x in mean])
    w.writerow(["sd", method] + [round(x, 4) for x in sd])
