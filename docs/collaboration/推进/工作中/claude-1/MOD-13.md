# MOD-13 · claude-1 工作记录

[任务卡](../../发布/模块化核查与分批改造.md#m13) · [11 A2 答复](../../acceptance.md#manifest-workshop) · [接单流程](../../多线程接单方案.md)

## 认领

- 任务号与轮次：MOD-13 工坊候选接线 · r1（一线，MOD-10 后）
- 线程号与会话标识：`claude-1`（接力线）· 会话随机标识 `d2182e65`
- 认领时间：2026-12-17T23:23:03Z
- 基线 SHA：`360af4397061248e45660883a678f94f9da805f8`（collab/mod-p05-snapshot-r1）
- 远端分支：`collab/mod-13-workshop-host-r1`，草稿 PR 目标 `collab/mod-p05-snapshot-r1`，候选勿合并
- 目标：取 #1815 d787cf548 的 core/meta/mod_11/、两套测试、工具与 UID；接 Mod11WorkshopSwitches.resolve 与 rules_for 到本候选工坊设置、报价、提交、待选恢复和界面入口，保留原分档规则；A1 各开关与按钮及直调一致，A2 实跑刷新→关新刷新→存退选定→补槽→禁转移及逆序
- 允许写入范围：本文件与同级 `MOD-13-evidence/`（含 `.gdignore`）；工坊设置、报价、提交、待选恢复与界面入口调用点；取件文件；新增 `tests/**/test_mod_13_*`、`tools/mod_13_*` 及 UID。不写回原整合或修复分支，不改正式默认值
- 交件点：A1 开关与按钮、直调一致 + 测试；A2 实跑链路及逆序 + 回退套件复跑

## 交件 A1/A2（r1）

- 取件 `b0fc8e305`：#1815 d787cf548 的 core/meta/mod_11/（三文件 + UID）、tests/run/test_mod_11_workshop{,_a2}.gd、tools/mod_11_workshop.gd，原样。
- 代码与测试 `760af1bcb`；全量后修正 `16826cd23`（代码注释和测试名里的「坊」不在字集里，换成「工作台」；`refresh_quote` 参数改名，消掉遮蔽告警）。

### 接线（GameFlow「MOD-13 工坊开关接线」一段）

- `workshop()`：`Mod11WorkshopSwitches.resolve(ItemAffixes.rules(), StandardCraft.rules(), workshop_overrides())` 加 `rules_for` 关好的两份规则表副本；原表、覆盖不变时沿用。原表不改，正式默认值不改。
- 开发覆盖 `workshop_overrides()`：`settings.module_switches`（本基线没有，MOD-04 并入后自动读）加替身 `workshop_dev`，只取 `workshop.*`。旧名 `items.affix_lock` 并到 `workshop.first_lock`，两名同在且任一合法「关」就关，坏值不算。覆盖只能关（解析层保证），不进存档。
- 报价包装，按钮与直调共用：`refresh_quote` / `fill_quote` / `transfer_quote` / `craft_quote` / `craft_listed` / `process_open`。提交入口 `refresh_affix`、`fill_affix`、`transfer_affix`、`standard_craft`、`forge` 都按同一份规则表判。
- 首次锁位：刷新开、物品无加工位、`first_lock` 关时，报价单列「首次锁定位暂未开放」/ "First slot locking is unavailable."，不出指纹，并且先于钱尘、候选原因。诊断码放在报价的 `why_code`。已锁件原位只收刷新费，锁位不变。
- 换位文案定稿为「只能刷新已锁定的位置（第 N 条）」（`refresh.locked_other`，标出原位）。
- 待选未结时，补一条和转移的报价与直调都写「请先选定上次刷新的词条（在「词条刷新」里）」（`fill.pending` 定稿）。`fill_affix` / `transfer_affix` 在原服务前先判「暂未开放」和待选：转移原服务对旧报价会先报「报价过期」，所以拿付款前的报价直调时，本层先给待选这一句。
- 同一待选原样重交仍走原有判重：关着也不重抽、不重扣。结清不看开关，只能结一次。
- 分档：档被开关关掉时，`craft_listed` 为假，铁匠铺回到原补缺路线，和原配置关档一样。直调 `standard_craft` 拿开着时的报价，也直接给「这一档的标准制作还没开」，什么都不动。`StandardCraft.plan/craft`、`Smithy.forge` 增加可选规则表参数，关档产物照原版记旧品质。
- 界面：铁匠铺页签 `group_open` 改读 `flow.process_open`；标准制作清单与报价、补一条格子、刷新纸、补一条纸、转移纸都改走 GameFlow 包装。首次锁位关时，刷新纸不再显示锁位警告。

### 自测

| 套件 | 结果 |
|---|---|
| test_mod_13_workshop_host（覆盖读取、逐键关、首次锁位新旧名、待选、关档、A2 正序、逆序、旧档） | 通过 |
| test_mod_13_workshop_ui（中英：页签收起、首次锁位原因与付费键、直调同句、去掉覆盖） | 通过 |
| 定向复跑 test_mod_11、test_p05_rollback、test_layering、test_p05_refresh/fill/transfer/craft/gold | 2393 项通过 |
| UI 复跑 test_p05_rollback_ui、refresh/fill/transfer/smithy_ui、test_theme 及本卡 UI | 916 项通过 |

全量（760af1bcb）：65222 项中 4 项失败，都是「坊」字不在字集里（168 字体），另有 1 条遮蔽告警。修正后重跑 test_fonts_168 和 test_mod_13，全部通过；告警 0。

A2 两条链路在 `run_chain` 和 `run_chain_reverse` 中实跑：真实 GameFlow，重读存档代表存退。逐步核对钱、尘、操作与补槽、转移计数、uid 集合、同报价重发、重读后落盘。`run_old_save` 核对：旧档没有工坊键也照读，默认全开；关开关后存档里没有工坊键。

### 给 Codex 的问题

1. `refresh.locked_other` 定稿后保留了「（第 N 条）」来标出原位。英文为 "Only the locked slot (affix N) can be rerolled"。
2. `fill.pending` 定稿后在句尾补了「（在「词条刷新」里）」，用来指向原待选。如果只要裸句，删掉括号即可。
3. 开发覆盖现在走替身 `workshop_dev`，并兼读 `settings.module_switches`。MOD-04 的设置页并入这个候选后不用再改，但面板是否单列工坊键由 04 和 Codex 决定（裁决说旧名不另列一行）。
