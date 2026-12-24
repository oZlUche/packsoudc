# MAP06-D · 合抱老树、驮蜂巢的熊

- 持有人：fix-05
- 分支：`collab/map06-d-r1`，从 main `ee22a1efd` 开
- 认领：12-23 22:41 UTC
- 范围：[缠根林海](../../../../plans/2026-12-23-map-06-tangled-wood.md)「首领」一节：两份首领数据、二选一的身份、入图迹象、战前敌情、两条战斗规则
- 等 MAP06-A 的章节进来后接上身份和迹象

## 交件

- 含 MAP06-A（`248a7d144`）和 MAP06-B（`be1cf89a3`），已并 main；两张先进 main，这张只剩首领的改动
- 两张卡合在一起后，`tangled_wood.json` 补上了 MAP06-B 自测报告里写的 `root_rule`，林海里开始长根须
- 规则：`core/battle/branch_snare.gd`、`core/battle/hive_swarm.gd`；身份：`core/run/wood_core.gd`
- 用例：`tests/battle/test_map06_d_bosses.gd`；落地细节和胜率表在设计稿「首领落地」
- 掉落（树心木、野蜂蜜、活根环）归 MAP06-E，这里没接
