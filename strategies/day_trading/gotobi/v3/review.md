# gotobi v3 — review (safety patch, 2026-11-13)

## Why v3 exists
Live server, Tue 2026-11-10 00:45 UTC, gotobi v2 on USDJPY.r (2% risk, balance ~745 AUD):

```
00:45:00.274  market sell 50 USDJPY.r sl: 158.271
00:45:00.552  failed market sell 50 USDJPY.r sl: 158.271 [No money]
00:45:00.640  market sell 0.08 USDJPY.r sl: 158.271     -> filled, closed 01:20 for +4.12 AUD
```

EA log: `CTrade::OrderSend: market sell 50.00 USDJPY.r ... [not enough money]`.
50.00 is the broker's `SYMBOL_VOLUME_MAX`. On that first tick the symbol's tick
value (USDJPY profit converted to AUD) was not usable, so v2's
`CalculateLotSize()` produced a huge number and clamped it to the broker max.
`OrderCalcMargin()` also passed (same missing conversion). Only the small balance
made the broker reject it; a smaller wrong value could have been accepted.

**Update 2026-12-08:** it was not a one-off. The server log shows the same
50-lot attempt, rejected for No money, then the normal 0.07-0.08-lot order a
fraction of a second later, on **every** gotobi day since the Linux switch-over:
10, 20, 25 and 30 Nov 2026. So the first entry tick on that server reliably has
an unusable AUD conversion. v3's skip messages now log the raw values (tick value,
margin, loss at stop) so the first deployed run shows exactly which number is bad.

## What changed (sizing only)
1. `CalculateLotSize()` returns -1 (skip this tick, retry next tick) if tick value,
   tick size, volume step, SL distance or risk amount is not > 0 / not finite.
2. Before ordering: `OrderCalcProfit()` from entry to stop must be a real loss and
   no more than risk amount × 1.10. Otherwise skip the tick.
3. `OrderCalcMargin()` must return > 0. Otherwise skip the tick.
4. New input `InpMaxLots` (default 2.0): clamps lots down, never up.
Skip-tick logging is limited to 3 lines per day. Panel title reads `gotobi v3`.

## Check: does v3 trade the same as v2?
Same settings as live: USDJPY.r M15, Model=4 real ticks, 2025.01.01–2026.11.12,
deposit 745 AUD, leverage 1:30, `InpRiskPercent=2.0`. Runs in `compare/v2` and `compare/v3`.

| | v2 | v3 |
|---|---|---|
| Trades | 95 | 95 |
| Net profit | +709.50 | +709.50 |
| Profit factor | 2.92 | 2.92 |
| Max equity DD | 5.87% | 5.87% |

`journal.csv` files are byte-identical: v3's checks never blocked a normal trade.

## Limits
- The Strategy Tester always has tick values loaded, so the bad-data path itself
  can't be reproduced in a backtest. It is covered by the code reading only.
- Compiled on this dev PC (0 errors, 0 warnings). Not deployed. Deploying means
  copying `strategy.ex5` to the Linux server and switching chart01 to v3 with
  the same inputs (+ `InpMaxLots=2.0`), which needs Suman's explicit OK.
