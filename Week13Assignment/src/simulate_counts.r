#!/usr/bin/env Rscript
# Simulate RNA-Seq counts with a KNOWN answer.
#
# Usage: Rscript src/simulate_counts.r OUT_DIR SEED N_GENES N_REPS FRAC_CHANGED
#
# Writes OUT_DIR/counts.csv  (genes x samples, raw counts)
#        OUT_DIR/design.csv  (sample, group)
#        OUT_DIR/truth.csv   (name, status, true_log2FC)
#
# Model: negative binomial counts. Each gene has a base mean (log-normal, so
# many genes have low counts), a dispersion that grows as the mean shrinks,
# and each sample has its own library size. A fraction of the genes is changed
# between the two groups, by a random log2 fold change of at least 0.5.

args    <- commandArgs(trailingOnly = TRUE)
out_dir <- args[1]
seed    <- as.integer(args[2])
n_genes <- as.integer(args[3])
n_reps  <- as.integer(args[4])
frac    <- as.numeric(args[5])

set.seed(seed)
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

genes  <- sprintf("gene_%05d", seq_len(n_genes))
mu     <- exp(rnorm(n_genes, mean = log(50), sd = 1.5))             # base mean
disp   <- (0.08 + 1.0 / mu) * exp(rnorm(n_genes, 0, 0.3))           # NB dispersion
status <- rep("unchanged", n_genes)
lfc    <- numeric(n_genes)

changed         <- sample(n_genes, round(frac * n_genes))
status[changed] <- "changed"
lfc[changed]    <- sample(c(-1, 1), length(changed), replace = TRUE) *
                   (0.5 + rexp(length(changed), rate = 1))          # |log2FC| >= 0.5

samples <- c(paste0("control_", seq_len(n_reps)), paste0("treated_", seq_len(n_reps)))
group   <- rep(c("control", "treated"), each = n_reps)
libsize <- runif(length(samples), 0.8, 1.25)                        # library size factors

counts <- sapply(seq_along(samples), function(j) {
  fold <- if (group[j] == "treated") 2^lfc else rep(1, n_genes)   # per-gene fold change
  m <- mu * libsize[j] * fold
  rnbinom(n_genes, mu = m, size = 1 / disp)
})
dimnames(counts) <- list(genes, samples)

write.csv(counts, file.path(out_dir, "counts.csv"), quote = FALSE)
write.csv(data.frame(sample = samples, group = group),
          file.path(out_dir, "design.csv"), row.names = FALSE, quote = FALSE)
write.csv(data.frame(name = genes, status = status, true_log2FC = round(lfc, 4)),
          file.path(out_dir, "truth.csv"), row.names = FALSE, quote = FALSE)
cat(sprintf("simulated %d genes, %d samples, %d changed (seed %d)\n",
            n_genes, length(samples), length(changed), seed))
