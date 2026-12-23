# P05-7 · 最终候选（fix-01）

2026-12-16 · [整合单 P05-7](P05-7.md) · [总案 B1～B12](P05.md) · [认领记录](../qa/工作中/fix-01/P05-7-r1.md) · 草稿 PR [#1601](https://github.com/oZlUche/packsoudc/pull/1601) → main（**最终候选，勿合并**）

**候选**：分支 `fix/p05-7-final-r1`，**被测代码 `50e48a7f6`**（= `5df5a7d79` 加导入生成的新套件 `.uid`）；之后的提交只加简报、证据和记录，不动代码。

> **12-16 第二次更新**：按 Codex [B9 裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Process-Coverage.md#b9-decision)修标准制作旧确认重交（`c350deb84`，[B9 简报](2026-12-16-claude-P05-7-B9.md)），并按 [preview-choice](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Transfer-Preview.md#preview-choice) 纳入转移预览修订（`c0d4e5ade` 摘自 #1650 `9f9d5dcab`，`5df5a7d79` 补「玩家滚过不抢回」，[转移预览简报](2026-12-16-claude-QA-Transfer-Preview.md)）。两项合成一个新候选 `50e48a7f6`（`5df5a7d79` 之后只补了新套件的 `.uid`，和全量工作区导入生成的逐字相同）；`a6bc6caf0`、`af934a247` 只作对照。自测见第 6 节开头。

> **12-16 第一次更新**：按 [Codex 裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#p05-null-decision)纳入 [#1620](https://github.com/oZlUche/packsoudc/pull/1620) 的显式空值修订。`a6bc6caf0` 由 #1620 的 `c81e8bca7` 摘取（cherry-pick），代码树和 `c81e8bca7` 逐字节相同（tree `f66daf95c`）。原候选 `af934a247` 只作对照。改动见第 4 节第 2 条，自测见第 6 节，修订简报见 [2026-12-16-claude-QA-Process-Open-Null.md](2026-12-16-claude-QA-Process-Open-Null.md)。

## 1 基线与来源

| 项 | SHA | 说明 |
|---|---|---|
| main 基线 | `cb1154ebf` | 认领时的 main |
| 加工链 | #1388 `4f5caab9f` | 转移起点 `6117448fd` 之后含修复线全部返修；父版 `7f1f9ac2d` |
| 其中刷新 | #1375 `5b17cac53` | 当前 PR 头 |
| 其中补一条 | #1384 `568a1817c` | 当前 PR 头 |
| 更早的 P05 链 | #1367 `cdba50f43`、#1354 `ae7416a2b`、#1337 `8570552b8`、#1316 `59b526cad`、#1378 `6d357d31a` | 都已是候选的祖先（逐个 `merge-base --is-ancestor` 核过） |
| 修复线二补测 | #1602 `62257336c` | 只取三份用例文件，不并分支 |

合流方式：`merge --no-ff 4f5caab9f`（`247d177f0`）。合流基点 `e33e6c0e5`；P05 侧 130 个提交，main 侧 310 个。两边同改的文件只有两份开发页：

- `docs/collaboration/development.md`：留 main 的版本（P05 分支上那份是旧页，不覆盖最新协作记录）。
- `docs/collaboration/推进/development.md`：留 main 全文，P05 分支独有的 26 行照原文追加在页尾「P05-7 整合带入的 P05 分支开发记录」一节。

main 在合流基点之后改的代码只有 `tools/field_kit`，和 P05 不重叠。

## 2 候选上的提交

| 提交 | 内容 |
|---|---|
| `247d177f0` | 并入加工链（见上） |
| `d237dd8b6` | 加工入口回退开关 `process_open`（见第 4 节），版本行 |
| `99de30c00` | 纳入修复线二的 B8 / B10 / B11 补测 |
| `a64e06077` | 基线：全量测试上限 1800 → 3600 秒 |
| `df1a1d9d4` | 基线：field_kit 11 处整数除法标注（同 #1364） |
| `af934a247` | 基线：字集与四个字体子集补「奶 酪 俯」 |
| `a6bc6caf0` | 回退开关显式空值按关并在导入报错（摘自 #1620 `c81e8bca7`，Codex 裁定纳入） |
| `c350deb84` | B9：标准制作报价带配方、成交序号、读档标识，同一份确认只成交一次；空报价不授权；写失败撤回后同报价可重试 |
| `c0d4e5ade` | 转移预览把来源与两键滚进可视区（摘自 #1650 `9f9d5dcab`） |
| `5df5a7d79` | 转移预览 / 最终确认只定位一次，玩家滚过不抢回 |
| `50e48a7f6` | 补新套件 `test_p05_b9_replay.gd.uid` |

后三条是 main 自身的红（见第 6 节），不修的话全量和告警在任何候选上都过不了 B12。#1364 合并时与这里无冲突（文件内容一致）。

**纳入**：P05-1～P05-6 全部代码、配置、存读、计数、待选保护、来源校验、旧档兼容和修复用例；修复线二三份补测（理由：P05-7 第 2 条要求 B8、B10、B11 有常驻用例，原来只是检验线的临时探针）。

**未纳入**：P06、P07 的任何代码（`git diff --name-only cb1154ebf af934a247` 无 p06 / p07 路径）；修复线二 PR 上的其他文件；各分支上的临时探针产物。

## 3 版本

- 版本行：`docs/changelog.md` 新增 v11.81「P05 词条与加工经济（最终候选，待检验放行）」。#1364 等也占 v11.81，谁后合谁顺延。
- 存档版本不变：MetaState `SAVE_VERSION` 10、RunState 9、ShopSession 2。P05 新字段（`craft_ops`、`process_ops`、`fill_ops`、`transfer_ops`、`process_pending`、`found_defs`、`extracted_defs`，实例键 `quality_v`）都有缺省值，旧档读进来按缺省算。
- 规则版本：`affix_rules` 1（不升：已存词条带的 v 只认 1，升了会让所有旧词条判坏；`process_open` 是可选开关，缺省 = 开，旧配置读法不变）、`craft_rules` 2、`ItemAffixes.RULES_VERSION` 1。

## 4 回退方案

按 P05.md「回退优先关新增制作与加工入口，保留读取和待选恢复，降版只用迁移前副本」：

1. **关制作档**：`craft_rules.json` 的 `tiers."0"～"4".on` 设 false，对应稀有度的标准制作不再列出；已做出的东西照常读、卖、用。
2. **关加工**（本候选新增）：`affix_rules.json` 的 `process_open` 三项 `refresh` / `fill` / `transfer` 分别可设 false。
   - 关了的那项：报价与提交都拒绝，原因「这项加工暂未开放」（文案草稿，见第 8 节），一分钱不扣，档不变；铁匠铺对应页签不显示。
   - 刷新关了但档里有待选：刷新页签照常显示，待选照常二选一结清（`choose_refresh` 不看开关）。
   - 省略这个键：三项全开，沿用旧版。显式写空值（`a6bc6caf0` 起）：和非表一样三项都关，导入报错。
   - 导入校验：显式空值、不是字典、未知键、非布尔值都报错。
   - 用例 `tests/run/test_p05_rollback.gd` 30 项（`a6bc6caf0` 起；`af934a247` 时 25 项）、`tests/ui/test_p05_rollback_ui.gd` 9 项；改坏验证：去掉门 8/25 失败、不隐藏页签 2/9 失败、给结清也加门 4/25 失败，均已还原。
3. **品质**：`affix_rules.quality_mode` 可回 `legacy`。
4. **降版**：存档版本没升，所以不会自动留 `.v10.bak`。要换回旧程序，只能用换到 P05 程序之前自己留的存档副本；P05 档给旧程序读，P05 字段会被丢掉。推荐只用上面 1～3 的开关回退。是否为此升存档版本，见第 8 节。

## 5 给 P06 的接口

| 用途 | 入口 |
|---|---|
| 永久属性（词条）存读 | `ItemAffixes.KEY`（实例 state 键 `affixes`）、`ItemAffixes.of(inst)`；锁位 = `affixes.lock` |
| 加工锁 / 待选保护 | `AffixRefresh.HOLD_KEY`（`process_hold`）、`GUARD_KEY`（`process_guard`）；`ItemInstance.is_locked_by_player()` 认它们：不卖、不炼、不拆、不当料、不带出；`AffixRefresh.pending_why(meta, db)` 做完整自洽检查 |
| 成功带出认证 | `RunResult.certify(state, r)` → `MetaState.extracted_defs`；局内发现 `RunState.note_found` → `MetaState.found_defs`；`found_list()` / `extracted_list()` |
| 制造扣料与失败恢复 | `StandardCraft.why_closed / gate_why / plan / craft`；`GameFlow.standard_craft(id, mode, quote)` 存盘失败整单撤回（含仓库顺序与置入序号）；`50e48a7f6` 起报价必带（空报价不授权），同一份确认只成交一次 |
| 加工 | `GameFlow.refresh_affix / choose_refresh / fill_affix / transfer_affix`，失败全回滚；计数 `process_ops`（刷新种子 = `process_ops − fill_ops − transfer_ops`） |

接口对应 SHA：`50e48a7f6`（和 `a6bc6caf0` 相比只有 `standard_craft` 的报价要求变了：调用方要传 `StandardCraft.quote_key(plan)`）。

## 6 自测

Godot 4.7.1，新候选 `50e48a7f6`（全量在 `5df5a7d79` 的独立工作区上跑，导入生成的 `.uid` 与 `50e48a7f6` 补的一致，工作树相同）：

| 运行 | 结果 |
|---|---|
| B9 新套件 + 写失败旧用例 `-- test_p05_b9_replay test_qa_craft_order` | 2 套件 120 项 EXIT 0；B9 套件放在旧代码上 30 / 85 失败，五个单点变异各自失败（[明细](evidence/2026-12-16-p05-7-b9/tests.txt)） |
| 转移界面 `-- test_p05_transfer_ui` | 239 项 EXIT 0；去掉「玩家滚过不抢回」1 / 239 失败 |
| 相关 `-- p05_ craft smithy transfer` | 36 套件 5110 项 EXIT 0，SCRIPT ERROR 0 |
| 静态告警 | 1427 个脚本，共 0 条 |
| 全量 `bash tools/test.sh --full`（独立工作区） | 470 套件 64980 项，跳过 0、未覆盖 0；SCRIPT ERROR 0、非预期 ERROR 0；内容一致 38 种；脚本 1427 个；告警 0；EXIT 0。测试段 1705 秒，整轮 30 分 26 秒。比 `a6bc6caf0` 多 105 项 = B9 新套件 85 + 转移界面 20；其余调用报价的 13 个套件逐个在两个 SHA 上跑，断言数相同。[摘要](evidence/2026-12-16-p05-7-final/full_50e48a7f6.txt) |

上一候选 `a6bc6caf0`（对照；代码树和 `c81e8bca7` 相同，定向结果在同一棵树上跑）：

| 运行 | 结果 |
|---|---|
| 回退开关 `-- p05_rollback` | 2 套件 39 项（30 + 9）EXIT 0；同样的新用例放在旧代码上跑，3 / 30 失败 |
| P05 定向 `-- p05 p04_rules` | 32 套件 5011 项 EXIT 0，SCRIPT ERROR 0 |
| 静态告警 | 1426 个脚本，共 0 条 |
| 全量 `bash tools/test.sh --full`（独立工作区） | 469 套件 64875 项（比原候选多 5 项，就是新增的用例），跳过 0、未覆盖 0；SCRIPT ERROR 0、非预期 ERROR 0；内容一致 38 种；脚本 1426 个；告警 0；EXIT 0。测试段 1820 秒，整轮 32 分 22 秒。[摘要](evidence/2026-12-16-p05-7-final/full_a6bc6caf0.txt) |

原候选 `af934a247` 的自测（对照）：

| 运行 | 结果 |
|---|---|
| P05 定向 `-- p05`（`247d177f0` 上） | 26 套件 4161 项 EXIT 0 |
| 回退开关两份 | 25 + 9 项 EXIT 0 |
| 修复线二补测 `-- /test_p05_7_` | 3 套件 629 项 EXIT 0 |
| 字体覆盖 `-- /test_fonts_168.gd` | 42 项 EXIT 0 |
| 静态告警 `tools/warnings.sh` | 1426 个脚本，共 0 条 |
| 全量 `bash tools/test.sh --full`（独立工作区） | 469 套件 64870 项，跳过 0、未覆盖 0；SCRIPT ERROR 0、非预期 ERROR 0；内容一致 38 种；脚本 1426 个；告警 0；EXIT 0。测试段 1824 秒，整轮 32 分 27 秒 |

测试段 1824 秒已超过原来的 1800 秒上限，所以第 2 节的上限提交是必需的。

`247d177f0` 上的第一次全量是红的，原因都在 main 自身：第 1800 秒被截断（无结束摘要）、`test_fonts_168` 缺「奶 酪 俯」、11 条整数除法告警。SCRIPT ERROR 0。第 2 节后三条提交逐一修掉。

证据：[evidence/2026-12-16-p05-7-final/](evidence/2026-12-16-p05-7-final/)。

## 7 未覆盖

这里只列，不判；由检验线在同一候选上定。

- 修复线二自报的缺口：
  - B9 进程中断点没有常驻用例（`50e48a7f6` 补了旧确认重交、写失败重试和「成功后退出再读档」的常驻用例，仍没有在写盘中途杀进程）。
  - B10 只走尘制能做的配方：金档大魔导杖的宝石只认真料，不在这条路线里；它的真卖真炼在 `test_p05_gold` 的 B10 里。
  - 随机摊 / 散货摊来源、按格条件休眠、三档自动图形没有常驻用例。
- B8 基线表之外的三件：`blessed_longbow`、`blessed_shield`、`tibia_violence` 现在可加工，但 12-15 的刷新基线表里没有（main 后来加的），它们的配对没有独立期望。
- 真人体验、实机：另列待统一验证。

## 8 待 Codex 定

1. 关闭提示文案草稿 `process.closed`：「这项加工暂未开放」/ "This service isn't open right now"。
2. 降版副本：要不要为 P05 升 `SAVE_VERSION`（10 → 11），让读档时自动留一份 `.v10.bak` 作为「迁移前副本」？升了会动所有存档的版本号，本候选没升。
