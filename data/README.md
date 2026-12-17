# Dataset

This folder holds every input the analysis uses. `raw/` is the data exactly as exported from Bloomberg. `processed/` is created by the notebooks from `raw/` and is what the regressions actually run on.

## Files

| File | What it is | Rows / shape |
|---|---|---|
| `raw/gpu_indices_daily.xlsx` | Daily levels of 12 GPU rental price indices, Bloomberg export | one Date / Last Price block per index, newest first |
| `raw/stocks_daily.xlsx` | Daily closing prices of 8 stocks/ETFs, 2 equity indices and 1 commodity future, Bloomberg export | same block layout, ticker names in row 2 |
| `processed/daily_prices_long.csv` | Both raw files cleaned and stacked in long format | 20,524 rows: `Date`, `ticker`, `price` |
| `processed/weekly_prices.csv` | Friday price of all 23 series on one weekly calendar | 265 weeks × 23 series |
| `processed/weekly_log_changes.csv` | Weekly log change, ln(P_t / P_{t-1}), of every series | 265 weeks × 23 series |

### Raw export layout

Each series sits in its own three-column block: `Date`, `Last Price`, blank. Series do not share a date column, because GPU indices print seven days a week and stocks only on trading days. `load_bloomberg_blocks()` in both notebooks reads this layout.

### Cleaning applied when building `processed/`

1. Rows without both a valid date and a numeric price are dropped. Duplicate dates keep the first value.
2. Bloomberg suffixes (` Index`, ` Comdty`, ` US Equity`) are removed from ticker names.
3. **NBIS** is kept only from 2024-10-21. The stock (formerly Yandex N.V.) was suspended from early 2022 until then, so a return across the gap would really be a 2½-year return.
4. **Weekly series:** each daily series is placed on every calendar day, the last price is carried forward for at most 7 days, and the Friday value is kept (`W-FRI`). The last row (2026-12-04) is a partial week holding the 30 Nov / 1 Dec prints.
5. **Log changes:** `ln(P_t / P_{t-1})` on the weekly prices. A missing price on either side gives a missing change; nothing is interpolated.

## Data dictionary

All GPU indices are in **US dollars per GPU-hour**. Stocks and ETFs are in US dollars per share; SOX and SPX are index points; NGA is US dollars per MMBtu.

### GPU rental price indices (`gpu_indices_daily.xlsx`)

| Ticker | GPU | Provider | Price type | First date | Last date | Days | Share of days unchanged |
|---|---|---|---|---|---|---|---|
| `SDH100RT` | H100 | Silicon Data | Spot / on-demand rental. Planned CME settlement index | 2024-09-01 | 2026-11-30 | 813 | 43.6% |
| `SAH100SC` | H100 | SemiAnalysis | Spot-contract composite | 2023-10-10 | 2026-11-30 | 1,146 | 32.8% |
| `ORNNH100` | H100 | Ornn (OCPI) | Executed on-demand trades. Planned ICE settlement index | 2024-06-23 | 2026-11-26 | 887 | 16.0% |
| `DESKH100` | H100 | Compute Desk | One-year reserved rental (term, not spot) | 2025-09-02 | 2026-11-30 | 310 | 1.0% |
| `SDB200RT` | B200 | Silicon Data | On-demand rental, non-hyperscale. Planned CME settlement index | 2025-07-31 | 2026-11-30 | 482 | 25.4% |
| `SAB200SC` | B200 | SemiAnalysis | Spot-contract composite | 2025-06-08 | 2026-11-30 | 539 | 21.4% |
| `ORNNB200` | B200 | Ornn | Executed on-demand trades | 2025-09-23 | 2026-11-26 | 430 | 7.7% |
| `DESKB200` | B200 | Compute Desk | One-year reserved rental | 2025-09-02 | 2026-11-30 | 309 | 0.0% |
| `SDA100RT` | A100 | Silicon Data | Spot / on-demand rental | 2024-09-01 | 2026-11-30 | 814 | 64.5% |
| `SAA100SC` | A100 | SemiAnalysis | Spot-contract composite | 2023-06-13 | 2026-11-30 | 1,267 | 58.3% |
| `ORNNA100` | A100 | Ornn | Executed on-demand trades. **Series stops on 2026-10-03** | 2023-12-12 | 2026-10-03 | 1,027 | 17.9% |
| `DESKH200` | H200 | Compute Desk | One-year reserved rental (used in H1 only, no H200 peer) | 2025-09-02 | 2026-11-30 | 309 | 0.3% |

Each provider's own methodology document is in `../docs/methodology/`.

### Equities and controls (`stocks_daily.xlsx`)

| Ticker | Name | Why it is included | First date | Last date |
|---|---|---|---|---|
| `NVDA` | Nvidia | Makes the GPUs | 2022-01-03 | 2026-11-30 |
| `CRWV` | CoreWeave | GPU cloud (neocloud) that rents GPUs out | 2025-03-27 (IPO) | 2026-11-30 |
| `NBIS` | Nebius Group | GPU cloud (neocloud) | 2024-10-21 (after suspension) | 2026-11-30 |
| `SMH` | VanEck Semiconductor ETF | Broad semiconductor exposure | 2022-01-03 | 2026-11-30 |
| `SOX` | PHLX Semiconductor Index | Semiconductor index | 2021-11-09 | 2026-11-30 |
| `AMD` | Advanced Micro Devices | Competing GPU maker | 2022-01-03 | 2026-11-30 |
| `ORCL` | Oracle | Hyperscaler selling GPU capacity | 2022-01-03 | 2026-11-30 |
| `MSFT` | Microsoft | Hyperscaler (Azure) | 2022-01-03 | 2026-11-30 |
| `AMZN` | Amazon | Hyperscaler (AWS) | 2021-11-09 | 2026-11-30 |
| `SPX` | S&P 500 Index | Broad-market control | 2021-11-09 | 2026-11-30 |
| `NGA` | Henry Hub natural gas, generic 1st future | Non-AI control (power input to data centres) | 2021-11-09 | 2026-12-01 |

The four proposal stocks are NVDA, CRWV, NBIS and SMH. The others were added as extra hedging candidates and controls.

### Columns in the processed files

| File | Column | Type | Meaning |
|---|---|---|---|
| `daily_prices_long.csv` | `Date` | date | Calendar date of the print |
| | `ticker` | string | One of the 23 tickers above |
| | `price` | float | Last price on that date, units as above |
| `weekly_prices.csv` | `Friday` | date | Week-ending Friday |
| | one column per ticker | float | Last price known as of that Friday (carried at most 7 days); blank if none |
| `weekly_log_changes.csv` | `Friday` | date | Week-ending Friday |
| | one column per ticker | float | ln(price this Friday / price last Friday); blank if either is missing |

## Source and licence

All series were exported by the author from a Bloomberg Terminal as daily price history (`Last Price`, i.e. field `PX_LAST`) in early December 2026, covering data through 30 November 2026 (1 December for NGA). The GPU indices are produced by Silicon Data, SemiAnalysis, Ornn and Compute Desk and distributed through Bloomberg.

Bloomberg data is licensed for the subscriber's own use, and the index providers may have their own terms. The raw files are included here so the course staff can reproduce the results. They should not be redistributed further, and they may need to be removed if this repository stays public.
