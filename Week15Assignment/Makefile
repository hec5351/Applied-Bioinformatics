# Usage: make all
URL = https://data.biostarhandbook.com/data/rnaseq.airway.2026.tar.gz
SAMPLES = Ctrl_N61311 Ctrl_N052611 Ctrl_N080611 Ctrl_N061011 Dex_N61311 Dex_N052611 Dex_N080611 Dex_N061011
BAMS = $(SAMPLES:%=bam/%.bam)

# --- All definitions above this line. All code below this line ---

all: results/enrichment.png

# Download and unpack the reference, annotation and reads
data/design.csv:
	mkdir -p data
	curl -sSL $(URL) | tar xzf - -C data

# Build the genome index
index/genome.1.ht2: data/design.csv
	mkdir -p index
	hisat2-build -p 2 -q data/fasta/GRCh38.chr16.genome.fa index/genome

# Align the reads of one sample
bam/%.bam: index/genome.1.ht2
	mkdir -p bam
	hisat2 -p 2 -x index/genome -U data/fastq/$*_1.fq | samtools sort -o $@ -

# Count the reads per gene
results/counts.txt: $(BAMS)
	mkdir -p results
	featureCounts -a data/gtf/GRCh38.chr16.annotation.gtf -t exon -g gene_id -o $@ $(BAMS)

# Differential expression
results/de.csv: results/counts.txt src/de.R
	Rscript src/de.R

# Functional enrichment and plot
results/enrichment.png: results/de.csv src/enrich.R
	Rscript src/enrich.R

clean:
	rm -rf bam index results

.PHONY: all clean
