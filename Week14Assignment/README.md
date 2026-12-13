PCA plot and heatmap

Data: RNA-seq counts for 2,928 S. aureus USA300 genes, 3 replicates each of groups NT and NaP (data/, from the instructor).

Instructions to run:
```bash
pixi run all
```

This runs two R scripts and writes results/pca.png and results/heatmap.png

src/de.R: drops genes with fewer than 5 reads in 3 samples, runs DESeq2, and writes DE results.
src/plot.R: PCA of the 500 most variable genes and a heatmap of the 514 genes.

Comparison with my code and the instructor's code:


| | Instructor: Raw Counts | Instructor: FDR <= 0.05 | Mine |
| :--- | :--- | :--- | :--- |
| genes drawn | 2673 | 870| 514 |
| Normalized | no | yes | yes |
| Result | groups split | clean two-block pattern | clean two-block pattern |


What the plots show:

PCA. PC1 explains 85.5% of the variance and cleanly separates NT (left) from NaP (right). Replicates of each group sit together. PC2 (7.0%) is small and mostly NT3, which is a bit apart from NT1 and NT2.

Heatmap. Of 514 DE genes, 292 are higher in NT and 222 higher in NaP. Within each group the three replicates agree, and the two groups show opposite patterns.

Successful and robust? Yes. The group difference is large and drives almost all of the variation, the replicates agree, and hundreds of genes change consistently. The caveats are that there are only three replicates per group and that NT3 is a mild outlier (on PC2 only), which does not change the conclusion.
