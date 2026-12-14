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

