# GO biological process enrichment of the differentially expressed genes
# (hypergeometric test, Benjamini-Hochberg correction), plus a dot plot.
# The background is every gene that was tested. Writes results/enrichment.csv and .png
suppressMessages({library(org.Hs.eg.db); library(GO.db)})

de <- read.csv("results/de.csv", row.names = 1)
de <- de[!is.na(de$padj), ]
de$entrez <- mapIds(org.Hs.eg.db, sub("\\..*", "", rownames(de)), "ENTREZID", "ENSEMBL")
de <- de[!is.na(de$entrez), ]

universe <- unique(de$entrez)
sig <- unique(de$entrez[de$padj < 0.05 & abs(de$log2FoldChange) >= 1])

# GO term -> genes (including genes of child terms), biological process only
go <- as.list(org.Hs.egGO2ALLEGS)
go <- go[mapIds(GO.db, names(go), "ONTOLOGY", "GOID") == "BP"]
go <- lapply(go, function(g) intersect(unique(g), universe))
go <- go[lengths(go) >= 10 & lengths(go) <= 500]

hits <- sapply(go, function(g) sum(g %in% sig))
size <- lengths(go)
p <- phyper(hits - 1, size, length(universe) - size, length(sig), lower.tail = FALSE)

out <- data.frame(ID = names(go),
                  Description = mapIds(GO.db, names(go), "TERM", "GOID"),
                  GeneRatio = hits / length(sig), Count = hits, BgSize = size,
                  p.adjust = p.adjust(p, "BH"))
out <- out[hits > 0, ]
out <- out[order(out$p.adjust), ]
write.csv(out, "results/enrichment.csv", row.names = FALSE)

# dot plot of the top 15 terms
top <- head(out[out$p.adjust < 0.05, ], 15)
top <- top[order(top$GeneRatio), ]
png("results/enrichment.png", width = 1400, height = 800, res = 150)
par(mar = c(4, 22, 2, 6))
cols <- colorRampPalette(c("red", "blue"))(100)[cut(top$p.adjust, 100, labels = FALSE)]
plot(top$GeneRatio, seq_len(nrow(top)), pch = 19, col = cols, cex = 0.6 + top$Count / 8,
     yaxt = "n", ylab = "", xlab = "Gene ratio (DE genes in term / all DE genes)",
     main = "GO biological process enrichment", sub = "color: adjusted p-value (red = smaller); size: number of DE genes in the term")
axis(2, seq_len(nrow(top)), substr(top$Description, 1, 45), las = 1, cex.axis = 0.8)
invisible(dev.off())

cat(length(sig), "DE genes of", length(universe), "tested;", sum(out$p.adjust < 0.05), "enriched GO terms\n")
