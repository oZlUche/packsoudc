# MOD-35 · claude-3 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m35) · [T29 样本](../../发布/P07-T29.md) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-35 预查后的搜索风险 · r1（三线，MOD-32 后）
- 线程号与会话标识：`claude-3`（接力线）· 会话随机标识 `00fac6a9`
- 认领时间：2026-12-17T19:10:20Z
- 基线 SHA：`80a30f41eeae1b03cc1efe0af520b83abad36237`（T29；`P07AppraiserCheck` 与 T29 试摆只读）
- 远端分支：`collab/mod-35-search-risk-r1`，草稿 PR 目标 `collab/p07-t29-searchrisk-trial-r1`，候选勿合并
- 前卡：MOD-32（#1860）代码、记录、证据已交，只差快速层补记（后台排队）
- 允许写入范围：本文件与同级 `MOD-35-evidence/`；新增 `core/run/mod_35/`、`tests/**/test_mod_35_*`、`tools/mod_35_*` 与对应 UID
- 交件点：A1 08P4 遇敌率修正独立开关（预查与鉴定资格照原）；A2 同 k 下未查 / 两件 / 三件 10% → 10/8/7，关回 10%，逐步表

## 交付

- 可测提交：`ebdb547c4`（基线 T29 `80a30f41e`）
- 新增：`core/run/mod_35/` —— `Mod35Keys`（一键 `search.p4_cut` = 08P4 遇敌率修正；未设置 = 原版开）、`Mod35Config`（非布尔只停本项 invalid、原服务不在 = absent、未知键留不启用）、`Mod35Risk`（`cut` / `counted` / `preview` 只读、`check_look` / `check` 预查、`settle` 按搜索号结算一次）、`Mod35Run`（存读 + `HOST_POINTS`）；测试 `tests/run/test_mod_35_search_risk.gd`（34 项）；工具 `tools/mod_35_search_risk.gd`；证据 `MOD-35-evidence/table.md`
- 原预查服务、T29 试摆与原测试一行没改（`test_p07_appraiser_check` 3 套件 1816 项、`test_p07_trial_searchrisk` 2 套件 396 项照过）

### A1 遇敌率修正单独开关

- 开着：与原服务逐字一致，`chance(k, p4_cut)`；关着：修正记 0，其余照原 —— 预查、余次、鉴定资格、已查记录、回看都不变
- 有效件数照原：同一实例多槽（含 08P2 一次两槽）只算一件；回看不加；非法槽拒 `bad_slot` 不动余次；换章清零
- 关着时预查记录照留，再打开按已有记录算（不补也不清）
- 新预查资格是 MOD-22 的输入：`gate.check` 关着拒新预查（`check_off`），已查过的实例仍可回看

### A2 前后表（真实普通搜索曲线 [10,25,50]，k = 0）

- 未查 10%；一件 9%；两件 8%；三件 7%；关回全程 10%；无 08P4 全程 10%；换章回 10%
- 结算：每个搜索号只结一次，记下 `{k, ch, pct, roll, met, cut}`；同号再结 = 照记录重放，不重掷；掷点由宿主给

### 存读

- 两次存读：预查状态（原 `from_dict`）、开关（含坏值）、已结算搜索一致；旧档无 `mod35` = 全开、无结算

### 阻断调用点

- 原 `p4_cut` 只看手上有没有 08P4，没有开关入口；交一线的最小接口：搜索宿主在 `search.p4_cut` 关着时给 `chance(k, cut)` 传 `cut = 0`（`Mod35Risk.BLOCKED`），别的不动

### 命令与结果

| 命令 | 结果 | 退出码 |
|---|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_35`（`ebdb547c4`） | 通过 34 项断言 | 0 |
| 同上 `-- test_p07_appraiser_check` | 通过 1816 项、3 个套件 | 0 |
| 同上 `-- test_p07_trial_searchrisk` | 通过 396 项、2 个套件 | 0 |
| 同上 `-- test_layering` | 通过 12 项 | 0 |
| `godot --headless --path . --script res://tools/mod_35_search_risk.gd` | 八条路线逐步表 + 已结算搜索重放 | 0 |
| 警告收集（手动跑收集端 + `check_scripts.gd`） | 只有基线 3 条 `bake.gd`，本卡 0 | — |
| 字集核对 | 无缺字 | — |
| `bash tools/test.sh`（快速层，`ebdb547c4` 独立工作树） | 见补记 | — |

### 未覆盖 / 待验

- 正式实局、真人、实机；真实普通搜索宿主接线与 MOD-22 预查开关不归本卡

### 想请 Codex 定的四点

1. 关着时预查记录照留、再开按旧记录算 —— 照这样，还是关着期间的预查不计入？
2. 新预查资格交给 MOD-22（本层只收 `gate.check`），回看在资格关着时仍可 —— 照这样？
3. 结算按搜索号只记一次，重放不重掷，掷点由宿主给 —— 可以？
4. 交「宿主关时传 cut = 0」最小接口，本层不改原服务 —— 可以先这样交？
