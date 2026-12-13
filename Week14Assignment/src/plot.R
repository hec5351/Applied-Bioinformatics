# PCA plot and heatmap of the differentially expressed genes.
design <- read.csv("data/design.csv", row.names = "sample")
norm <- as.matrix(read.csv("results/norm.csv", row.names = 1))
de <- read.csv("results/de.csv", row.names = 1)

# PCA on the 500 most variable genes
top <- norm[order(apply(norm, 1, var), decreasing = TRUE)[1:500], ]
pca <- prcomp(t(top))
pct <- 100 * pca$sdev^2 / sum(pca$sdev^2)

png("results/pca.png", width = 900, height = 750, res = 150)
plot(pca$x[, 1], pca$x[, 2], pch = 19, cex = 2, col = design[rownames(pca$x), "color"],
     xlim = c(-30, 30), xlab = sprintf("PC1 (%.1f%%)", pct[1]), ylab = sprintf("PC2 (%.1f%%)", pct[2]))
text(pca$x[, 1], pca$x[, 2], rownames(pca$x), pos = c(4, 1, 3, 3, 3, 1))
invisible(dev.off())

# heatmap of genes with padj < 0.05 and |log2FC| >= 1, scaled per gene
sig <- rownames(de)[!is.na(de$padj) & de$padj < 0.05 & abs(de$log2FoldChange) >= 1]
z <- t(scale(t(norm[sig, ])))

png("results/heatmap.png", width = 1000, height = 1000, res = 150)
heatmap(z, Colv = NA, scale = "none", labRow = NA,
        col = colorRampPalette(c("blue", "white", "red"))(50),
        ColSideColors = design[colnames(z), "color"])
invisible(dev.off())

cat(length(sig), "DE genes; PC1", round(pct[1], 1), "%, PC2", round(pct[2], 1), "%\n")
