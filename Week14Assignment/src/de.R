# Differential expression (NaP vs NT) with DESeq2.
# Writes results/de.csv and results/norm.csv (normalized log2 counts).
suppressMessages(library(DESeq2))

design <- read.csv("data/design.csv", row.names = "sample")
counts <- read.csv("data/counts.csv", row.names = "id")
counts <- counts[, rownames(design)]

# keep genes with at least 5 reads in at least 3 samples
counts <- counts[rowSums(counts >= 5) >= 3, ]

design$group <- factor(design$group, levels = c("NT", "NaP"))
dds <- DESeqDataSetFromMatrix(as.matrix(counts), design, ~ group)
dds <- DESeq(dds, quiet = TRUE)

res <- as.data.frame(results(dds, contrast = c("group", "NaP", "NT")))
write.csv(res[order(res$padj), ], "results/de.csv")

norm <- log2(counts(dds, normalized = TRUE) + 1)
write.csv(norm, "results/norm.csv")
