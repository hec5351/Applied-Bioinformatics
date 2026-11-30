# Shared helpers for edger.r and deseq2.r, so both methods see identical inputs.

load_inputs <- function(counts_f, design_f, truth_f) {
  counts <- as.matrix(read.csv(counts_f, row.names = 1, check.names = FALSE))
  design <- read.csv(design_f, stringsAsFactors = FALSE)
  truth  <- read.csv(truth_f, stringsAsFactors = FALSE)
  group  <- factor(design$group[match(colnames(counts), design$sample)],
                   levels = c("control", "treated"))
  stopifnot(!any(is.na(group)), identical(truth$name, rownames(counts)))
  list(counts = counts, group = group, truth = truth)
}

# Coverage filter: a gene PASSES if at least `min_samples` samples have
# `min_count` or more reads. Genes that fail are not tested at all.
coverage_filter <- function(counts, min_count, min_samples) {
  rowSums(counts >= min_count) >= min_samples
}

# Assemble the output table for ALL genes (FDR is NA for genes that fail the filter).
build_output <- function(inp, pass, logFC, PValue, FDR) {
  counts <- inp$counts
  out <- data.frame(
    name         = rownames(counts),
    status       = inp$truth$status,
    true_log2FC  = inp$truth$true_log2FC,
    filter       = ifelse(pass, "pass", "fail"),
    mean_control = rowMeans(counts[, inp$group == "control", drop = FALSE]),
    mean_treated = rowMeans(counts[, inp$group == "treated", drop = FALSE]),
    logFC = NA_real_, PValue = NA_real_, FDR = NA_real_,
    stringsAsFactors = FALSE
  )
  idx <- match(names(logFC), out$name)
  out$logFC[idx]  <- logFC
  out$PValue[idx] <- PValue
  out$FDR[idx]    <- FDR
  cbind(out, counts)
}
