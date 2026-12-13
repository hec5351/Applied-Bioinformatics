# Usage: make all
# Data: the instructor's design and count matrix are in data/. Set the URLs to download them again.
DESIGN_URL =
COUNTS_URL =

# --- All definitions above this line. All code below this line ---

all: results/pca.png

results/pca.png: results/de.csv src/plot.R
	Rscript src/plot.R

results/de.csv: data/counts.csv data/design.csv src/de.R
	mkdir -p results
	Rscript src/de.R

download:
	mkdir -p data
	curl -fsSL "$(DESIGN_URL)" -o data/design.csv
	curl -fsSL "$(COUNTS_URL)" -o data/counts.csv

clean:
	rm -rf results

.PHONY: all download clean
