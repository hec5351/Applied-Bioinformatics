#!/usr/bin/env Rscript
# Differential expression with DESeq2 (Wald test).
# Usage: Rscript src/deseq2.r COUNTS DESIGN TRUTH OUT_CSV MIN_COUNT MIN_SAMPLES
suppressPackageStartupMessages(library(DESeq2))
script_dir <- dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]))
source(file.path(script_dir, "common.r"))

a   <- commandArgs(trailingOnly = TRUE)
inp <- load_inputs(a[1], a[2], a[3])
pass <- coverage_filter(inp$counts, as.numeric(a[5]), as.integer(a[6]))

coldata <- data.frame(group = inp$group, row.names = colnames(inp$counts))
dds <- DESeqDataSetFromMatrix(inp$counts[pass, ], colData = coldata, design = ~ group)
dds <- DESeq(dds, quiet = TRUE)
# Independent filtering is switched off: our own coverage filter above does that job,
# so both methods test exactly the same genes.
res <- results(dds, contrast = c("group", "treated", "control"), independentFiltering = FALSE)

out <- build_output(inp, pass, setNames(res$log2FoldChange, rownames(res)),
                    res$pvalue, res$padj)
write.csv(out, a[4], row.names = FALSE, quote = FALSE)
cat(sprintf("DESeq2: tested %d of %d genes, %d with FDR < 0.05\n",
            sum(pass), length(pass), sum(out$FDR < 0.05, na.rm = TRUE)))
