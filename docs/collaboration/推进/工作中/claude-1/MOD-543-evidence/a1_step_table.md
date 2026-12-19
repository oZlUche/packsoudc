## MOD-543 单步移动：预检与离点后的重新报价

共 18 行；对不上 0 行。「暂存」= 起点在按点暂存里的件数；「处理过」= events.last_handled_id。

| 样例 | 种子 | 起→终 | 预检价 | 预检码 | 提交价 | 提交码 | 次序 | 扣 | 到 | 地面 | 暂存 | 处理过 | 结局 | 对上 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 原图不变 | 21 | 4→5 | 1 | 过 | 1 | 过 | leaving → moved → stepped:step | 1 | 5 | 1→0 | 0→1 | -1→5 | ok | 是 |
| 原图不变 | 33 | 3→2 | 1 | 过 | 1 | 过 | leaving → moved → stepped:step | 1 | 2 | 1→0 | 0→1 | -1→2 | ok | 是 |
| 首次即拒（不相邻） | 21 | 4→0 | — | not_adjacent | — | — | refused:not_adjacent | 0 | 4 | 1→1 | 0→0 | -1→-1 | pre_refused | 是 |
| 首次即拒（不相邻） | 33 | 3→0 | — | not_adjacent | — | — | refused:not_adjacent | 0 | 3 | 1→1 | 0→0 | -1→-1 | pre_refused | 是 |
| 离点回调里涨价 +2 | 21 | 4→5 | 1 | 过 | 3 | 过 | inject → leaving → moved → stepped:step | 3 | 5 | 1→0 | 0→1 | -1→5 | ok | 是 |
| 离点回调里涨价 +2 | 33 | 3→2 | 1 | 过 | 3 | 过 | inject → leaving → moved → stepped:step | 3 | 2 | 1→0 | 0→1 | -1→2 | ok | 是 |
| 离点回调里降价到 0 | 21 | 4→5 | 1 | 过 | 0 | 过 | inject → leaving → moved → stepped:step | 0 | 5 | 1→0 | 0→1 | -1→5 | ok | 是 |
| 离点回调里降价到 0 | 33 | 3→2 | 1 | 过 | 0 | 过 | inject → leaving → moved → stepped:step | 0 | 2 | 1→0 | 0→1 | -1→2 | ok | 是 |
| 离点回调里删边 | 21 | 4→5 | 1 | 过 | — | not_adjacent | inject → leaving → refused:not_adjacent | 0 | 4 | 1→0 | 0→1 | -1→-1 | sub_refused | 是 |
| 离点回调里删边 | 33 | 3→2 | 1 | 过 | — | not_adjacent | inject → leaving → refused:not_adjacent | 0 | 3 | 1→0 | 0→1 | -1→-1 | sub_refused | 是 |
| 离点回调里改负费 | 21 | 4→5 | 1 | 过 | -1 | stale | inject → leaving → refused:stale | 0 | 4 | 1→0 | 0→1 | -1→-1 | sub_refused | 是 |
| 离点回调里改负费 | 33 | 3→2 | 1 | 过 | -1 | stale | inject → leaving → refused:stale | 0 | 3 | 1→0 | 0→1 | -1→-1 | sub_refused | 是 |
| 提交前已是负费 | 21 | 4→5 | -1 | stale | — | — | refused:stale | 0 | 4 | 1→1 | 0→0 | -1→-1 | pre_refused | 是 |
| 提交前已是负费 | 33 | 3→2 | -1 | stale | — | — | refused:stale | 0 | 3 | 1→1 | 0→0 | -1→-1 | pre_refused | 是 |
| 提交前已挂起 | 21 | 4→5 | 1 | stale | — | — | refused:stale | 0 | 4 | 1→1 | 0→0 | -1→-1 | pre_refused | 是 |
| 提交前已挂起 | 33 | 3→2 | 1 | stale | — | — | refused:stale | 0 | 3 | 1→1 | 0→0 | -1→-1 | pre_refused | 是 |
| 负重 ×2 + 离点涨价 | 21 | 4→5 | 1 | 过 | 2 | 过 | inject → leaving → moved → stepped:step | 4 | 5 | 1→0 | 0→1 | -1→5 | ok | 是 |
| 负重 ×2 + 离点涨价 | 33 | 3→2 | 1 | 过 | 2 | 过 | inject → leaving → moved → stepped:step | 4 | 2 | 1→0 | 0→1 | -1→2 | ok | 是 |
