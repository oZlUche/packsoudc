# MOD-86 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m86) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-86 返程落地与地面满位后的补放 · r1（三线第十一次续单第一单）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `21cc1037`
- 认领时间：2026-12-18T01:07:11Z
- 基线 SHA：`180e5f001bd527be15919b8cdb6d63df8453408d`（#1928 MOD-69；`core/run/mod_69/` 与 L2 原返程演练只读）
- 配套测试：无外置配件
- 远端分支：`collab/mod-86-return-placement-r1`，草稿 PR 目标 `collab/mod-69-return-gate-r1`，候选勿合并
- 前卡：MOD-81（#1951）已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-86-evidence/`；新增 `core/run/mod_86/`、`tests/**/test_mod_86_*`、`tools/mod_86_*` 与对应 UID
- 交件点：_land / _settle 的实际安置与 land_plan 的表现分开；按节点和 UID 给安置记录与可选落地演出，关表现不改存放、标记和队列；恢复时核实物归属，不按整批 landed 推断每件已落地；只收已结清批次；同批一空位、多件等待、拾起腾位、放回、换点、重读；等待件按原顺序只补放一次；关发现仍能取放旧件；正常 / 减动效 / 无演出三模式地面与背包 UID、位置、负重一致，重播不重建物品

## 交付

- 可测提交：`1d921b2a8`（基线 #1928 `180e5f001`）
- 新增：`core/run/mod_86/` —— `Mod86Place`（`mode_of` / `placement` / `show` / `audit` / `pick` / `put`）、`Mod86Run`（存读照 MOD-69 / Mod19Run，多一键 `mod86`：演出模式原值 + 补放簿；读回附逐件归属核对；`HOST_POINTS`）；测试 `tests/run/test_mod_86_return_placement.gd`；工具 `tools/mod_86_return_placement.gd`；证据 [table.md](MOD-86-evidence/table.md)
- MOD-69 / MOD-19 与 L2-08 原返程演练（`_land` / `_settle` / `land_plan`）一行没改

### 存放与演出分开

- 存放 `placement`（只读）：每个节点地面上的 UID、位置与来路（落地 / 补放 / 放回 / 读档），等位队列（原顺序），背包 UID，移动负重，地点标记；全部从真实容器读，不含任何演出字段
- 演出 `show(p, n, mode)`（只读）：只收已结清（state landed）的批次，待选或遭遇中拒 `mod86:not_settled`；模式 normal / reduced / none，由原 `land_plan` 给延迟与掉落，位置取实际存放位置；只为此刻确实在该点地面上的件出演出；不认识的模式值只停演出（none，原因 invalid）
- 归属 `audit`（只读）：逐件把记录去向与真实容器对照，列出重复归属（twice）、记录与实物不符（mismatch）、批次说落了而实物不在（landed_missing）；不按整批 landed 推断
- 取放 `pick` / `put`：原取放（发现开关不管取放），回执带这一步补放了哪几件（原顺序），补放簿记每件次数；读回时原 restore 补放的件也计入

### A2 对照（挤地面样本，每点两格）

| 场景 | 结果 |
|---|---|
| 原演练平常 / 减动效 × 演出 normal / reduced / none | 地面与背包 UID、位置、负重、标记、等位六组一致；只有延迟与掉落不同；none 不演 |
| 演出重播 | 结果一样，不建新物品、不动 uid 计数 |
| 首访 4 号放下一件旧物占位后，三件一批 | 一件落地，后两件按原顺序等 |
| 拾起旧物 → 拾起这批第一件 → 再拾 → 放回 | 先等的那件、后等的那件依次补放，各一次；没有等待件时不再补放；放回地上又满时拒 |
| 换点 | 不能隔空捡，可放在脚下 |
| 关发现（`return.judge` 关）回访 | 不出新批；取放与补放照常 |
| 读回两轮 | 存放一样、归属全对、补放簿每件仍一次 |
| 存档里删掉地上一件 | 归属核对列出 mismatch + landed_missing，演出不演它；腾出的位子读回时等待件补放一次 |
| 存档里同一件又在包里 | 列出 twice |

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_86 test_mod_69 test_mod_19 test_p07_scavenger`（`1d921b2a8`） | 通过 1148 项、6 个套件（本卡 42；MOD-69 / MOD-19 与原返程套件照过） | 0 |
| `godot --headless --path . --script res://tools/mod_86_return_placement.gd -- --out …` | 三模式 6 行 + 补放 8 行 | 0 |
| 警告收集（手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`1d921b2a8` 独立工作树） | 通过 61786 项断言、447 个套件；实际退出码 1，只来自基线（3 条 `bake.gd` + 5 条「child window exclusive」错误） | 1（基线） |

### 未覆盖 / 待验

- 正式实局、界面动画；补放的位置沿用原 `next_free_spot`（不是落地计划的位置）；原 restore 自己会补放，本层只在读回后计入补放簿

### 想请 Codex 定的四点

1. 演出模式坏值只停演出（none），而不是退回 normal —— 照这样？
2. 补放演出不在本卡（补放件不出落地演出，只在存放里记来路 settle）—— 可以？
3. 读回时原 restore 的自动补放照原规则保留，本层只计数不阻止 —— 照这样？
4. 归属核对只列问题、不自动修复 —— 照这样？
