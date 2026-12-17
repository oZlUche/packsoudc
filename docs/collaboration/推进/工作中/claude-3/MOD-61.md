# MOD-61 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m61) · [接单流程](../../多线程接单方案.md) · [配测表](../../../reports/testing/2026-12-17-escape-growth-pairs.md#inputs)

## 认领

- 任务号与轮次：MOD-61 开战与背包升级共用行动账本 · r1（三线第八次续单第二单）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `89dff7f8`
- 认领时间：2026-12-17T23:23:20Z
- 基线 SHA：`b68733b2f88b466af9deb3adc820d4abafbaa3d3`（#1906 MOD-56 头提交；`core/run/mod_56/`、51、53、41 与原演练只读）
- 配套测试：配测表 61 组 —— #1856 `a7f159cd4` MOD-30 + p07_action_choice / _practice，#1859 `53e42e932` MOD-31 + p07_action_ledger / _cards / _practice，#1900 `b385c2639` MOD-53；另做 64 组缺件对照（只补 #1856）。只在临时副本取件，不提交
- 远端分支：`collab/mod-61-battle-ledger-r1`，草稿 PR 目标 `collab/mod-56-ambush-seize-r1`，候选勿合并
- 前卡：MOD-59（#1912）已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-61-evidence/`；新增 `core/run/mod_61/`、`tests/**/test_mod_61_*`、`tools/mod_61_*` 与对应 UID
- 交件点：A1 一份真实账本处理开战与升级，51 余量只作镜像，副本调 Mod56Start.look / go 与 P07ActionLedger.request A_AMBUSH / A_FIGHT，核行动、费用、敌人、份数、战果后整体写入，一次开战只扣一次，匹配 end 才解锁，战果只结一次；A2 敌血 200，普通偷袭 140 敌先 +4、抢先 160 己先 +8、3 → 2，余 0 拒偷袭可迎战，留一手资格、战中拒选、旧票、同号重发、换敌，30 在 53 缺零份，付款源缺席不虚付，专属新用例
