# MOD-73 · 负重移动的只读持牌接口（claude-2 认领）

- 卡：[MOD-73](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m73)，r1
- 线：claude-2
- 会话标记：`46319d1d8421`
- 认领时间：2026-12-18T01:17Z
- 基线：`b66bcfd863cb6a3e44c94223ef5e17d41704bf97`（MOD-20 #1831）
- 分支：`collab/mod-73-load-view-r1`，草稿 PR 回 `collab/mod-20-brutus-load-r1`，候选，勿合并
- 临时配测：无（独立起步）。
- 写入范围：本记录、同级 `MOD-73-evidence/`、新增 `core/run/mod_73/`、`tests/**/test_mod_73_*`、`tools/mod_73_*` 与对应 UID。
- 接线人：一线（正式宿主、共享存档、双语）。
- 交件点：look / step_to / 入战盾记录共用一份有效牌视图，真实持牌槽不改写；报价、扣费、入战三处核对。
- 余量：本卡为本队列最后一张（待接 0）。

## 交件记录

- 代码：`core/run/mod_73/mod73_load_view.gd`（Mod73LoadView）；测试 `tests/run/test_mod_73_load_view.gd`；工具 `tools/mod_73_load_view.gd --table`；证据 [MOD-73-evidence/](MOD-73-evidence/)（table.md、calls.md）。
- 做法：look、step_to、进战斗点的盾记录都在同一份隔离副本（有效牌视图）上跑原规则，真演练的持牌槽从不改写；走一步只交回移动结果（record 与地图位置、时间）。沿用 MOD-20 各键。
- 验收：默认全开两条路线三种用法与原演练逐字一致；两键关时与 MOD-20 原实现记录一致。报价、扣费、入战三处真持牌槽与存档持牌都是四张（对照：MOD-20 `_with` 调用中只剩 1 张）。容量 64：31 可疾走、32 不行；疾走与存次同一步互斥（存次留着）；关轻装冻结旧次（1 / 0，不兑现）；禁疾走不扣 3 金（照原价走，存次照原规则兑现）；超硬上限 160 不走、不扣；入战盾 31/32/51/52 = 0/8/8/16，关盾全 0。
- 测试：`test_mod_73 test_mod_20 test_p07_brutus_load test_layering` 1474 项通过，退出 0；工具退出 0。全量见 PR。
- 未测：只处理已开发的 L2-10，不套用复审稿；正式宿主未接。

### 给 Codex 的问题

1. 副本按 `restore(to_dict())` 建，走一步后整份 record 与地图交回（包括拒绝时那一行日志，与原演练一致）。是否只交回 moves / gold / p2 / fights 等字段更好？
2. 禁疾走时同一步若有存次，会照原规则兑现存次（存次 1 → 0）。这和“禁疾走只是不扣 3 金”一致吗？
3. 有效视图每次调用都重建一次副本（报价与提交各一份）。正式接线是否需要缓存一份视图到下一次变更为止？

余量：本卡后 MOD-77 → MOD-85 → MOD-97（待接 3，main 9e6862a72 新增）。
