# MOD-255 元素回响的触发窗口与补层

回响 = 现有 LevelModule.echo_def（8 秒、不吃急速、每次 1 层，「重」每张 +1）。工具：`tools/mod_255_echo_window.gd`。

| 组 | 秒 | 触发事件 | 施加方 | 印 | 元素 | 来源 | 结果 | 就绪 | 回响 | 没补的原因 | 净变化 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A | 1.0 | #3 | 0 | scorch | fire | 原印 +1 | cooldown | 9.0 | — | — | 1 |
| A | 9.0 | #48 | 0 | scorch | fire | 原印 +1 | fired | 17.0 | 请求 1 · 前 9（同刻被吃 0）· 补 1 · 后 10 | — | 2 |
| A | 9.0 | #50 | 0 | scorch | fire | 回响自己 | cooldown | 17.0 | — | — | 1 |
| A | 17.0 | #98 | 0 | scorch | fire | 原印 +1 | fired | 25.0 | 请求 1 · 前 18（同刻被吃 0）· 补 1 · 后 19 | — | 2 |
| A | 17.0 | #100 | 0 | scorch | fire | 回响自己 | cooldown | 25.0 | — | — | 1 |
| B | 1.0 | #3 | 0 | scorch | fire | 原印 +1 | cooldown | 9.0 | — | — | 1 |
| B | 9.0 | #48 | 0 | scorch | fire | 原印 +1 | fired | 17.0 | 请求 3 · 前 9（同刻被吃 0）· 补 3 · 后 12 | — | 4 |
| B | 9.0 | #50 | 0 | scorch | fire | 回响自己 | cooldown | 17.0 | — | — | 3 |
| C | 0.0 | #3 | 0 | scorch | fire | 原印 +1 | cooldown | 8.0 | — | — | 1 |
| C | 8.0 | #27 | 0 | scorch | fire | 原印 +2 | fired | 16.0 | 请求 1 · 前 2（同刻被吃 1）· 补 1 · 后 3 | — | 2 |
| C | 8.0 | #31 | 0 | scorch | fire | 回响自己 | cooldown | 16.0 | — | — | 1 |
| D | 0.0 | #3 | 0 | scorch | fire | 原印 +1 | cooldown | 8.0 | — | — | 1 |
| D | 8.0 | #27 | 0 | scorch | fire | 原印 +1 | fired | 16.0 | 请求 1 · 前 0（同刻被吃 2）· 补 0 · 后 0 | mark_gone | -1 |
| D | 8.0 | #31 | 0 | chill | ice | 原印 +1 | cooldown | 16.0 | — | — | 1 |
| E | 0.0 | #3 | 0 | scorch | fire | 原印 +1 | cooldown | 8.0 | — | — | 1 |
| E | 8.0 | #27 | 0 | virulent | （非元素） | 原印 +1 | fired | 16.0 | 请求 1 · 前 1（同刻被吃 0）· 补 0 · 后 1 | not_element | 1 |
| E | 8.0 | #29 | 0 | scorch | fire | 原印 +1 | cooldown | 16.0 | — | — | 1 |
| F | 0.0 | #3 | 0 | scorch | fire | 原印 +1 | cooldown | 8.0 | — | — | 1 |
| F | 8.0 | #27 | 0 | scorch | fire | 原印 +1 | fired | 16.0 | 请求 1 · 前 2（同刻被吃 0）· 补 0 · 后 2 | target_dead | 1 |

A / B 只列开窗口那一下、出手的和回响自己那几下；其余组全列。

| 组 | 目标身上 | 窗口（开法@起→就绪/跳过） | 对账 |
| --- | --- | --- | --- |
| A 每秒灼伤 1（打 18 秒） | scorch 20 | first_seen@1→9/8；fired@9→17/8；fired@17→25/2 | 无差 |
| B 同 A，「重」两张 | scorch 13 | first_seen@1→9/8；fired@9→17/2 | 无差 |
| C 开战灼伤 1；到点灼伤 2 + 寒冷 1 | scorch 3 | first_seen@0→8/1；fired@8→16/1 | 无差 |
| D 开战灼伤 1；到点灼伤 1 + 寒冷 3 | chill 1 | first_seen@0→8/1；fired@8→16/1 | 无差 |
| E 开战灼伤 1；到点剧毒 1 + 灼伤 1 | scorch 2、virulent 1 | first_seen@0→8/1；fired@8→16/1 | 无差 |
| F 开战灼伤 1；到点灼伤 1 + 一击打死（对手 500 血） | scorch 2（倒下） | first_seen@0→8/1；fired@8→16/0 | 无差 |
