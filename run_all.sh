#!/usr/bin/env bash
# Re-run the whole analysis from the raw data, in order.
# Writes data/processed/*.csv, results/*.xlsx, results/tables/*.csv and results/figures/*.png.
# Optional: pass --report to also rebuild report/report.pdf (needs pdflatex).
set -euo pipefail
cd "$(dirname "$0")/notebooks"
for nb in 01_H1_stocks_as_hedges.ipynb 02_H2_basis_risk.ipynb; do
  echo "Running $nb"
  jupyter nbconvert --to notebook --execute --inplace "$nb"
done
if [[ "${1:-}" == "--report" ]]; then
  cd ../report
  pdflatex -interaction=nonstopmode report.tex >/dev/null
  pdflatex -interaction=nonstopmode report.tex >/dev/null
  echo "Built report/report.pdf"
fi
echo "Done."
