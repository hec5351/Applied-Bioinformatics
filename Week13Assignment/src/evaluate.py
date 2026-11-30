#!/usr/bin/env python3
"""Compare the known answer of the simulation with the differential expression results.

Usage:
    python3 src/evaluate.py --edger results/edger.csv --deseq2 results/deseq2.csv --out results

Each input CSV must have a gene id in the first column, a `status` column
(changed / unchanged, from the simulation), and an FDR column (named FDR or padj).
A `filter` column (pass / fail) is used when present. If FDR is empty (NA) the
gene was not tested and counts as "not significant".

Definitions (FDR cutoff 0.05 by default):
    TP  status = changed    and FDR <  cutoff
    FP  status = unchanged  and FDR <  cutoff
    TN  status = unchanged  and FDR >= cutoff
    FN  status = changed    and FDR >= cutoff
Only the standard library is used.
"""
import argparse
import csv
import math
import os

FDR_NAMES = ("FDR", "padj", "fdr", "qvalue")


def to_float(x):
    try:
        v = float(x)
        return None if math.isnan(v) else v
    except (TypeError, ValueError):
        return None


def read_results(path):
    with open(path, newline="") as fh:
        reader = csv.DictReader(fh)
        rows = list(reader)
        header = reader.fieldnames
    id_col = header[0]
    fdr_col = next((c for c in FDR_NAMES if c in header), None)
    if fdr_col is None or "status" not in header:
        raise SystemExit(f"{path}: need a 'status' column and one of {FDR_NAMES}")
    for r in rows:
        r["_id"] = r[id_col]
        r["_fdr"] = to_float(r[fdr_col])
        r["_changed"] = r["status"].strip().lower() == "changed"
    return rows, header


def confusion(rows, alpha, only_pass=False):
    tp = fp = tn = fn = 0
    for r in rows:
        if only_pass and r.get("filter", "pass") != "pass":
            continue
        called = r["_fdr"] is not None and r["_fdr"] < alpha
        if r["_changed"] and called:
            tp += 1
        elif r["_changed"]:
            fn += 1
        elif called:
            fp += 1
        else:
            tn += 1
    return tp, fp, tn, fn


def ratio(a, b):
    return a / b if b else float("nan")


def scores(tp, fp, tn, fn):
    """One number per formula; see the README for what each one rewards or punishes."""
    precision = ratio(tp, tp + fp)
    recall = ratio(tp, tp + fn)             # sensitivity, true positive rate
    specificity = ratio(tn, tn + fp)
    f1 = ratio(2 * tp, 2 * tp + fp + fn)
    denom = math.sqrt((tp + fp) * (tp + fn) * (tn + fp) * (tn + fn))
    mcc = ratio(tp * tn - fp * fn, denom)
    return {
        "precision": precision,
        "recall": recall,
        "specificity": specificity,
        "accuracy": ratio(tp + tn, tp + fp + tn + fn),
        "balanced_accuracy": (recall + specificity) / 2,
        "F1": f1,
        "MCC": mcc,
        "observed_FDR": ratio(fp, tp + fp),  # compare with the nominal 0.05
    }


def reason(r, alpha):
    """A short, rule-based hint on why the method made a wrong call: (category, detail)."""
    c, t = to_float(r.get("mean_control")), to_float(r.get("mean_treated"))
    true_l = to_float(r.get("true_log2FC"))
    est_l = to_float(r.get("logFC"))
    if r["_changed"]:  # false negative
        if r.get("filter") == "fail":
            return "failed coverage filter", "failed the coverage filter: too few reads to test"
        if true_l is not None and abs(true_l) < 1:
            return "small true effect", f"small true effect (|log2FC|={abs(true_l):.2f}) hidden by replicate noise"
        if c is not None and t is not None and max(c, t) < 30:
            return "low counts", f"low counts (means {c:.0f} vs {t:.0f}): Poisson noise leaves little power"
        return "high variability", "replicate variability too high for the observed difference"
    est = f"observed log2FC={est_l:.2f}" if est_l is not None else "observed difference"
    return "chance difference", f"no true change; replicates differ by chance ({est}); about 5% of calls are expected to be wrong"


def write_errors(rows, alpha, path, per_gene_cols):
    errors = []
    for r in rows:
        called = r["_fdr"] is not None and r["_fdr"] < alpha
        if r["_changed"] and not called:
            kind = "FN"
        elif not r["_changed"] and called:
            kind = "FP"
        else:
            continue
        errors.append((kind, r))
    # most interesting first: FP by smallest FDR, FN by highest mean expression
    errors.sort(key=lambda kr: (kr[0], kr[1]["_fdr"] if kr[0] == "FP" else
                                -(to_float(kr[1].get("mean_control")) or 0)
                                - (to_float(kr[1].get("mean_treated")) or 0)))
    cols = ["type"] + per_gene_cols + ["reason"]
    with open(path, "w", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["name"] + cols)
        for kind, r in errors:
            w.writerow([r["_id"], kind] + [r.get(c, "") for c in per_gene_cols] + [reason(r, alpha)[1]])
    return errors


