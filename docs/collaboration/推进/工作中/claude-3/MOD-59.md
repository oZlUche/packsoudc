# MOD-59 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m59) · [接单流程](../../多线程接单方案.md) · [答复](../../acceptance.md#escape-growth)

## 认领

- 任务号与轮次：MOD-59 求饶成交与共享次数统一记账 · r1（三线第八次续单首单）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `418cefa1`
- 认领时间：2026-12-17T23:12:08Z
- 基线 SHA：`ccf87f1295131ffbe9663c2ab5a0e1510f68737b`（#1870 MOD-37 头提交；`core/run/mod_37/` 与 L2-16 原服务只读）
- 配套测试：#1859 `53e42e932` 的 MOD-31 + p07_action_ledger / _cards / _practice，按配测文件表只在临时副本取件，不提交
- 远端分支：`collab/mod-59-ransom-ledger-r1`，草稿 PR 目标 `collab/mod-37-ransom-tray-r1`，候选勿合并
- 前卡：MOD-58（#1909）已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-59-evidence/`；新增 `core/run/mod_59/`、`tests/**/test_mod_59_*`、`tools/mod_59_*` 与对应 UID
- 交件点：A1 从 P07ActionLedger.battle_over 败局进入求饶，Mod37Tray.look / deal 用同一余次与钱包副本，仅讨价实际成交时交 A_HAGGLE + IN_DEAL 记一次，托盘余量与账本同笔镜像核一致后整体写入，普通结清走原 ransom_done 且不二次结束；A2 原价 100、钱包 40、余 1、只交 A，谈判 × 讨价四组合，未成交、取消、重复实例、零次原价抵物、过期报价、写失败、两轮读回、换敌

## 交付

- 可测提交：`a0d8dd709`（基线 #1870 `ccf87f129`）
- 新增：`core/run/mod_59/` —— `Mod59Keys`（不新增开关：`ransom.neg` / `ransom.haggle` 仍归 MOD-37；共享账本按文件路径取，不在时每项拒 `mod59:ledger_absent`）、`Mod59Ransom`（`lose` / `check` / `stamp` / `look` / `deal` / `cancel` / `facts`）、`Mod59Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_59_ransom_ledger.gd`；工具 `tools/mod_59_ransom_ledger.gd`；证据 `MOD-59-evidence/table.md`
- 配套文件不进本支：配套副本 = 本支 + #1859 `53e42e932` 的 `core/run/mod_31/`、`p07_action_ledger` / `_cards` / `_practice` 与 `test_mod_31_*`、`test_p07_action_ledger`（均含 UID，临时工作树）。本支单跑 10 项（只核拒），配套副本 43 项
- MOD-37、MOD-31、MOD-44、L2-14 账本、L2-16 求饶账原件一行没改

### A1 一份状态、同笔镜像

- `lose(账本, 钱包)`：账本 `battle_over(false)` 进 `ransom`，同时开求饶副本：余次 = 账本余次，钱包 = 传入副本，绑定遭遇号、敌人、局号。没打仗 / 打赢 = 账本拒，不开求饶
- `look` / `deal` 都在这份副本上走 `Mod37Tray`（两项开关照 MOD-37）；预览戳 = MOD-37 戳 + 账本遭遇号与版本
- 成交：讨价真用了 1 次 → 账本交一次 `A_HAGGLE` + `IN_DEAL`（请求号按遭遇区分 `mod59:<遭遇>:<号>`），再走原 `ransom_done`；没讨价（关、没开、零次、已抵足）→ 不交请求，直接 `ransom_done`。之后核「账本余次 = 托盘余次」，一致才整体写入（账本、托盘、钱包、已成交）
- 没成交（`short`、`dup`、请求不完整）、`cancel`：账本不交任何请求，仍在求饶
- 已结束再结 = 拒 `mod59:ended`（不二次 `ransom_done`）；同号重发 = 只回首次结果（开关再变也一样）
- 账本余次被另一笔改过（例：求饶中休息 +1）= 预览与确认都拒 `mod59:mirror`；账本版本变了 / 开关变了 / 实付变高 = 拒 `mod59:stale` 附新预览；请求带的遭遇号不对 = 拒 `mod59:stale`；副本绑定与账本这一场不是同一敌人 = 拒 `mod59:enemy_changed`
- 写失败（`write_ok=false`）= 旧状态原样，同号重发照常成交一次

### A2 原价 100、钱包 40、余 1、只交 A（40）

| 关的项 | 实付 | 账本余 = 托盘余 | 讨价记账 | A |
|---|---|---|---|---|
| 无（全开） | 0 | 0 | 1 | 交出 |
| 讨价 | 40 | 1 | 0 | 交出 |
| 谈判 | 20 | 0 | 1 | 交出 |
| 两项 | 拒 `short` | 1 | 0 | 留着，账本仍在求饶 |

- 全开但没开讨价：付 40、不扣、不交请求；取消后照常成交；同一 A 放两次拒 `dup`、账本不动
- 零次：讨价 `no_left`，谈判后原价抵 A 付 40，余 0、不交请求、结一次；零次且谈判关：差 60 拒
- 过期报价、镜像对不上、版本变、遭遇号不对见上；写失败后同号重发：成交一次、讨价记一次
- 两轮读回（成交前 / 成交后）：成交前读回再成交 = 直接成交；成交后同号只回原结果、别的号拒 `ended`；旧档无 `mod37` = 全开
- 换敌：第一个敌人讨价成交（余 2 → 1），再打 boss 输：新副本余次跟账本 1、旧成交不带过来；旧遭遇请求发到新敌人拒 `stale`；新敌人同号 `r1` 是新请求，讨价再记一次，余 0
- 完整 16 组（余 1 / 0 × 四种开关 × 讨价开否）见 [table.md](MOD-59-evidence/table.md)

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_59 test_mod_37`（本支 `a0d8dd709`） | 通过 48 项、2 个套件（本卡 10：账本不在只拒不写） | 0 |
| `-- test_mod_59 test_mod_37 test_mod_31 test_p07_action_ledger escape_odds trial_ransom`（配套副本） | 通过 1862 项、9 个套件（本卡 43） | 0 |
| `godot --headless --path . --script res://tools/mod_59_ransom_ledger.gd -- --out …`（配套副本） | 16 组表 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`a0d8dd709` 独立工作树） | 通过 62337 项断言、448 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；正式钱包与物品的扣除由主机按回执落地，本层只算副本；求饶中休息 / 别的写入改了账本余次时本层只拒，不自动重开副本

### 想请 Codex 定的四点

1. 账本余次被别的写入改过（求饶中休息 +1）→ 拒 `mirror`，由主机重开副本，不自动同步 —— 照这样？
2. 账本请求号按遭遇区分（`mod59:<遭遇>:<号>`），换敌后同一个托盘号算新请求 —— 可以？
3. 没讨价的普通结清不向账本交 `A_HAGGLE`（只走 `ransom_done`），讨价成交交一次再 `ransom_done` —— 照这样？
4. 钱包只作副本（`lose` 时传入），成交回执给实付与交出物品，正式扣款归主机 —— 照这样？
