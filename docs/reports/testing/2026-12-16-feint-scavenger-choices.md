# P07 · 佯退实战和拾荒者换物演练

12 月 16 日，主线独立验收。两份候选分别运行。**佯退普通战斗和拾荒者八牌演练通过开发交接。** 同名选件待修。两线没有合流，本轮不作阶段放行。

## L1-09 A2 · 等敌人先动

[#1580](https://github.com/oZlUche/packsoudc/pull/1580) · [代码 34bb7febf](https://github.com/oZlUche/packsoudc/commit/34bb7febf8747f648f7840ba517ce7eb089a1bb0) · [流程和对照](https://github.com/oZlUche/packsoudc/blob/34bb7febf8747f648f7840ba517ce7eb089a1bb0/tests/ui/test_p07_andreus_feint_run_feint_flow.gd#L32-L135)

对照 [A1 实测](2026-12-16-first-strike-scavenger.md) 的 `2515c3375`，检查了选牌、战前确认、开战钩子、计时和战记。确认时重新判资格，开战前取出本场目标并清除临时状态，撤销偷袭标记。候选启用 01P1、01P2、01S2、01S4。本次新增实战证据限 01S4。

1. 种子 38，打开候选，安德烈乌斯从出发页选无信，出生点 7。辅助升到 6 级，生命上限调至 10000，选 01S4「假退」，走到 26 对狂战士。
2. 关闭选择窗，原有 3 次偷袭未扣。选中后移除短剑，确认被拒，仍在战前。放回并将偷袭次数设为 0，选 UID 3，连按确认只提交一次，开战一次，敌人生命上限未削。仅持 01P1 时入口不出现，直接调用也被拒。
3. 断点实读原首动 1.0 秒，最晚 3 秒。敌方在 1.2 秒实际扣我方 11 生命，UID 3 当刻出手，防御前伤害从 8.32 到 20.32。前三次出手为 1.2、2.2、3.2 秒，原定 1.0、2.0 秒没有出手。战后旧确认无效。
4. 构造对照复用已编译玩家。对手不攻击时恰在 3 秒触发 +12。对手生命改为 1 时提前战终，扣住的攻击作废，无加值。这两项不是自然遭遇。

中英大号均有选牌、战前、选件、战记四帧。两把同名短剑缺少位置说明，见 [QA-Faithless-Scout](../../collaboration/qa/未解决区/QA-Faithless-Scout.md) 和开发分支的[中文](https://github.com/oZlUche/packsoudc/blob/34bb7febf8747f648f7840ba517ce7eb089a1bb0/docs/reports/testing/evidence/2026-12-16-p07-l1-09-feint/p07_feint_zh_large_3_pick.jpg)、[英文](https://github.com/oZlUche/packsoudc/blob/34bb7febf8747f648f7840ba517ce7eb089a1bb0/docs/reports/testing/evidence/2026-12-16-p07-l1-09-feint/p07_feint_en_large_3_pick.jpg)同场图。实际事件指向选定 UID，未见错误扣次。牌图标、背景起点提示及 [退出清场](../../collaboration/qa/未解决区/QA-Earth-Preview.md) 沿原单。

**未验证**　实战中敌击恰逢 3 秒、原首动 5 秒、缺耐、换目标后存退、全挡 +20、与先手同击、[自伤组合](../../collaboration/qa/未解决区/QA-Faithless-Choice.md)。01P3、01P4、01S1、01S3 不在此分支启用表。藏身、抢先、探头与求饶原结算需在合流候选核对，不能从隔离样例外推。

## L2-08 A2 · 整批保留、换一包或拆件

[#1585](https://github.com/oZlUche/packsoudc/pull/1585) · [快照 90a4b8b33](https://github.com/oZlUche/packsoudc/commit/90a4b8b3317d7db63f87137fea81eb1a3b7e6611) · [规则对照](https://github.com/oZlUche/packsoudc/blob/90a4b8b3317d7db63f87137fea81eb1a3b7e6611/tests/run/test_p07_scavenger_return_cards.gd) · [重放入口](https://github.com/oZlUche/packsoudc/blob/90a4b8b3317d7db63f87137fea81eb1a3b7e6611/tools/p07/p07_scavenger_return.gd)

相对 `802458d6a` 新增演练界面、工具和测试，沿用 A1 规则。独立对照任务卡、牌表和逐牌分支，07P1～07P4、07S1～07S4 都跑过无牌、持牌未用、实际使用三组，演练缺项为空。用多趟覆盖，单趟仍限五位。

| 输入 | 实测结果 |
|---|---|
| 6000 组种子 | 件数 75/20/5、类别 45/25/15/15、绿档 15% 的频率均在用例容差内。偏食材时仅该权重由 25 改为 50，总权重 125。排除空类和空档后重新计算 |
| 回到 4 号点，种子 50 | 选择前无落地。保留时落两件，换取时原两件退出，只落一件最高档工料 tanned_leather，UID 1930000002，不能再换或拆，不额外耗时 |
| 种子 4 | UID 1930000000 的一件绿物拆成 bitter_endive 和 meat_scrap，两个新 UID 分别以 1 和 2 结尾，记录来源及地面位置。普通卖价合计不增，原件退出，不能再拆 |
| 种子 1，拆零 | 原重合计 2，移动计重减 2。放回地上后对应减重消失，再捡恢复。另以六件构造输入核最重四件，零重不减为负 |
| 拥挤样图，种子 34 | 地面仅容两件，第三件 UID 1930000002 等待。JSON 读回再腾位，仍由该件落地，无重复生成 |

另核等选读回、跨章追踪、减少动态和遭遇后原物落地。中英文大号图形重放每组 30 步、29 帧、0 不符，含关闭窗口。抽看换物、拆件、拥挤和遭遇结束画面。重放报告物品编号、全局随机流和隔离目录下受检文件不变，文件基线为空。**未验证**正式出征、已有账号和存档、实际战斗加盾及实局移动计重。

## 复现与退出

Godot 4.7.1.stable.official.a13da4feb。按各自 SHA 解出独立项目并分开用户目录，两次导入均退出 0。Xvfb 1920×1200，Mesa llvmpipe。图形命令的 lang 分别取 zh、en，out 分组使用独立临时目录。

```bash
"$GODOT" --headless --path . --import
# L1-09
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /test_p07_andreus_feint_run_feint_flow /test_p07_faithless_run
PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_andreus_feint_run_feint_shot.gd -- "$out" "$lang"
# L2-08
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /test_p07_scavenger_return_cards /ui/test_p07_scavenger_return
PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_scavenger_return.gd -- --replay --shot="$out" --lang="$lang"
```

- L1 三套件 41 + 84 + 37 = 162 项，L2 两套件 134 + 795 = 929 项，分别通过、退出 0。两组汇总均报跳过 0、未覆盖 0，仅限所选套件。四次图形退出均为 0，驱动不支持垂直同步。L1 有退出残留，未算作无错误退出。
- 另用 `--debug --breakpoints` 单跑对应文件，在佯退流程第 108、126 行和折返牌测试第 190、246、279、333 行用 `locals` 查看并继续。两次均退出 0，重复断言不累加。换装失效、重复确认及无牌拒绝属于预期负例。
- 本次只独立运行大号图形，小中字号未另做图形重放。临时图像未写入仓库。完整回归由检验线负责，真人体验和实机待统一验证。
