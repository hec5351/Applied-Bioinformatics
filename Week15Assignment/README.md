## Instructions:

```bash
pixi run all
```

## Output:


| Step | Tool | Output |
| :--- | :--- | :--- |
| Index and align | HISAT2, samtools | bam file |
| count reads per gene | featureCounts | results/counts.txt |
| differential expression | DESeq2 | results/de.csv |
| GO enrichment/plot | hypergeometric test | results/enrichment.csv, results/enrichment.png |

## Key Results:

CRISPLD2 is differentially expressed. This reproduces the paper's findings.   


20 genes are differentially expressed out of 588 tested on chromosome 16: 13 up and 7 down.

18 GO terms are enriched.  
