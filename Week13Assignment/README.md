# Evaluating edgeR and DESeq2 on simulated RNA-Seq data

## How to run

Requires GNU make, Python 3, and R with the Bioconductor packages `edgeR` and `DESeq2`.

```bash
make all        # simulate counts, run edgeR and DESeq2, evaluate (results in results/)
make repeat     # repeat with seeds 1..10 and summarize (results/repeat_summary.csv)
make reproduce  # check that the same seed gives identical results
make clean      # remove results/ and runs/
```

The default run uses seed 42, 5,000 genes, 3 replicates per group, and 10% of genes changed. Everything is in `results/` (see `evaluation.txt`, `scores.csv`, and `errors_edger.csv` / `errors_deseq2.csv` for every FP and FN).

## Scoring formulas

A gene counts as significant when FDR < 0.05. TP are changed genes that were called, FP are unchanged genes that were called, FN are changed genes that were missed, and TN are unchanged genes that were not called. Each formula below turns these four counts into one number between 0 and 1 (higher is better):

- **F1 = 2·TP / (2·TP + FP + FN)** measures how well the method finds the changed genes without calling unchanged ones. It is the harmonic mean of precision (the share of calls that are right, TP / (TP + FP)) and recall (the share of changed genes that were found, TP / (TP + FN)). It ignores TN, which is the largest group here.
- **MCC = (TP·TN − FP·FN) / sqrt((TP+FP)(TP+FN)(TN+FP)(TN+FN))** is the correlation between the true labels and the calls. It uses all four counts, so it is not inflated by the many unchanged genes. I trust it most. A value of 1 is perfect and 0 is no better than guessing.

Worked example, edgeR with seed 42 (TP 195, FP 12, TN 4488, FN 305): F1 = 2·195 / (2·195 + 12 + 305) = 390 / 707 = **0.552**, and MCC = (195·4488 − 12·305) / sqrt(207 · 500 · 4500 · 4793) = 871,500 / 1,494,100 = **0.583**. DESeq2 scores F1 **0.570** and MCC **0.597**. Accuracy is not a good choice here: calling nothing significant would already be 90% accurate, since 90% of the genes are unchanged. Precision, recall, specificity, accuracy, and observed FDR are also in `results/scores.csv`.

## How many TP, FP, TN, and FN did you get?

With seed 42 and FDR < 0.05, edgeR gave TP 195, FP 12, TN 4488, FN 305, and DESeq2 gave TP 205, FP 14, TN 4486, FN 295. Of the 500 changed genes, 74 had too few reads to be tested at all, which counts as FN.

## Do edgeR and DESeq2 produce the same results?

Nearly: the log2 fold changes are almost identical (correlation 0.9999) and 204 genes are called by both. DESeq2 calls 15 extra genes and edgeR 3, all close to the 0.05 cutoff.

## Which method seems to be more accurate?

Neither is clearly better: they trade sensitivity for error control. Averaged over 10 simulations, DESeq2 finds more of the changed genes (recall 0.42 vs 0.40, about 11 more TP) and has the higher F1 in 8 of 10 runs (0.581 vs 0.563). However, it also makes more false calls (15 FP vs 9), and 6.7% of its calls are wrong, above the 5% FDR we asked for, while edgeR's 4.1% stays below it. The MCC, which weighs both kinds of error, is almost the same (0.605 vs 0.597, less than the 0.015 spread between simulations). I would pick DESeq2 if finding more genes matters most, and edgeR if the list of calls must be reliable.

## If you rerun the simulation, do you get the same results?

With the same seed, yes: the files are byte-identical (`make reproduce`). With a different seed, the data change and so do the counts slightly (for example, seed 43 gives edgeR TP 209, FP 7 and DESeq2 TP 227, FP 17), but the overall pattern stays the same.

## FP and FN examples

Counts are for control 1, 2, 3 and treated 1, 2, 3.

- **FN, `gene_04412`** (changed, true log2FC +0.91, so about 1.9-fold up; normalized counts 2218, 3264, 1526 vs 2238, 1802, 3014): the three control replicates differ by more than 2-fold among themselves, and the treated mean equals the control mean, so the data look unchanged (estimated log2FC 0.08, FDR 0.98). The method decided correctly for the data it saw; with only 3 replicates this unlucky draw cannot be told apart from no change.
- **FP, `gene_04878`** (unchanged; counts 49, 114, 142 vs 22, 20, 34): by chance the controls came out high and the treated low, which looks like a 3-fold decrease (FDR 0.007 in edgeR, 0.004 in DESeq2). With 4,500 unchanged genes tested, some will look changed by chance, and FDR < 0.05 only promises that about 5% of the calls are wrong.
