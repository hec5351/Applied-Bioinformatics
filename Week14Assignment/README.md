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
