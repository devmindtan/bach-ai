# Title screen frame time (2026-12-05)

`gamekit perf bach-ai "" 300,900 -- --force-slots` (Xvfb/CPU, this laptop):

| | avg ms | p95 ms |
|---|---|---|
| before (redraw everything every frame) | 48.6 | 54.7 |
| after (still front drawn once on a child) | 33.0 | 41.8 |

`ui-diff`: only the random embers in the gate's mouth move; 00a's menu row drift is already there with the
HEAD title.gd (stale committed image, refreshed here).
