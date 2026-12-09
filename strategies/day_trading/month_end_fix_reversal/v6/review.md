# month_end_fix_reversal v6 — review (safety patch, 2026-12-08)

## Why v6 exists
gotobi v2 on the live Linux server sent a 50-lot order (the broker's
`SYMBOL_VOLUME_MAX`) on every gotobi day in Nov 2026. The cause: on the first
entry tick the AUD tick value was unusable, so lot sizing blew up and got
clamped to the maximum. The broker rejected each one only because the balance is
small. See `gotobi/v3/review.md`. month_end v5 sizes lots the same way and runs on
the same server. It has one attempt per month, so the same glitch would either
send a huge order or lose that month's trade.
No month_end orders appear in the Nov server logs, so this hasn't actually happened to month_end yet.

## What changed (sizing only, entry/exit logic untouched)
1. `CalculateLotSize()` returns -1 if tick value, tick size, volume step, stop
   distance or risk amount is not > 0 / not finite.
2. `LossAtStopOk()`: `OrderCalcProfit()` from entry to stop must be a real loss
   and no more than risk × 1.10.
3. `FitLotsToMargin()` treats margin ≤ 0 as bad data (-1).
4. New input `InpMaxLots` (default 2.0) clamps lots down only.
5. When any of 1–3 fails, v6 no longer gives up: it keeps the day's decision
   (direction, SL/TP distances) and retries on later ticks for
   `InpSizingRetrySeconds` (default 60), re-reading price each time. The spread
   filter still applies. Retry logs are capped at 3 lines.
Panel label reads `month_end_fix_reversal v6`.

## Check: does v6 trade the same as v5?
Live settings: M15, Model=4 real ticks, 2020.01.01–2026.11.30, deposit 745 AUD,
leverage 1:30, `RiskPercent=1.0`. Runs are in `compare/v5` and `compare/v6`.

| | v5 EURUSD.r | v6 EURUSD.r | v5 GBPUSD.r | v6 GBPUSD.r |
|---|---|---|---|---|
| Trades | 45 | 45 | 45 | 45 |
| Net profit (AUD) | +45.22 | +45.22 | +86.99 | +86.99 |
| Profit factor | 1.46 | 1.46 | 2.22 | 2.22 |
| Max equity DD | 2.61% | 2.61% | 2.46% | 2.46% |

`journal.csv` is byte-identical for v5 and v6 on both pairs, so the new checks
never blocked or delayed a normal trade.

## Limits
- The tester always has tick values loaded, so the bad-data/retry path can't be
  reproduced in a backtest. It's checked by reading the code only.
- Compiled on the dev PC (0 errors, 0 warnings). Not deployed. Deploying means
  copying `strategy.ex5` to the Linux server and switching charts 02/03 to v6
  with the same inputs (+ `InpMaxLots=2.0`, `InpSizingRetrySeconds=60`), which
  needs Suman's explicit OK.
