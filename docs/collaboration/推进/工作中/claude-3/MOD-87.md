# MOD-87 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m87) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-87 卸货预设与实物身份核验 · r1（三线第十一次续单第二单）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `b7024891`
- 认领时间：2026-12-18T01:19:25Z
- 基线 SHA：`291c3cec553b320ab0ec5214ac8254eb2f71ef03`（#1944 MOD-78；`core/run/mod_78/`、`core/run/mod_20/` 与 L2-10 原负重演练只读）
- 配套测试：无外置配件
- 远端分支：`collab/mod-87-unload-identity-r1`，草稿 PR 目标 `collab/mod-78-unload-block-r1`，候选勿合并
- 前卡：MOD-86（#1954）已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-87-evidence/`；新增 `core/run/mod_87/`、`tests/**/test_mod_87_*`、`tools/mod_87_*` 与对应 UID
- 交件点：L2-10 上的背包实例查询接口（趟、章、版本、货键 → 实例 UID 与占格）；真实 ItemInstance 构造同名件；先核唯一归属与资格再交 Mod78Unload.start，开战后只用冻结结果；无实例证据不猜配，原货键版只作样例对照；同件换位、另件移动后原件仍合法自动复核；同名替换、卸下、重复 UID、换趟、旧档缺证据只取消卸货；单关卸货仍有原盾与压舱，核开场、4 秒、6 秒，战中不要求确认

## 交付

- 可测提交：`c1c26c710`（基线 #1944 `291c3cec5`）
- 新增：`core/run/mod_87/` —— `Mod87Bag`（样例背包：每件携带货一个真实 `ItemInstance`，临时 uid 段 1960000000 起、不动全局计数，放进 12×12 `GridInventory`；`query(p, key)` → 趟、章、版本、货键、`[{uid, cells}]`；`move` / `drop` / `pick` 同步原演练；`add_same` / `replace_same` 构造同名件；存读 `to_dict` / `from_dict`，坏档重复 uid 只留记录不占格）、`Mod87Unload`（`choose` / `check` / `start` / `fight`）、`Mod87Run`（存读多一键 `mod87`：背包 + 实例绑定；`HOST_POINTS`）；测试 `tests/run/test_mod_87_unload_identity.gd`；工具 `tools/mod_87_unload_identity.gd`；证据 [table.md](MOD-87-evidence/table.md)
- MOD-78、MOD-20 与 L2-10 原负重规则 / 演练 / 实战一行没改

### 实例身份绑定

- 选定 `choose(p, cfg, bag, st, uid)`：开关开、这一 uid 恰好一件、原 `unload_why` 认才收；绑定 = 趟 + 章 + 实例 uid + 货键 + 物品 id。拒绝只读
- 开场 `start`：先核唯一归属（趟没换、uid 恰好一件、货键与物品 id 没变），通过才合成一份 MOD-78 绑定（布局取当下）交 `Mod78Unload.start`，同一套原 `plan_of` 复核；不过只交一份「没选」，即只取消卸货，盾、03P4、03P3 照原规则，照常开战
- 开战后只用冻结的开场计划：战中不复核、不要求确认；之后再动背包只影响下一场
- 取消原因：`no_evidence`（没有实例绑定，含旧档；不拿 MOD-78 的货键绑定去猜配）/ `trip` / `gone`（卸下）/ `replaced`（实例不在但有同名件：不换绑）/ `dup_uid` / `key_changed` / 开关与原规则原因
- 同件换位、另件移动：uid 不变，仍通过（MOD-78 货键版靠布局版本，这里不受别件移动影响）

### A2 对照（a2_unload，同一种子；全表见证据）

| 操作 | 实例版 | 格挡（前 3 下） | 货键版 |
|---|---|---|---|
| 无 / 同件换位 / 另件移动 | 通过，卸那一件 | 7 7 5 | 通过 |
| 同名替换 | `replaced`，占格 56→56 | 5 5 5 | 通过（认错件） |
| 重复 uid | `dup_uid`，占格不多 | 5 5 5 | 通过 |
| 卸下 / 同名捡回 | `gone` / `replaced` | 5 5 5 | `layout` |
| 换趟 / 关 / 旧档 | `trip` / `disabled` / `no_evidence` | 5 5 5 | `trip` / `disabled` / `no_pick` |

- 单关卸货（03P4 + 03S4，a2_edges）：开、关都与货键版逐字一致；只差 2 秒那下的 +2，4.2 秒、6.4 秒一样；03P4、原盾两边一样
- 存读两轮：实例、uid、占格、绑定、复核与真打逐字一致；读回后卸下即 `gone`

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_87 test_mod_78 test_mod_20 test_p07_brutus_load`（`c1c26c710`） | 通过 1547 项、6 个套件（本卡 50） | 0 |
| `godot --headless --path . --script res://tools/mod_87_unload_identity.gd -- --out …` | 10 行对照表 | 0 |
| 警告收集（手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`c1c26c710` 独立工作树） | 通过 62185 项断言、447 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局与真实背包界面：原演练没有实例，本卡的样例背包是自建的 12×12 盘（形状、旋转按真实物品）；接真实背包时换成正式背包的 uid 与占格查询即可

### 想请 Codex 定的四点

1. 同名替换、卸下后捡回都记 `replaced`（实例不在、有同名件）—— 要不要与 `gone` 合并成一个原因？
2. 「趟」仍按原演练一章；同章内存读不算换趟 —— 可以？
3. 旧档带 MOD-78 货键绑定也按 `no_evidence` 取消，不按货键找唯一一件补绑 —— 照这样？
4. 样例背包用临时 uid 段（不动全局计数）；接正式背包时改用正式 uid —— 可以？
