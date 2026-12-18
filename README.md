# Can GPU Rental Price Risk Be Hedged? An Empirical Test of the Case for Compute Futures

- **H1** (`notebooks/01_H1_stocks_as_hedges.ipynb`): can firms already hedge GPU rental prices with AI stocks? Mostly no. Stocks explain a few percent of weekly price changes at most.
- **H2** (`notebooks/02_H2_basis_risk.ipynb`): do the different GPU price indices move together closely enough that a contract on one would hedge a firm priced on another? Mostly no, especially for H100. B200 indices agree more.

Put together, equities aren't a substitute hedge, and how useful a contract is depends a lot on which index it settles on. The data runs to 30 Nov 2026 (one series to 1 Dec).

The full write-up is in [`report/report.pdf`](report/report.pdf).

## Project components

| Component | Where | What's in it |
|---|---|---|
| **1. Dataset** | [`data/`](data/) | `raw/` Bloomberg exports, `processed/` analysis-ready CSVs, and [`data/README.md`](data/README.md) with the data dictionary, sources and cleaning steps |
| **2. Code** | [`notebooks/`](notebooks/) | `01_H1_stocks_as_hedges.ipynb` and `02_H2_basis_risk.ipynb`, run in that order. They read `data/raw/` and write `data/processed/`, `results/` and `results/figures/` |
| **3. Report** | [`report/`](report/) | `report.pdf` and its LaTeX source `report.tex` |

Other folders: `results/` holds the result workbooks (`H1_results.xlsx`, `H2_results.xlsx`), CSV copies in `results/tables/` and the charts in `results/figures/`. `docs/methodology/` holds each index provider's methodology document.

## How to run

```bash
pip install -r requirements.txt
./run_all.sh            # re-runs both notebooks from the raw data
./run_all.sh --report   # also rebuilds report/report.pdf (needs pdflatex)
```

Each notebook takes well under a minute. Tested with Python 3.13, pandas 3.0, statsmodels 0.15 and matplotlib 3.11.

## Data

**GPU indices** come from four providers.

| Provider | Tickers | Notes |
|---|---|---|
| Silicon Data | `SDH100RT`, `SDB200RT`, `SDA100RT` | The anchor in H2. CME's planned contract settles on SDH100RT and SDB200RT. |
| SemiAnalysis | `SAH100SC`, `SAB200SC`, `SAA100SC` | Spot-contract composite. |
| Ornn | `ORNNH100`, `ORNNB200`, `ORNNA100` | ICE's planned H100 future settles on ORNNH100. `ORNNA100` stops on 2026-10-03. |
| Compute Desk | `DESKH100`, `DESKB200`, `DESKH200` | One-year rental contracts, not spot, so gaps versus the others are partly a term effect. |

The series start between 2023 and 2025, so sample lengths differ. The `Data check` sheet in `results/H2_results.xlsx` has first and last dates and the share of days with no change for each index.

**Stocks and controls** are `NVDA`, `CRWV`, `NBIS`, `SMH`, `SOX`, `AMD`, `ORCL`, `MSFT`, `AMZN`, `SPX` and `NGA` (natural gas, as a non-AI control). `CRWV` only starts on 2025-03-27. `NBIS` is kept only from 2024-10-21, because the stock was suspended from early 2022 until then (it was Yandex N.V.) and a return across that gap would really be a 2½-year return.

All data is exported from Bloomberg and aggregated.

## Method

1. Each daily series is spread onto every calendar day, the last price is carried forward for at most 7 days, and the Friday value is kept. That puts everything on one weekly calendar. 
2. Weekly changes are log changes, `ln(P_t / P_{t-1})`. Levels aren't used, since two trending prices look correlated even if their weekly moves have nothing to do with each other.
3. Weekly rather than daily, because the indices are slow and smoothed. Many days show no change at all (`SDH100RT` 43.6%, `SAH100SC` 32.8%, `ORNNH100` 16.0%, `DESKH100` 1.0%), and comparing daily moves mostly compares stale prints, which pulls correlations toward zero. Both notebooks check daily and 4-week changes as robustness.
4. The core regression is OLS of the exposure's weekly change on the hedge's weekly change. The slope is the minimum-variance hedge ratio, and R² is hedge effectiveness, meaning the share of risk removed. Standard errors are Newey–West with 4 lags, which changes the t-statistics but not the slope or R².
5. Out-of-sample effectiveness fits the hedge ratio on the first half of the weeks and applies it to the second half. A negative number means the hedge added risk.
6. A lead/lag version adds the previous week's change (and in H2 the next week's) to see whether the gap is just timing.

