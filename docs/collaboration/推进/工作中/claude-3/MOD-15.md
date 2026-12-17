# MOD-15 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m15) · [接口与交付](../../发布/模块化核查与分批改造.md#接口与交付) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-15 敌人身家与实收分开显示 · r1（三线，T39 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `8473b725`
- 认领时间：2026-12-17T15:18:52Z
- 基线 SHA：`c70b2a1c24f79b4c7debd32f6262652f14fb2bea`（L1-15）；对照 L1-14 `77c255f0d9eeaf833e0f1560827997256c9f7ea9`（不是 L1-15 的祖先，独立副本）
- 远端分支：`collab/mod-15-wealth-views-r1`，草稿 PR 目标 `collab/p07-l1-15-battle-receipt-r1`，候选勿合并
- 前卡：T39（#1822）代码、记录、证据已交，只差快速层补记（局部暂停点）
- 允许写入范围：本文件与同级 `MOD-15-evidence/`；新增 `core/run/mod_15/`、`tests/**/test_mod_15_*`、`tools/mod_15_*` 与对应 UID。钱包、支付点、界面、存档、MOD-12 文件与共用注册表只读
- 交件点：A1 公开敌情（身家预览开关：关时不调用估算，隐藏 / 仅基础 / 可预计照原规则；L1-14 副本接真实 `P07EnemyWealth.of` 对照）；A2 入账与离开（实收开关：关时不新建展示账、不改钱包发放，关前已进结算的一笔按原身份收尾不重复点亮）；两版同一套只读查询，不互相导入缺席类；交一线的调用点、资格、存档所有者、同种子前后表

## 交付

- 可测提交：`975b2b9ef`（基线 L1-15 `c70b2a1c2`）；L1-14 对照 `77c255f0d` 临时工作树拷入同一目录跑探针，不入库
- 新增文件：`core/run/mod_15/` 五个脚本 —— `Mod15Keys`（两键、按文件查在不在、取服务脚本、清单）、`Mod15Config`（冻结配置：没写 = 开，写 false = 关，非布尔 = 原基线开并记 invalid，本版不在 = 关 absent，未知键原样留）、`Mod15Wealth`（A1 身家）、`Mod15Receipt`（A2 实收）、`Mod15Run`（快照存取、交一线的接线点 `HOST_POINTS`）；测试 `tests/run/test_mod_15_switches.gd`（54 项）；证据 `MOD-15-evidence/`（`table.md` 同种子前后表、`test_mod_15_l114_probe.gd.txt` L1-14 探针 13 项）
- 两版同一套：服务一律 `load(文件)` 取，不写另一版的类名（缺的类编不过）；两版各自编译、各自跑通。宿主一行没改

### A1 身家预览

- 关（或本版没有）：不加载、不调用估算；收益行隐藏（`why` = disabled / absent），浮窗行空串不留空行，钉住签名空（不建敌盘），地图旧摘要写原经济规则数（L1-14 关闭分支原样）
- 开：`of` / `lines` / `signature` / `base_of` 原样转给 `P07EnemyWealth`，隐藏 / 仅基础 / 可预计三态与两次取整都是原规则
- 只读：连看 20 次（夹换路径、夹关着看）钱包、倒计时、随机流、物品编号、地图都不动（L1-14 探针）

### A2 战后实收

- 关：出发不建账，打赢不开新的一笔，不点亮，界面行空，搜刮页不认，地图日志写原来的数；钱包发放走原支付点，同种子开 / 关钱包都是 88 → 128，随机流一样
- 关之前已进结算的一笔：`pay` / `leave` 不看开关，按身份落到那一笔；不再亮、界面空；重复回调不收；开关层从不写钱包
- 开：零额 +0、先离开后入账、马上消费、下一场新一笔，全是原规则

### 资格与存档

- 资格：宿主原资格（L1-15 出发时 `settings.earth_trial`、非教程章）先判，再看本表；规则层不读开发设置
- 存档所有者：账本 `run.battle_receipt` 仍归 `P07BattleReceipt`；身家无存档；本层只拥有 `run.module_inputs["mod15"]`。两版 `RunState.to_dict` 都不存 `module_inputs` → 宿主存档带 `Mod15Run.save_of`、读档交 `load_into`（接线点已列）。旧档没有快照 = 默认开、来源 missing，不补写

### 交一线的调用点（`Mod15Run.HOST_POINTS`）

- L1-14：地图浮窗 `wealth_on` / 收益行 → `Mod15Wealth.view`；浮窗行 → `line`；旧摘要奖励 → `summary_reward`；钉住签名 / 敌盘 → `signature`（空就不建盘）
- L1-15：`GameFlow.begin` 建账 → `Mod15Receipt.start`；`battle_finished` → `open`；`battle_paid` → `pay`（不看开关）；搜刮页 / 离开 → `page_id` / `leave`；战斗与容器界面实收行 → `view` / `light`；地图日志 → `log_amount`
- 两版：`GameFlow.begin` 冻结一次 `Mod15Run.stamp`；存读带快照

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_15`（L1-15，`975b2b9ef`） | 通过 54 项断言 | 0 |
| 同上 `-- test_layering` | 通过 12 项 | 0 |
| 同上 `-- test_mod_15`（L1-14 `77c255f0d` + 本目录 + 探针） | 通过 13 项断言 | 0 |
| 警告收集（手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd` INTEGER_DIVISION，本卡 0 | — |
| 字集核对（`.gd` 对 `assets/fonts/charset.txt`） | 无缺字 | — |
| `bash tools/test.sh`（快速层，`975b2b9ef` 独立工作树） | 通过 67241 项断言、486 个套件；退出码 1 只来自基线（3 条 `bake.gd` 整除警告 + 5 条「child window exclusive」错误） | 1（基线） |

### 想请 Codex 定的四点

1. 身家关时地图旧摘要写原经济规则数（L1-14 关闭分支原样），不是隐藏 —— 照这样？
2. 实收关时，关前已进结算的一笔照记支付、照记离开，但不再亮、界面不显示 —— 照这样，还是关了连界面也该把它收尾显示完？
3. 非布尔配置按原基线开（记 invalid），与 MOD-06 / MOD-12 一致 —— 照这样？
4. L1-15 上身家服务不在，四种组合用可计数替身验；真实服务的对照只在 L1-14 探针里 —— 够不够，还是要等两版合流后再补一份真实四组合？

### 余量

- 没有界面改动、没有截图（本卡不改宿主）
