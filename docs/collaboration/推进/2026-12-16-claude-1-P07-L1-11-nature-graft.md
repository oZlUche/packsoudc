# P07-L1-11 r1 · A2：自然接枝，将一半转给对方（claude-1 简报）

- 卡：[P07-L1-11](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-11.md) A2；按 [接枝裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#pantheon-graft)。A1 见 [2026-12-16-claude-1-P07-L1-11-nature-clue.md](2026-12-16-claude-1-P07-L1-11-nature-clue.md)。
- 分支 `collab/p07-l1-11-nature-graft-run-r1`，PR [#1605](https://github.com/oZlUche/packsoudc/pull/1605)，候选，勿合并。
- **A2 可测 SHA = `59d9f7595`**（代码、测试、截图工具与证据同一提交）。接枝本身用 L2-05 `9b20581f9` 的 `P07NatureGraftEffect` 原样（`04230a71b` 引入）：首笔判定、拆半、轮回、护佑、收割、不递归都不另写。

## 入口

A1 的「接枝」在普通选牌处接受（或账号发现后开着偏好，下一趟直接「选用」）→ 本趟之后每一场真实战斗：自然规则前后接 L2-05 两条。每战第一次至少带来 2 层新生的治疗，N/2（向下取整）层转给对手化作枯萎，其余留下，实回不变。

## 接到真实战斗的地方

| 项 | 落点 |
|---|---|
| 编进玩家 | `P07NatureGraftRun.around_nature`：接受了 = `P07NatureGraft.attach`（自然规则前后各一条），不再放线索规则 |
| 一场的账 | `P07NatureGraftRun.account`：读本方 L2-05 战记 → {why, n, keep, move, landed, found}；没有接枝规则的一场 = 空 |
| 发现 | 只有对手实际接住正层数（L2-05 的 found 那条且 landed > 0）才记；转出却没落层、没有对象、只一层都不记；只记第一次；真实战斗交到 GameFlow 时按战斗键去重 |
| 账号 | `MetaState.nature_share`，结算时 `P07NatureGraftRun.commit`（和结算同一次落盘，战败也留），`GameFlow.last_nature_found` |
| 万神院 | `pantheon_panel` 一行「已发现【接枝】」+「奉自然时在选牌处给出」开关（默认关，写账号；`GameFlow.nature_memory_open / prefer`，写不成退回原值） |
| 偏好 | 开局拍下；附属位写「选用【接枝】」、键「选用」，没见过线索时不编造「自留几层」 |
| 战记 | `P07NatureGraftRunText`（战斗层只认载荷，`GRAFT_KEY` = L2-05 的 `P07NatureGraft.KEY`，测试核两者相同）：「接枝：本笔新生 45 层，自留 23 层，22 层转给对手化作枯萎。」；对手没接住、没有对象各一句；开场、收尾、只一层不写（对手接住的枯萎由状态那一行写，不重复） |

## 正式路线（`tests/ui/test_p07_nature_graft_run_flow.gd` 的 A2 两帧）

种子 38、出生点 7、出发页奉自然，不调生命。第 1 场写线索后在普通选牌接受；下一场（屠夫）4.5 秒伤药实回 45 → 45 层新生，自留 23、22 层转给屠夫，屠夫实际获得 22 层枯萎 → **本局发现**，last 与存盘读回一致。万神院：没发现没有那一行；发现后（测试控制：账号已发现）有那一行，开关写账号并落盘；开着偏好的下一趟第一次普通选牌直接「选用【接枝】」。

## 核心（`tests/run/test_p07_nature_graft_run_live.gd`，借 L2-05 演练样本）

| 样本 | 结果 |
|---|---|
| 编译 | 接枝 · 自然 · 接枝，没有线索规则 |
| a2_twice | 10 层：自留 5、转 5、对手接住 5 → 发现 |
| a2_immune | 转 5、落 0 → 不记发现（见下「未覆盖」） |
| a2_no_target / a1_one | 不转、不记 |
| 不接枝的一场 | 账为空 |
| 本局 / 账号 | 没接住只记账；接住才发现且只记第一次；去重；JSON 存读；结算记账号（偏好默认关）、不重记；偏好发现后才能开；下一趟开局拍下；账号存读 |
| 战记 | 三句中文对照；开场、收尾、只一层、接住那条不写；真实一场的战记里写出转出那句 |

## 自测

| 命令（Godot 4.7.1，`--headless --path . --script res://tests/run_tests.gd -- …`） | 结果 |
|---|---|
| `/test_p07_nature_graft_run`（本卡三份） | 109 / 3 套件通过，退出 0 |
| `/test_p07_nature_graft /test_faith_nature /test_layering /test_mechanic_log_keys /test_battle_narrator_272 /test_p07_sun_run /test_p07_pantheon_play /test_fonts_168 /test_p07_1f` | 842 / 15 套件通过，退出 0 |
| `tools/warnings.sh` | 共 3 条（`tools/field_kit/bake.gd` 旧的），本段 0 |
| 新增与改动的非 ASCII 字符都在 `assets/fonts/charset.txt` | 是 |
| `tools/test.sh --full`（`59d9f7595`，独立工作区） | 通过 67345 项断言，486 个套件，SCRIPT ERROR 0；EXIT=1 只有基线：5 条独占窗口 ERROR（QA-Earth-Window）+ bake.gd 3 条整数除法警告 |

截图（`tools/p07/p07_nature_graft_run_shot.gd` 第 5～6 帧，中英 × 小中大，960 宽）：[evidence/2026-12-16-p07-l1-11-graft](../../reports/testing/evidence/2026-12-16-p07-l1-11-graft/)：5 接枝转出那一刻（战记：新生 23 层、屠夫枯萎 22 层、接枝一句）、6 万神院「已发现【接枝】」一行（账号发现为截图工具里的测试控制）。

## 未覆盖 / 交检验线

- **完全免疫仍吞层**：裁定要求对手确定完全免疫时保留原效果和首次机会；L2-05 `9b20581f9` 的效果只在无对手 / 已死时退出，免疫时仍转出 5、落 0（[QA-Nature-Graft](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Nature-Graft.md) 第 2 条，修复线的单）。本卡原样取用，发现判定照「落 0 不记」；修复版到了按 SHA 再引入。
- 持续回复的结算起点同 QA-Nature-Graft 第 1 条，待修复线；正式路线只走了药物。
- 回放：战记由战斗结果重放，不重新判发现（发现只在真实战斗交到 GameFlow 时记）；没另做回放屏截图。
- 轮回、护佑、收割与接枝的取舍全由 L2-05 原样，本卡只在演练样本里经过（a2_cycle / a2_no_guard / a2_end 由 L2-05 原测试覆盖）。
- 战前屏没有接枝提示（卡没要求）；`last_line` 已备好，是否显示交 Codex。句子措辞交 Codex 定。
- 真人 0 人、实机只有云端软件渲染。

## 下一张

按 [发布顺序](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/README.md#claude-1) 接 L1-12 技巧让手的真实试用（之后 L1-13，再按第三批接 L1-14～19）。
