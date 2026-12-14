# Differential expression, Dex vs Ctrl, with DESeq2. Cell type is a blocking factor.
# Writes results/de.csv
suppressMessages({library(DESeq2); library(org.Hs.eg.db)})

design <- read.csv("data/design.csv", row.names = "sample")

# featureCounts table: first 6 columns are annotation, then one column per sample
fc <- read.table("results/counts.txt", header = TRUE, sep = "\t", comment.char = "#", row.names = 1)
counts <- fc[, -(1:5)]
colnames(counts) <- sub("\\.bam$", "", sub("^bam\\.", "", colnames(counts)))
counts <- counts[rowSums(counts) >= 10, rownames(design)]

design$group <- factor(design$group, levels = c("Ctrl", "Dex"))
design$celltype <- factor(design$celltype)
dds <- DESeqDataSetFromMatrix(as.matrix(counts), design, ~ celltype + group)
dds <- DESeq(dds, quiet = TRUE)

res <- as.data.frame(results(dds, contrast = c("group", "Dex", "Ctrl")))
res$symbol <- mapIds(org.Hs.eg.db, sub("\\..*", "", rownames(res)), "SYMBOL", "ENSEMBL")
write.csv(res[order(res$padj), ], "results/de.csv")
