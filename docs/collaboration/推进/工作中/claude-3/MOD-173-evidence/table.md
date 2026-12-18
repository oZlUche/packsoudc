| 提示 | 步骤 | 实物 | 合成事实 | 入库事实 | 重复到达 | 提示次数 | coach_done |
|---|---|---|---|---|---|---|---|
| 开 | 失败合成 | ok=false | 0 | 0 | 0 | 0 |  |
| 开 | 合成 | ok=true quenched_dagger | 1 | 0 | 0 | 1 | fuse |
| 开 | 同一通知再到 | — | 1 | 0 | 1 | 1 | fuse |
| 开 | 再合一次 | ok=true | 2 | 0 | 1 | 2 | fuse |
| 开 | 空入库 | moved=0 | 2 | 0 | 1 | 2 | fuse |
| 开 | 入库 | moved=1 | 2 | 1 | 1 | 3 | fuse,store |
| 开 | 同一通知再到 | — | 2 | 1 | 2 | 3 | fuse,store |
| 关 | 失败合成 | ok=false | 0 | 0 | 0 | 0 |  |
| 关 | 合成 | ok=true quenched_dagger | 1 | 0 | 0 | 0 | fuse |
| 关 | 同一通知再到 | — | 1 | 0 | 1 | 0 | fuse |
| 关 | 再合一次 | ok=true | 2 | 0 | 1 | 0 | fuse |
| 关 | 空入库 | moved=0 | 2 | 0 | 1 | 0 | fuse |
| 关 | 入库 | moved=1 | 2 | 1 | 1 | 0 | fuse,store |
| 关 | 同一通知再到 | — | 2 | 1 | 2 | 0 | fuse,store |
