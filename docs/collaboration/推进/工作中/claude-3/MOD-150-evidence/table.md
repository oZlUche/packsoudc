# MOD-150 证据：荆棘种子一趟的前后差异（free_mode，真实时钟与棋盘）

命令：`godot --headless --path . --script res://tools/mod_150_growth_clock.gd -- --out table.md`（退出码 0）

| # | 操作 | 成功 | 时钟增量 | 预演 | 真实（阶/步） | 序号 | 原因 | 差异 |
|---|---|---|---|---|---|---|---|---|
| 1 | wait | 是 | 3 | 0/3 | 0/3 | 3 | grows | grow |
| 2 | move | 是 | 0 | — | 0/3 | 3 | grows |  |
| 3 | drag | 是 | 0 | — | 0/3 | 3 | grows | hand,back |
| 4 | drop | 是 | 0 | — | 0/0 | 3 | away | left,reset |
| 5 | wait | 是 | 2 | 不列 | 0/0 | 3 | away |  |
| 6 | place | 是 | 0 | — | 0/0 | 5 | grows | back |
| 7 | wait | 是 | 3 | 0/3 | 0/3 | 5 | grows | grow |
| 8 | wait (pause) | 是 | 2 | paused | 0/3 | 5 | paused |  |
| 9 | drop | 是 | 0 | — | 0/3 | 5 | away | left |
| 10 | place (resume) | 是 | 0 | — | 0/3 | 6 | grows | back |
| 11 | wait (growth_off) | 是 | 2 | off | 0/3 | 6 | off |  |
| 12 | wait (growth_on) | 是 | 1 | 1/0 | 1/0 | 6 | grows | up |
| 13 | drop | 否 | 0 | — | 1/0 | 6 | grows |  |
