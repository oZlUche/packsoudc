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

## 交付

- 可测提交：`6a4dde1fd`（基线 #1906 `b68733b2f`）
- 新增：`core/run/mod_61/` —— `Mod61Keys`（不新增开关；付款源 = L2-14 账本 + MOD-53，按文件路径判断，不在时偷袭拒 `mod61:payer_absent`）、`Mod61Battle`（`open` / `ledger_of` / `has_payer` / `project` / `offer` / `pick` / `look` / `go` / `end` / `next_enemy` / `facts`）、`Mod61Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_61_battle_ledger.gd`（新增专属，MOD-56 原套一行没改）；工具 `tools/mod_61_battle_ledger.gd`；证据 `MOD-61-evidence/table.md`（61 组）、`table-g64.md`（64 组缺件）
- 配套文件不进本支：61 组副本 = 本支 + #1856 `a7f159cd4`（MOD-30 + `p07_action_choice_practice`；`p07_action_choice` 与 UID 与起点相同，保留起点）+ #1859 `53e42e932`（MOD-31 + 账本三件）+ #1900 `b385c2639`（MOD-53），均含 UID；64 组副本只补 #1856
- MOD-56、51、53、41、30、31 与原演练一行没改

### A1 一份账本

- 付款源 = MOD-53 状态里的那份 `P07ActionLedger`（背包供选 / 选牌经 MOD-53 → MOD-31 也写它）。演练 `s51.prac` 的余量与上限每次显示、确认前都按账本投影（`project`），只作镜像
- `go`：在投影副本上调 `Mod56Start.go`（选单、乘机份数、开战照 56 / 51 / 41）；成功后在同一副本里向账本交 `request` 的 `A_AMBUSH` / `A_FIGHT` 一次（这一场没开就先 `enter` 同一敌人，键 = 存档@趟@敌实例；请求号 `mod61:<遭遇>:<号>`）。核费用、结果（battle）、账本余量 = 演练余量、份数 = 账本里的乘机份数、敌人一致，全对上才整体写入；任一不成 = 零改动（`mod61:ledger` / `mirror` / `enemy`）
- 一次开战只扣一次：同号重发回 56 的首次回执，不再交账本
- `end(req, won)`：`Mod56Start.end` 解锁背包，同时账本 `battle_over(won)` 一次；同一场再结拒（`mod56:no_battle`，附首次战果），不匹配的号也拒；打输 → 账本进求饶（交 MOD-59）
- 付款源不在：偷袭显示与确认都拒 `mod61:payer_absent`，演练余量不动（不虚付）；迎战不花钱，照走 56 的原路、0 份

### A2 敌血 200

| 持乘机 | 行动 | 费用 | 敌余 | 先动 | 首击 | 账本余 = 演练余 |
|---|---|---|---|---|---|---|
| 1 | 普通偷袭 | 1 | 140 | 敌 | +4 | 3 → 2 |
| 1 | 抢先偷袭 | 1 | 160 | 己 | +8 | 3 → 2 |
| 1 | 迎战 | 0 | 200 | 敌 | — | 3 |

- 0 / 2 份与三种行动见 [table.md](MOD-61-evidence/table.md)
- 余 0（三场偷袭打赢、换敌后）：偷袭显示不可选、确认拒、零改动；迎战照走不扣
- 留一手：偷袭实付后再开的升级出留一手，选后账本 2/3 → 3/4，演练镜像跟上；只迎战（没花）则不出
- 战中供选、选牌、另开一场都拒 `mod56:in_battle`；匹配的 end 才解锁；同一场再结（改成输）拒、战果不变
- 看后再拿一份乘机 → 旧方案拒 `mod56:stale` 附 2 份新方案；确认时抢先资格已失 → 拒，账本不动
- 同号重发首次回执不再扣；换敌后旧请求拒；新敌人账本开新一场再扣一次（余 1）；账本这一场是别的敌人 → 拒 `mod61:enemy`
- 写失败（开战 / 结束）零改动，同号重试只扣一次；战中两轮读回后同号只回首次、背包仍锁；结束后两轮读回不能再结
- 64 组（MOD-30 在、53 / 31 缺）真实 `open`：0 份，偷袭拒 `payer_absent`、演练余 3 不动；迎战 0 份敌 200；见 [table-g64.md](MOD-61-evidence/table-g64.md)

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_61 test_mod_56 test_mod_51 test_mod_41 test_layering`（本支 `6a4dde1fd`） | 通过 74 项、5 个套件（本卡 11：选单不在只拒） | 0 |
| `-- test_mod_61 test_mod_56 test_mod_51 test_mod_53 test_mod_41 test_mod_30 test_mod_31 test_layering`（61 组副本） | 通过 293 项、8 个套件（本卡 31） | 0 |
| `-- test_mod_61 test_mod_56 test_mod_51 test_mod_30 test_mod_41 test_layering`（64 组副本） | 本卡 14 项全过；MOD-56 原套照配测表已知问题失败（`s51` / `ok` 取值错误与份数断言，[已知测试问题](../../qa/未解决区/QA-Entrust-Coverage.md#partial56)），本卡不改 | 1 |
| `godot --headless --path . --script res://tools/mod_61_battle_ledger.gd -- --out …`（61 组 / 64 组） | 九行表 / 三行表 | 0 |
| 警告收集（61 组副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字（测试里的「缺席」「旧票」改写） | — |
| `bash tools/test.sh`（快速层，`6a4dde1fd` 独立工作树） | 通过 62505 项断言、458 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；打输后的求饶交 MOD-59，本卡只核账本进 `ransom`；账本还在求饶时开下一场会被账本拒 `open`，本卡没有接 MOD-59

### 想请 Codex 定的四点

1. 演练余量 / 上限每次按账本投影（不在演练里另记），留一手的 +1 也经投影到演练 —— 照这样？
2. 账本敌人键 = 存档@趟@演练敌实例，演练换敌即账本新敌人 —— 可以？
3. 付款源不在时迎战照走（0 份、不记账），只拒偷袭 —— 照这样？
4. 战果在 `end(req, won)` 结一次（赢清敌、输进求饶），再结一律拒、不改战果 —— 照这样？
