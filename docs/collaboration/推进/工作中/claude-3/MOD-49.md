# MOD-49 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m49) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-49 背包负重与佯退共用一场闪避 · r1（三线，MOD-47 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `b62b601e`
- 认领时间：2026-12-17T21:27:02Z
- 基线 SHA：`13d6a53e18a85995bd790faa9b975f206b364665`（#1877；`core/run/mod_33/` 与原闪避规则只读）
- 配套测试：仅取 #1885 `1d22d356782d345e6070a3ebf14bbb7bca555784` 的 `core/run/mod_34/`、`tests/run/test_mod_34_*`、`core/run/faith/p07_trial_dodge*.gd` 及 UID，只在临时副本配测，不提交
- 远端分支：`collab/mod-49-load-feint-r1`，草稿 PR 目标 `collab/mod-33-hide-load-r1`，候选勿合并
- 前卡：MOD-47（#1888）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-49-evidence/`；新增 `core/run/mod_49/`、`tests/**/test_mod_49_*`、`tools/mod_49_*` 与对应 UID
- 交件点：A1 Mod33DodgeRules 的背包行 / 实重 / 空格 / start 结果取有效常驻与额外层交 Mod34FeintRules.fix 的 base.hide / base.light，固有层不重复，存档 / 趟 / 场次绑定，战中一份状态逐事件 send；A2 T24 换轻四份轻步（常驻 20、五层、45%）接 T22 必闪，四键 16 组

## 交付

- 可测提交：`7f6fe1936`（基线 #1877 `13d6a53e1`）
- 新增：`core/run/mod_49/` —— `Mod49Keys`（不新增键：`dodge.hide` / `dodge.light_step` 归 MOD-33，`action.feint` / `dodge.lean` 归 MOD-34；MOD-34 按文件路径取，不在时固定方案与战中事件拒 `mod49:mod34_absent`）、`Mod49Config`（一份表与开发覆盖拆给两边的 resolve）、`Mod49Fight`（`open` / `input` / `start_of` / `options` / `choose` / `ticket` / `fix` / `send` / `next_scene`）、`Mod49Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_49_load_feint.gd`；工具 `tools/mod_49_load_feint.gd`；证据 `MOD-49-evidence/table.md`
- MOD-34 文件不进本支：配套副本 = 本支 + #1885 `1d22d3567` 的 `core/run/mod_34/`、`tests/run/test_mod_34_feint.gd`、`core/run/faith/p07_trial_dodge.gd` 及 UID（另取 `tests/run/test_p07_trial_dodge.gd` 只跑不提交；临时工作树）。本支单跑 24 项（开场照算，固定方案与事件只拒不写），配套副本 119 项
- 原闪避规则、T24、T22、MOD-33、MOD-34 一行没改；字库没有「佯」，代码与表里写「假退」（键名 `action.feint` 不变）

### A1 合成一次开场

- `Mod33DodgeRules.start` 按 T24 背包行（实例、实重、空格、换轻）与躲藏 / 轻步两键给出有效常驻与额外层数（轻步关 = 0），原样交 `Mod34FeintRules.fix` 的 `base.hide` / `base.light`；`light` 只给额外份数，`fresh` 自己加固有一层：交过去仍是五层 45%，没有变六层
- 方案（普通 / 假退）与借势份数归 MOD-34；确认凭据绑存档、趟、场、背包行、空格、实重、换轻、持牌、方案与四键有效值，外加 MOD-34 自己的凭据。换货（卸 B）、改方案、改躲藏键、换场 = `mod49:stale`；显示后关假退 = `mod34:feint_off`（不改成普通开战）；无牌只有普通开战，选假退拒；普通开战始终可另选；锁定后再固定拒
- 战中只有一份 `P07AndreusCombosDodge` 状态，每个事件调一次 `Mod34FeintRules.send`，同号重发回原回执（不再耗必闪、不再回耐）
- 存读按 Godot 文本存一场（格子坐标与整数原样回来）；两次读回后改键继续送事件，与不中断逐字一致，锁定快照不变；下一场按新键重读

### A2 必闪之后的第一击

- T24 换轻 + 四份轻步：常驻 20、五层、45%。接 T22：持续伤 A 2、三段同击 B 9、不可闪 C 4、单击 D 6
- 假退：必闪只耗 B、D，取样 0，五层不减，耐力 4 → 7 → 10；实损 6。关借势：必闪照用，实损仍 6，耐力停在 4
- 随后 E 掷 44：闪过，余 2 层，下击 30%；掷 45：命中，余 5 层，下击 45%
- 四键 16 组（证据第四节逐组：方案、常驻、层、开场、取样、实损、回耐、E 掷 44 后余层与下击）：两种 25% 分开——关躲藏 = 常驻 0、五层；关轻步 = 常驻 20、只剩固有一层；关假退走普通开战，B、D 各取样一次（掷 99 命中），实损 21

### 阻断调用点

- T24 / T22 演练各自建闪避状态、各自受击：开场与战中统一走 `Mod49Fight.fix / send`（`Mod49Run.HOST_POINTS`）

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_49`（本支 `7f6fe1936`） | 通过 24 项（MOD-34 不在：开场照算，其余只拒不写） | 0 |
| 同上（配套副本：本支 + #1885 `1d22d3567`） | 通过 119 项 | 0 |
| 同上 `-- test_mod_34`（配套副本） | 通过 29 项 | 0 |
| 同上 `-- test_mod_33` | 通过 33 项 | 0 |
| 同上 `-- test_p07_trial_dodge`（配套副本另取 #1885 的原测试，只跑不提交） | 通过 39 项 | 0 |
| 同上 `-- test_p07_andreus_combos` | 通过 1121 项、5 个套件 | 0 |
| 同上 `-- test_p07_trial_loadhide` | 通过 982 项、3 个套件 | 0 |
| 同上 `-- test_layering`（配套副本） | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_49_load_feint.gd`（配套副本） | 开场 + 两组逐事件回执 + 掷 44 / 45 + 16 组 | 0 |
| 警告收集（配套副本，手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字（「佯」改「假退」后） | — |
| `bash tools/test.sh`（快速层，`7f6fe1936` 独立工作树） | 通过 63057 项断言、455 个套件；退出码 1 只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、真人、界面；事件取样用固定掷点（99 / 44 / 45）；MOD-34 合流后本支单跑的 24 项自动变成 119 项

### 想请 Codex 定的四点

1. 改方案后旧凭据拒在本层（`mod49:stale`），MOD-34 自己的 fix 不比方案 —— 照这样？
2. 显示后关假退回 MOD-34 的 `feint_off`、显示后关躲藏 / 轻步回本层 `stale`（开场变了）—— 两种原因分开，可以？
3. 关假退时 16 组表按普通开战列，T22 两击照原掷 99 命中、实损 21 —— 这样对照可以？
4. 存档整场按 Godot 文本（`var_to_str`）存，格子坐标不丢 —— 可以，还是要拆成 JSON 坐标对？
