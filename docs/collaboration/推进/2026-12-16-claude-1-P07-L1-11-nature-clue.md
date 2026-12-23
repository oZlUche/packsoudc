# P07-L1-11 r1 · A1：自然接枝，要不要少留新生（claude-1 简报）

- 卡：[P07-L1-11](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-11.md) A1；按 [接枝裁定](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#pantheon-graft)：玩家界面统一「接枝 / Graft」，按本笔实回生成的新生计算。
- 分支：`collab/p07-l1-11-nature-graft-run-r1`（基线 L1-06 固定代码 `3c2bc9731`），认领 `662b23d67`，PR [#1605](https://github.com/oZlUche/packsoudc/pull/1605) → `collab/p07-l1-06-pantheon-play-r1`，候选，勿合并。
- 引入：`04230a71b` 按代码 SHA 取 L2-05 #1564 `9b20581f9` 的 `core/run/faith/p07_nature_graft{,_effect,_practice}.gd` 与 `tests/run/test_p07_nature_graft.gd`（新文件，未合分支历史）。A1 只用其中的纯规则（整点计层、拆半、首笔门槛）；效果 A2 接。
- **A1 可测 SHA = `e251d672a`**（代码、测试、截图工具与证据同一提交）。

## 入口

设置里的试验开关（与 1E / L1-05 / L1-10 同一个）开着 → 出发页奉自然出征 → 打真实战斗。一场里第一次治疗或回复实际回上的生命按自然规则自己的整点计数给出至少 2 层新生，战记多一句线索 → 下一次普通选牌框下附一块「可以试用【接枝】」，可跳过。

## 接到真实战斗的地方

| 项 | 落点 |
|---|---|
| 线索规则 | `core/run/p07/p07_nature_graft_run_clue.gd` `P07NatureGraftRunClue`：自然规则正后面一条，只看不改。认这一场第一次 `治疗 / 回复` 的生命变化：用 L2-05 `P07NatureGraft.gained_of` 从自然规则记下的整点倒回去算这一下给了几层（和 L2-05 判首笔同一个算法），≥ 2 层就写一条：来源、额定（实回 + 这一下溢出满血的部分）、实回、本笔新生、自留与会让出（N/2 向下取整）。一场一条 |
| 不写 | 满血（没有实回）、只得 1 层、加生命上限（不是治疗事件）、轮回给的层、旧存量：只认这一下治疗 / 回复事件本身 |
| 编进玩家 | `NatureCyclePerk.compile_into` 追加自然规则后调 `P07NatureGraftRun.around_nature`：奉自然、本局有状态、还没接受时才放 |
| 战记 | `core/battle/faith/p07_nature_graft_run_text.gd`（战斗层只认载荷）：「治疗：额定 45，实回 45，本笔新生 45 层。接枝会让出 22 层。」护佑的实际效果看不到，只写层数 |
| 本局 | `RunState.nature_graft_run`（`P07NatureGraftRun`）：出发建、真实战斗交到 GameFlow 时按战斗键去重记线索、接受后不再记线索、改信离开自然作废试用与未答提议、存读与坏档 |
| 账号 | `MetaState.nature_share`（同 1F / L1-05 的存读，A2 写入） |
| 选牌附属位 | `ui/game/p07_nature_graft_run_box.gd`：复述那一笔 + 接枝一句 + 「按那一笔算：自留 23 层新生，22 层作为枯萎交给对手。」+ 试用 / 跳过；不占三张牌，同 L1-05 的普通选牌时机 |

接受后本趟有效并存盘，之后不再放线索规则；A1 接受后战斗照原样（接枝实际生效在 A2）。

## 正式路线（`tests/ui/test_p07_nature_graft_run_flow.gd`，29 条）

种子 38、出生点 7、出发页奉自然，不调生命（真实生命 160）。第 1 场普通战斗（屠夫）4.5 秒安德烈乌斯用伤药回 45 → 45 层新生，线索写「额定 45，实回 45，本笔新生 45 层。接枝会让出 22 层。」

| 步 | 结果 |
|---|---|
| 出发 | 本局状态建好；编出来的自然规则后一条线索规则 |
| 实战 | 战记那条与本局记下的一致；同一场新生确实一次加了 45 层；战记里写出来 |
| 普通选牌 | 附「接枝」，复述那一笔，附属位按 45 层算：自留 23、让出 22 |
| 跳过 | 三张牌不变、局内随机流不动、不生效；同一时机重开不再弹 |
| 存读 | 存盘的状态读回一致 |
| 下一次普通选牌 | 再附 → 接受：本趟有效、即存盘、不再放线索规则 |
| 改信日神 | 试用作废、不再附 |
| 开关关着 | 出发不建状态、不放线索规则、存档不写键 |

## 核心（`tests/run/test_p07_nature_graft_run.gd`，28 条，借 L2-05 演练样本的真实自然规则与治疗结算）

| 样本 | 结果 |
|---|---|
| 挨 20 后药水回 10 | 药水、额定 10、实回 10、10 层、自留 5、让出 5；放不放线索规则同一场逐条事件和随机抽取相同（只差线索那条的事件序号） |
| 只缺 3 时喝 10 | 额定 10、实回 3、3 层、自留 2、让出 1 |
| 只缺 1 / 满血 | 不写 |
| 回 5 | 5 层：自留 3、让出 2 |
| 先回 1 再回 10 | 第一口不占这一场，第二口才写 |
| 五个样本 × 药水 / 回复 × 无 / 护佑 / 收割 | 30 组的来源、实回、层数、让出与 L2-05 接枝那一笔逐个相同（含回复写线索的、整场不写的） |
| 本局 | 去重、没有线索的一场不改、接受后不记线索、改信作废、改回自然重新要线索、JSON 一轮存读一致、坏档当没有、没有自然规则不放 |

## 自测

| 命令（Godot 4.7.1，`--headless --path . --script res://tests/run_tests.gd -- …`） | 结果 |
|---|---|
| `/test_p07_nature_graft_run.gd`、`/test_p07_nature_graft_run_flow.gd` | 28 / 29 通过，退出 0 |
| `/test_p07_nature_graft /test_faith_nature /test_layering /test_mechanic_log_keys /test_battle_narrator_272 /test_p07_sun_run /test_p07_pantheon_play /test_fonts_168` | 690 / 12 套件通过，退出 0 |
| `tools/warnings.sh` | 共 3 条（`tools/field_kit/bake.gd` 旧的），本段 0 |
| 新增与改动的非 ASCII 字符都在 `assets/fonts/charset.txt` | 是 |
| `tools/test.sh --full`（`e251d672a`，独立工作区） | 67293 条 / 485 套件通过，SCRIPT ERROR 0，1484 s；退出 1 只来自基线（5 条独占窗口 ERROR + 3 条 `bake.gd` 警告） |

截图（`tools/p07/p07_nature_graft_run_shot.gd`，中英 × 小中大，960 宽）：[evidence/2026-12-16-p07-l1-11-clue](../../reports/testing/evidence/2026-12-16-p07-l1-11-clue/)，每组 4 张：1 战斗屏停在线索那一刻、2 选牌附「接枝」、3 跳过后同一时机重开不再附、4 下一次接受后。

## 未覆盖 / 交检验线

- 持续回复：每一拍是一次回复事件，逐拍按整点计层（和 L2-05 一样按实际事件分账）；演练里的回复样本按此写出线索，正式路线只走了药物。持续回复总量与免疫分配按 [QA-Nature-Graft](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Nature-Graft.md) 待核。
- 额定 = 实回 + 这一下溢出满血的部分；被「截治疗」类状态截走的那部分不计入额定（截走发生在治疗结算之前）。
- 线索句与附属位短句措辞交 Codex 定。
- 真人 0 人、实机只有云端软件渲染。

## 下一段

A2：接受后每战第一次合格治疗按 L2-05 `P07NatureGraftEffect` 把 N/2（向下取整）层新生转为对手的枯萎，实回不变；无有效接收者保留原效果；只有对手实际接收的正层数记一次发现，账号发现与偏好同 1F / L1-05。
