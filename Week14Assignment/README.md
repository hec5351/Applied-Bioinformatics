### PCA plot and heatmap

Data: RNA-seq counts for 2,928 S. aureus USA300 genes, 3 replicates each of groups NT and NaP (data/, from the instructor).

Instructions to run:
```bash
pixi run all
```

This runs two R scripts and writes results/pca.png and results/heatmap.png

src/de.R: drops genes with fewer than 5 reads in 3 samples, runs DESeq2, and writes DE results.
src/plot.R: PCA of the 500 most variable genes and a heatmap of the 514 genes.

## Comparison with my code and the instructor's code:

| | Instructor: Raw Counts | Instructor: FDR <= 0.05 | Mine |
| :--- | :--- | :--- | :--- |
| genes drawn | 2673 | 870| 514 |
| Normalized | no | yes | yes |
| Result | groups split | clean two-block pattern | clean two-block pattern |

On raw counts the instructor's script draws every gene that varies at all, including thousands of low-count genes, and the picture is mostly noise. It is meant to be given normalized counts with an FDR column, and then it works well. Mine adds a fold-change cutoff, which drops 356 genes that are statistically significant but change less than 2-fold, and uses log2 counts so a few very abundant genes do not dominate the z-scores.

## Improvements:

Compared with a plain plot of all genes on raw counts, this version removes genes that are essentially not expressed. It is normalized with DESeq2 size factors. Total reads are similar across samples (0.72-0.80 M reads), but the size factors are about 0.85 for NT and 1.2 for NaP, so raw counts are biased. It also uses only the most variable genes for the PCA, and shows the percent variance on the axes.

## What the plots show:

PC1 explains 85.5% of the variance and cleanly separates NT (left) from NaP (right). Replicates of each group sit together. PC2 (7.0%) is small and mostly driven by NT3, which is slightly separated from NT1 and NT2.

Of 514 DE genes, 292 are higher in NT and 222 are higher in NaP. Within each group, the three replicates agree, and the two groups show opposite patterns.

The group difference is large and drives almost all of the variation. The replicates agree, and hundreds of genes change consistently. The caveats are that there are only three replicates per group and that NT3 is a mild outlier (on PC2 only), which does not change the conclusion.
