# Evaluate a differential expression analysis against a simulation with a known answer.
#
#   make all         # simulate, run edgeR and DESeq2, evaluate
#   make repeat      # repeat the whole thing for several seeds and summarize
#   make reproduce   # check that the same seed gives byte-identical results

# Simulation parameters
SEED = 42
NGENES = 5000
REPS = 3
FRAC = 0.1

# Coverage filter: a gene is tested if at least MIN_SAMPLES samples have MIN_COUNT or more reads
MIN_COUNT = 10
MIN_SAMPLES = 3

# FDR cutoff used to call a gene significant
ALPHA = 0.05

# Number of seeds for "make repeat"
REPEATS = 10

# Output directory (overridden by "make repeat")
OUT = results

# Programs
RSCRIPT = Rscript
PYTHON = python3

COUNTS = $(OUT)/counts.csv
DESIGN = $(OUT)/design.csv
TRUTH = $(OUT)/truth.csv
EDGER = $(OUT)/edger.csv
DESEQ2 = $(OUT)/deseq2.csv

# --- All definitions above this line. All code below this line ---

usage:
	@echo "make all         # simulate, run edgeR and DESeq2, evaluate"
	@echo "make simulate    # only the simulation"
	@echo "make edger       # only edgeR"
	@echo "make deseq2      # only DESeq2"
	@echo "make evaluate    # only the evaluation (needs edger.csv and deseq2.csv)"
	@echo "make repeat      # $(REPEATS) simulations with seeds 1..$(REPEATS), then summarize"
	@echo "make reproduce   # same seed twice: are the results identical?"
	@echo "make clean       # remove results and runs"
	@echo "Options: SEED=$(SEED) NGENES=$(NGENES) REPS=$(REPS) FRAC=$(FRAC) MIN_COUNT=$(MIN_COUNT) ALPHA=$(ALPHA)"

all: evaluate

# The simulation writes counts.csv, design.csv and truth.csv in one go.
simulate: $(COUNTS)

$(COUNTS): src/simulate_counts.r
	mkdir -p $(OUT)
	$(RSCRIPT) src/simulate_counts.r $(OUT) $(SEED) $(NGENES) $(REPS) $(FRAC)

edger: $(EDGER)

$(EDGER): $(COUNTS) src/edger.r src/common.r
	$(RSCRIPT) src/edger.r $(COUNTS) $(DESIGN) $(TRUTH) $@ $(MIN_COUNT) $(MIN_SAMPLES)

deseq2: $(DESEQ2)

$(DESEQ2): $(COUNTS) src/deseq2.r src/common.r
	$(RSCRIPT) src/deseq2.r $(COUNTS) $(DESIGN) $(TRUTH) $@ $(MIN_COUNT) $(MIN_SAMPLES)

# TP, FP, TN, FN, scores, example errors, and edgeR versus DESeq2.
evaluate: $(EDGER) $(DESEQ2) src/evaluate.py
	$(PYTHON) src/evaluate.py --edger $(EDGER) --deseq2 $(DESEQ2) --out $(OUT) --alpha $(ALPHA)

# Run the whole pipeline for seeds 1..REPEATS, each in its own directory.
repeat:
	rm -rf runs
	mkdir -p runs results
	for s in $$(seq 1 $(REPEATS)); do \
		$(MAKE) --no-print-directory OUT=runs/seed$$s SEED=$$s evaluate > /dev/null || exit 1; \
	done
	$(PYTHON) src/summarize_repeats.py runs > results/repeat_summary.csv
	@cat results/repeat_summary.csv

# Same seed twice must give identical files; a different seed must not.
reproduce:
	rm -rf runs/same_a runs/same_b runs/other
	$(MAKE) --no-print-directory OUT=runs/same_a SEED=$(SEED) evaluate > /dev/null
	$(MAKE) --no-print-directory OUT=runs/same_b SEED=$(SEED) evaluate > /dev/null
	$(MAKE) --no-print-directory OUT=runs/other SEED=$$(( $(SEED) + 1 )) evaluate > /dev/null
	cmp runs/same_a/edger.csv runs/same_b/edger.csv && cmp runs/same_a/deseq2.csv runs/same_b/deseq2.csv && echo "Same seed ($(SEED)): identical results."
	@if cmp -s runs/same_a/edger.csv runs/other/edger.csv; then echo "Different seed: identical (unexpected)"; else echo "Different seed ($$(( $(SEED) + 1 ))): results differ."; fi
	@echo "Scores with seed $(SEED):"; cut -d, -f1,2,3,4,5,6,12,13 runs/same_a/scores.csv | grep -v "tested genes only"
	@echo "Scores with seed $$(( $(SEED) + 1 )):"; cut -d, -f1,2,3,4,5,6,12,13 runs/other/scores.csv | grep -v "tested genes only"

clean:
	rm -rf results runs

# If a recipe fails, delete the half-written output so make does not treat it as finished.
.DELETE_ON_ERROR:

.PHONY: usage all simulate edger deseq2 evaluate repeat reproduce clean