def table(lines):
    return "\n".join(lines)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--edger", required=True)
    p.add_argument("--deseq2", required=True)
    p.add_argument("--out", default="results")
    p.add_argument("--alpha", type=float, default=0.05)
    p.add_argument("--top", type=int, default=5, help="number of FP and FN genes to print per method")
    a = p.parse_args()
    os.makedirs(a.out, exist_ok=True)

    methods = {"edgeR": read_results(a.edger), "DESeq2": read_results(a.deseq2)}
    out = []
    score_rows = []
    out.append(f"FDR cutoff: {a.alpha}\n")

    for name, (rows, header) in methods.items():
        cols = [c for c in ("status", "true_log2FC", "filter", "mean_control", "mean_treated",
                            "logFC", "PValue") if c in header]
        fdr_col = next(c for c in FDR_NAMES if c in header)
        cols.append(fdr_col)
        for subset, only_pass in (("all genes", False), ("tested genes only", True)):
            tp, fp, tn, fn = confusion(rows, a.alpha, only_pass)
            s = scores(tp, fp, tn, fn)
            score_rows.append({"method": name, "genes": subset, "TP": tp, "FP": fp, "TN": tn, "FN": fn, **s})
        errors = write_errors(rows, a.alpha, os.path.join(a.out, f"errors_{name.lower()}.csv"), cols)
        out.append(f"== {name}")
        for r in (x for x in score_rows if x["method"] == name):
            out.append(f"  {r['genes']:<18} TP={r['TP']:<5} FP={r['FP']:<5} TN={r['TN']:<5} FN={r['FN']:<5}")
        for kind in ("FP", "FN"):
            sel = [r for k, r in errors if k == kind][: a.top]
            out.append(f"  Examples of {kind} (full list in errors_{name.lower()}.csv):")
            for r in sel:
                est = to_float(r.get("logFC"))
                out.append(
                    f"    {r['_id']}  FDR={'NA' if r['_fdr'] is None else format(r['_fdr'], '.3g'):<8}"
                    f" true_log2FC={r.get('true_log2FC', '?'):<7} est_log2FC={'NA' if est is None else format(est, '.2f'):<6}"
                    f" means={r.get('mean_control', '?')[:6]}/{r.get('mean_treated', '?')[:6]}  {reason(r, a.alpha)[1]}")
        tally = {}
        for kind, r in errors:
            key = (kind, reason(r, a.alpha)[0])
            tally[key] = tally.get(key, 0) + 1
        out.append("  Why the errors happened (rule-based, see README):")
        for (kind, cat), n in sorted(tally.items()):
            out.append(f"    {kind}: {cat:<22} {n}")
        out.append("")

    # scores table
    fields = ["method", "genes", "TP", "FP", "TN", "FN", "precision", "recall", "specificity",
              "accuracy", "balanced_accuracy", "F1", "MCC", "observed_FDR"]
    with open(os.path.join(a.out, "scores.csv"), "w", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=fields)
        w.writeheader()
        for r in score_rows:
            w.writerow({k: (round(v, 4) if isinstance(v, float) else v) for k, v in r.items()})
    out.append("== Scores (all genes; unchanged genes that were not tested count as TN, changed ones as FN)")
    out.append("  " + "".join(f"{f:>18}" for f in ["method", "precision", "recall", "specificity", "F1", "MCC", "observed_FDR"]))
    for r in score_rows:
        if r["genes"] == "all genes":
            out.append("  " + f"{r['method']:>18}" + "".join(f"{r[k]:>18.3f}" for k in
                       ["precision", "recall", "specificity", "F1", "MCC", "observed_FDR"]))
    out.append("")

    # edgeR versus DESeq2
    e, d = methods["edgeR"][0], methods["DESeq2"][0]
    dmap = {r["_id"]: r for r in d}
    both = only_e = only_d = neither = 0
    pairs = []
    for r in e:
        o = dmap[r["_id"]]
        ce = r["_fdr"] is not None and r["_fdr"] < a.alpha
        cd = o["_fdr"] is not None and o["_fdr"] < a.alpha
        both += ce and cd
        only_e += ce and not cd
        only_d += cd and not ce
        neither += (not ce) and (not cd)
        le, ld = to_float(r.get("logFC")), to_float(o.get("logFC"))
        if le is not None and ld is not None:
            pairs.append((le, ld))
    n = len(pairs)
    mx, my = sum(x for x, _ in pairs) / n, sum(y for _, y in pairs) / n
    cov = sum((x - mx) * (y - my) for x, y in pairs)
    corr = cov / math.sqrt(sum((x - mx) ** 2 for x, _ in pairs) * sum((y - my) ** 2 for _, y in pairs))
    jacc = ratio(both, both + only_e + only_d)
    out.append("== edgeR vs DESeq2 (genes called significant)")
    out.append(f"  both={both}  only edgeR={only_e}  only DESeq2={only_d}  neither={neither}")
    out.append(f"  Jaccard overlap of the two call sets = {jacc:.3f}; correlation of log2FC estimates = {corr:.4f}")
    with open(os.path.join(a.out, "compare_methods.csv"), "w", newline="") as fh:
        w = csv.writer(fh)
        w.writerow(["both", "only_edgeR", "only_DESeq2", "neither", "jaccard", "logFC_correlation"])
        w.writerow([both, only_e, only_d, neither, round(jacc, 4), round(corr, 4)])
    text = table(out)
    with open(os.path.join(a.out, "evaluation.txt"), "w") as fh:
        fh.write(text + "\n")
    print(text)


if __name__ == "__main__":
    main()
