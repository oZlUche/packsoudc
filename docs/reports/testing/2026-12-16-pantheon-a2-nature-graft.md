# P07 · 万神院 A2 与自然接枝演练

2026-12-16 · 主 Codex · [交接范围与规则决定](../../collaboration/推进/acceptance.md#pantheon-graft)

狩猎按本档拜访、日神跨局偏好和接枝演练核心可继续开发。连续分标未走完，持续回复、完全免疫和显示另交检验。两条候选均未合并。以下仅为本次独立实测。

## 环境与命令

Godot `4.7.1.stable.official.a13da4feb`。根分区满，在内存盘分别导出对应代码、资产、数据、工具、测试、project.godot 和内容检查依赖，隔离用户目录。两份导入和二线增量再导入均退出 0。检查实现、测试与工具差异未见空白错误。

| 候选与范围 | 执行 | 实际结果 |
|---|---|---|
| [#1551 差异](https://github.com/oZlUche/packsoudc/compare/3cf2f12315b68fbb2124da879b44ce206049df73...bfc7766d305cf56225942414d4597ff5a90b0cb7)，[`bfc7766d3`](https://github.com/oZlUche/packsoudc/commit/bfc7766d305cf56225942414d4597ff5a90b0cb7) | `bash tools/test.sh --focus test_p07_pantheon_play` | 4 套件 204 项通过，目录规则 28、界面 109、狩猎 47、日神 20，退出 0 |
| [#1564 首交](https://github.com/oZlUche/packsoudc/blob/b3e8b17e85b2f0288f2e7876884c91cc44ecc40a/docs/collaboration/推进/工作中/claude-2/P07-L2-05.md)，[`b3e8b17e8`](https://github.com/oZlUche/packsoudc/commit/b3e8b17e85b2f0288f2e7876884c91cc44ecc40a) | `bash tools/test.sh --focus test_p07_nature_graft` | 核心 172 项通过，退出 0 |
| [#1564 增量](https://github.com/oZlUche/packsoudc/compare/b3e8b17e85b2f0288f2e7876884c91cc44ecc40a...9b20581f9bd69e0703628ff1feeb2cd7454c830b)，[`9b20581f9`](https://github.com/oZlUche/packsoudc/commit/9b20581f9bd69e0703628ff1feeb2cd7454c830b) | 同上，新增取图、界面和收割对照 | 2 套件 790 项通过，核心 175、界面 615，退出 0。已含首交，不累加 |
| 二线逐笔账 | `"$GODOT" --headless --path . --script res://tools/p07/p07_nature_graft.gd -- --table` | 退出 0。下文为实读结果，测试通过未排除样本本身的偏差 |

三次定向均报跳过 0、未覆盖 0、脚本错误 0、非预期 ERROR 0，限已命中套件。图形用 Xvfb 1920×1200，`PACKSDC_TEXT_SIZE=large`，下列命令各跑 zh 和 en。共享证据目录在本环境不可用，未上传原图，关键帧编号和数值如下。

```bash
"$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_play_shot.gd -- "$OUT" "$LANGUAGE"
"$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_nature_graft.gd -- --replay --shot="$OUT" --lang="$LANGUAGE"
```

<a id="hunt"></a>
## L1-06 · 拜访与同种子对照

- [狩猎入口](https://github.com/oZlUche/packsoudc/blob/bfc7766d305cf56225942414d4597ff5a90b0cb7/tests/run/test_p07_pantheon_play_hunt.gd)。准备教程已过、万神院已到、有一次机会的测试档。两档一开一关，未修改全局资格。开档拜访耗一次，确认后关闭仍按狩猎出发，带分标状态，未开启大地或借明。局中保存、关开关读回仍保留身份。结清一次，关闭时不可新选，重开保留解锁。另走开关保持开启、拜访、出发、结算和再次选择狩猎。无信者出发不结清狩猎。定义缺失用例拒绝出发、保留已占机会，恢复后可续，日志中的 GameFlow.begin 警告符合负例。
- [日神对照](https://github.com/oZlUche/packsoudc/blob/bfc7766d305cf56225942414d4597ff5a90b0cb7/tests/ui/test_p07_pantheon_play_sun.gd)。[两组都将测试角色生命上限设为 10,000](https://github.com/oZlUche/packsoudc/blob/bfc7766d305cf56225942414d4597ff5a90b0cb7/tests/ui/test_p07_pantheon_play_sun.gd#L43)，使战斗持续到黑夜。只验证机制与差额，不能推断普通血量下的胜负。种子 38，第 26 点狂战士，两边均接受试用，战前分别不指定和指定接收者。均在 11.83 秒获胜。不指定无借明记录和发现。指定后实例 7 白天少 6，实例 3 夜间多 6，实例 10 不变，总量持平，夜击产生实际差额，记发现。撤离结算后读档开偏好，再奉日神出发，推进至普通选牌，只有借明建议，跳过后原三张不变，仍能选牌。
- 图形各 10 帧，五个演练均成功打开，双语退出 0。目检 01 拜访与 03 目录，狩猎标明通用牌与分标，日神和狩猎两条偏好可区分。可对照一线[英文拜访图](https://github.com/oZlUche/packsoudc/blob/bfc7766d305cf56225942414d4597ff5a90b0cb7/docs/reports/testing/evidence/2026-12-16-p07-l1-06/p07_play_en_large_1_visit.jpg)。
- [范围缺口](../../collaboration/qa/未解决区/QA-Hunt-Split.md)。狩猎入口测试经 begin_direct 调用 begin，未点出发页按钮。走一步后强制撤离，图形预置已发现，日神用测试辅助推进选牌。未将上次预置试用的种子 5 与本次拜访拼成一条完整实局。战败与写失败、显式禁用、跨局实际分标仍待核。

<a id="graft"></a>
## L2-05 · 接枝的实际取舍

真实战斗模拟器、自然规则及治疗事件，使用演练借用的双方属性、出手、治疗量和时点。种子 20261216。中英各 18 步、0 不符、各退出 0。目检中文 07、08 和英文 09、16。演练里的发现仅为候选事实。

| 条件 | 实测 |
|---|---|
| 药物实回 10、5、1、0 | 分别留 5 转 5、留 3 转 2、留 1 不转、不生成。先回 1 不占机会，两次合格只转第一笔 |
| 护佑 | 第 10 秒得到的护甲从 5 降到 2.5，失血从 45 增至 47.5 |
| 收割 | 第 10 秒收割量 50 变 52，对手倒下从第 12 秒提前到第 10 秒。立即倒下时收割量按当时枯萎计算，未虚构已显示的状态 |
| 轮回、无护佑与无目标 | 转向不递归，未见额外治疗。无护佑可落层，战斗签名相同。击倒后吸血实回 10 时无接收者，保留新生 10 |

**待处理。** 持续回复 1 秒开、3 秒关，每秒 5，额定 10 实回 15，首笔即 7.5。两边一致，不能据此认可总量。完全免疫时转出 5、落 0，不记发现正确，但只留 5 与无有效接收者保留原效果不符。选中键文字与底色过近。复现及预期见 [QA-Nature-Graft](../../collaboration/qa/未解决区/QA-Nature-Graft.md)。

## 退出与未验证范围

目录定向与图形的资源退出日志见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。接枝首版定向 523 个 ObjectDB 实例，增补定向 2,915 个，图形每种语言 723 个，各有 5 个资源退出日志。图形另有 V-Sync 警告。未确认运行时持续增长。

本次未复测修复线，未验接枝正式出征与存档，未跑阶段全量。真人体验与实机验证另行统一进行。
