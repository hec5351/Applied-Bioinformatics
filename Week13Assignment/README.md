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
With seed 42 and FDR < 0.05, edgeR gave TP 195, FP 12, TN 4488, FN 305. DESeq2 gave TP 205, FP 14, TN 4486, FN 295. Of the 500 changed genes, 74 had too few reads to be tested at all. 

## Which method is the most accurate?


## If you rerun the simulation, do you get the same results?
I get the same results with the same seed. With a different seed, the data change slightly.