## H1: stocks as hedges

H1 runs 12 GPU indices against 11 stocks, 132 single-stock regressions in all, with and without last week's return. It then runs a joint regression on the core four-stock basket, counts significant betas against what chance would give, and repeats the exercise at daily and 4-week horizons.

- The highest single-stock R² is 8.9% (10.4% with a one-week lag), and the median is 0.8%.
- Restricted to the four core stocks (NVDA, CRWV, NBIS, SMH), the max is 6.2%, the median 1.0%, and the max with lag 8.8%.
- Out of sample, the best single-stock hedge gets +5.4% and the median is −0.8%.
- The joint 4-stock basket with lags has an adjusted R² of at most 4.8%, and it is worse than no hedge out of sample for 9 of 12 indices.
- 13 of 132 betas are significant at 5%, against about 7 expected by chance. Signs are mixed, mostly negative.
- For `SDH100RT` on `NVDA`: β = −0.119, Newey–West t = −1.88, R² = 5.8%, out-of-sample −25.9%. The sign is the opposite of what a hedge would need.
- Daily R² has a max of 2.2% and a median of 0.1%. For 4-week changes the median is 3.3%, but a few pairs go much higher (max 60.7%) on only 14–30 periods, so single high values shouldn't be trusted.

Conclusion is that H1 holds: stocks are a poor substitute for a futures contract.

## H2: basis risk between indices

For each GPU model, every other index (the firm's costs) is hedged with the Silicon Data index (the CME contract). Those are the eight anchor pairs below. The other seven pairs, like SemiAnalysis versus Ornn, are in `results/H2_results.xlsx` for context. Each pair gets correlation, annualised tracking error, hedge ratio, R², out-of-sample effectiveness, a rolling 26-week correlation and the average gap in price level.

| GPU | Hedged with Silicon Data | Correlation | R² | OOS | Tracking error (ann.) |
|---|---|---|---|---|---|
| H100 | SemiAnalysis (`SAH100SC`) | 0.09 | 0.8% | −6.2% | 35% |
| H100 | Ornn (`ORNNH100`) | 0.17 | 3.0% | +0.8% | 43% |
| H100 | Compute Desk (`DESKH100`) | 0.10 | 0.9% | −6.3% | 26% |
| B200 | SemiAnalysis (`SAB200SC`) | 0.21 | 4.3% | +1.8% | 33% |
| B200 | Ornn (`ORNNB200`) | 0.46 | 21.2% | +12.4% | 69% |
| B200 | Compute Desk (`DESKB200`) | 0.41 | 16.8% | +8.1% | 27% |
| A100 | SemiAnalysis (`SAA100SC`) | 0.09 | 0.8% | 0.0% | 24% |
| A100 | Ornn (`ORNNA100`) | 0.18 | 3.1% | +4.8% | 64% |

For H100 and A100, a Silicon Data contract would remove only 1–3% of the weekly risk for a firm priced on another provider's index. B200 agrees more, but even the best pair (Ornn) removes only about a fifth. The relationship also isn't stable: rolling 26-week correlations run from about −0.53 to +0.71 across pairs. The providers disagree on level too, with `SAH100SC` averaging about 36% above `SDH100RT`. Correlations rise at 4-week horizons for some pairs, so part of the gap is short-term noise, but H100 stays low at every horizon.

Both the CME and ICE contracts settle on the monthly average of the daily index, so the `Monthly settlement` sheet repeats the anchor-pair test on calendar-month averages. Correlations rise for some pairs (SemiAnalysis H100 0.41, Ornn A100 0.57, Ornn and Compute Desk B200 0.59 and 0.65) but stay at 0.17 between the two H100 settlement indices, Ornn and Silicon Data. These rest on only 13–26 months.

Conclusion is that H2 holds: the benchmarks diverge, so the choice of settlement index matters.

## Caveats

Samples are short, about 60–120 weeks for most pairs and less for CRWV and Compute Desk. That's enough to rule out the 0.8+ correlations a good hedge needs, but not enough to tell a correlation of 0.10 from 0.25. The ±95% margin for each H2 correlation is in `H2 pairs`.

Stale and smoothed indices push correlations and R² down mechanically, and some A100 indices are especially stale. Compute Desk is one-year term pricing while the rest is spot, so those comparisons mix price type with methodology. It was included primarily for robustness, but may be excluded in future iterations. With 132 regressions in H1, some significant betas are expected by luck. Also, weekly data can't identify very short-lived links, but that's not really the broader claim we are trying to make here.
