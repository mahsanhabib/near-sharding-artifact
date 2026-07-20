#!/usr/bin/env bash
# End-to-end demo on SYNTHETIC data (proves the pipeline runs without BigQuery).
# Real use: skip step 0, put your query-output CSVs in $DATA (see data/README.md),
# and run steps 1-5.
set -euo pipefail
cd "$(dirname "$0")"

DATA="${1:-../data/example}"
FIGS="${2:-../figures/example}"
mkdir -p "$DATA" "$FIGS"

echo "0/5  generating synthetic example data ..."
python make_example_data.py --data-dir "$DATA"
echo "1/5  activity_distribution.py ..."
python activity_distribution.py --data-dir "$DATA"
echo "2/5  derive_metrics.py ..."
python derive_metrics.py --data-dir "$DATA"
echo "3/5  heatmap.py ..."
python heatmap.py --data-dir "$DATA" --fig-dir "$FIGS"
echo "4/5  plot_ccdf.py ..."
python plot_ccdf.py --data-dir "$DATA" --fig-dir "$FIGS"
echo "5/5  load_latency_correlation.py ..."
python load_latency_correlation.py --data-dir "$DATA" --fig-dir "$FIGS"

echo
echo "Done. Metrics in $DATA/derived_*.csv ; figures in $FIGS/"
