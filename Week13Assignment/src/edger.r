#!/usr/bin/env Rscript
# Differential expression with edgeR (quasi-likelihood F test).
# Usage: Rscript src/edger.r COUNTS DESIGN TRUTH OUT_CSV MIN_COUNT MIN_SAMPLES
suppressPackageStartupMessages(library(edgeR))
script_dir <- dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE)[1]))
source(file.path(script_dir, "common.r"))

a   <- commandArgs(trailingOnly = TRUE)
inp <- load_inputs(a[1], a[2], a[3])
pass <- coverage_filter(inp$counts, as.numeric(a[5]), as.integer(a[6]))

y   <- DGEList(counts = inp$counts[pass, ], group = inp$group)
y   <- calcNormFactors(y)
mm  <- model.matrix(~ inp$group)
y   <- estimateDisp(y, mm)
fit <- glmQLFit(y, mm)
tt  <- topTags(glmQLFTest(fit, coef = 2), n = Inf, sort.by = "none")$table

out <- build_output(inp, pass, setNames(tt$logFC, rownames(tt)),
                    tt$PValue, tt$FDR)
write.csv(out, a[4], row.names = FALSE, quote = FALSE)
cat(sprintf("edgeR: tested %d of %d genes, %d with FDR < 0.05\n",
            sum(pass), length(pass), sum(out$FDR < 0.05, na.rm = TRUE)))
