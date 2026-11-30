## Evaluating edgeR and DESeq2 on simulated RNA-Seq Data

#### run instructions:
```bash
make all        # simulate counts, run edgeR and DESeq2, evaluate (results in results/)
make repeat     # repeat with seeds 1..10 and summarize (results/repeat_summary.csv)
make reproduce  # check that the same seed gives identical results
make clean      # remove results/ and runs/
```
The default run uses seed 42, 5,000 genes, 3 replicates per group, and 10% of genes changed.

## How many TP, FP, TN, and FN did you get?
With seed 42 and FDR < 0.05, edgeR gave TP 195, FP 12, TN 4488, FN 305. DESeq2 gave TP 205, FP 14, TN 4486, FN 295. Of the 500 changed genes, 74 had too few reads to be tested. 

## Scoring Formula
I asked Claude to help me create a scoring formula:

"A gene counts as significant when FDR < 0.05. TP are changed genes that were called, FP are unchanged genes that were called, FN are changed genes that were missed, and TN are unchanged genes that were not called. Each formula below turns these four counts into one number between 0 and 1 (higher is better):  


F1 = 2·TP / (2·TP + FP + FN) measures how well the method finds the changed genes without calling unchanged ones. It is the harmonic mean of precision (the share of calls that are right, TP / (TP + FP)) and recall (the share of changed genes that were found, TP / (TP + FN)). It ignores TN, which is the largest group here.  


MCC = (TP·TN − FP·FN) / sqrt((TP+FP)(TP+FN)(TN+FP)(TN+FN)) is the correlation between the true labels and the calls. It uses all four counts, so it is not inflated by the many unchanged genes. I trust it most. A value of 1 is perfect and 0 is no better than guessing."

## Which method is the most accurate?
Neither is clearly better. I would pick DESeq2 if finding more genes matters most, and edgeR if the list of calls must be reliable.

## If you rerun the simulation, do you get the same results?
I get the same results with the same seed. With a different seed, the data change slightly.

## FP and FN examples
#### FN: gene_04412 
(changed, true log2FC +0.91, so about 1.9-fold up; normalized counts 2218, 3264, 1526 vs 2238, 1802, 3014): the three control replicates differ by more than 2-fold among themselves, and the treated mean equals the control mean, so the data look unchanged (estimated log2FC 0.08, FDR 0.98). The method decided correctly for the data it saw; with only 3 replicates, this draw cannot be told apart from no change.

#### FP: gene_04878
(unchanged; counts 49, 114, 142 vs 22, 20, 34): by chance the controls came out high and the treated low, which looks like a 3-fold decrease (FDR 0.007 in edgeR, 0.004 in DESeq2). With 4,500 unchanged genes tested, some will look changed by chance, and FDR < 0.05 only promises that about 5% of the calls are wrong.
