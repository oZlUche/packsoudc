# P07 · 安德烈乌斯先手准备和拾荒者折返

12 月 16 日，主线独立定向验收。两个 A1 分开运行，均可继续各自的 A2。结论只覆盖下列候选和路线。未将两条分支合流，未做阶段放行。

## L1-09 A1 · 实战首击与中断

[#1580](https://github.com/oZlUche/packsoudc/pull/1580) · [实现 d70212308](https://github.com/oZlUche/packsoudc/commit/d70212308de0e54f30a5ca35f8523f3a8d5f3c48) · [实测快照 2515c3375](https://github.com/oZlUche/packsoudc/commit/2515c337531f02b4ee6fbdd0bca1b7791d44c9bd)。后者仅增加截图工具、UID 与图像证据。核了 RunState、无信选牌、开场效果订阅与战记，启用的是先手准备，佯退未接入。

[流程用例](https://github.com/oZlUche/packsoudc/blob/2515c337531f02b4ee6fbdd0bca1b7791d44c9bd/tests/ui/test_p07_andreus_feint_run_flow.gd)在候选开关开启时从出发页选无信，种子 38，安德烈乌斯从 7 出生。测试辅助升至 6 级选 01P1，存退读回，编入一次开场效果。走至 26 对狂战士直接开战。断点查看实际事件，表中是防御结算前伤害，按万分位换算。

| 配置 | 时间（秒） | 实物 UID | 伤害变化 | 结果 |
|---|---|---|---|---|
| 原配装，生命调至 10000 | 0.6 | 7 | 5.16 → 8.16 | +3 |
| 同场 | 1.0 | 3 | 8.32 → 14.32 | +6 |
| 同场 | 1.0 | 10 | 9.32 → 18.32 | +9，当刻用完 |
| 仅留一把短剑，保留其他非武器物品，原生命 | 1.0 | 3 | 8.32 → 11.32 | +3 |

- 两场首次实际掉血均在 1.2 秒，实扣 11。第二场剩余两次失效，之后有治疗，8 次后续命中均未恢复加成。改拿谈判同敌无先手战记。拿牌后改信狩猎只核编译结果，未继续战斗。
- 开场隔离套件另含全挡、同刻插入、持续伤、多段与追加等样本。未据此认定实战生命支付、反击、自伤、佯退或与藏身及抢先合用已通过。[自伤归属](../../collaboration/qa/未解决区/QA-Faithless-Choice.md)沿用原单。
- Xvfb 1920×1200、Mesa llvmpipe，中英大号各看选牌、三次命中与中断三帧。可读到用完和实扣 11 的中断提示。专属牌空圆框和背景起点提示交 [QA-Faithless-Scout](../../collaboration/qa/未解决区/QA-Faithless-Scout.md)。[开发分支同场图](https://github.com/oZlUche/packsoudc/tree/2515c337531f02b4ee6fbdd0bca1b7791d44c9bd/docs/reports/testing/evidence/2026-12-16-p07-l1-09-prep)供对照，本轮未挂载共享测试目录，不将临时图像写入仓库。小、中字号未亲测。

## L2-08 A1 · 回访判定与额外消耗

[#1585](https://github.com/oZlUche/packsoudc/pull/1585) · [可测提交 21cbb54f4](https://github.com/oZlUche/packsoudc/commit/21cbb54f47e72b774a5af68ae9de7dae905e181c) · [实测快照 802458d6a](https://github.com/oZlUche/packsoudc/blob/802458d6aca55396c7fc2afdc6c3eb4a0d926a94/docs/collaboration/推进/工作中/claude-2/P07-L2-08.md)。快照仅多工作记录。对照 9c4e7170c，新增专属规则、牌、地图、演练和测试，未改共用入口。以下使用 [演练地图和测试输入](https://github.com/oZlUche/packsoudc/blob/802458d6aca55396c7fc2afdc6c3eb4a0d926a94/tests/run/test_p07_scavenger_return.gd)，不代表正式出征。

- LOOP 种子 1，先走 1→4→5→9→8，再经 4 回 1。手走和连走判定、物品追踪和时间相同。断点看到每步花 1，4 号落地 2 件，1 号落空。开启停步时在 4 暂停，余路为 [1]，继续后抵达 1。打断则没有 1 的回访判定。
- 种子 13，走 4→0→4。普通判空，07S4 翻口袋同次命中，最后一步共花 2 时间，落地 1 件。首访时预选不扣额外时间。种子 14，同路首判空，07S2 再找一遍多付 1 时间命中，落地 1 件，重复确认被拒。另核放弃不付和重判失败不再递归。
- 4000 组种子分别抽样，普通、翻口袋和重判命中 1402、2003、804 次，约 35.05%、50.08%、20.10%。是三组判定样本，不是完整出征的掉落率。
- 满三次后禁用加费，空池不占成功数，同点不再判。起点、特殊点、等待、强移、遭遇延期落地及 JSON 读回有用例。07P2 两处落空后成功多一件白工料，已兑两次用构造计数。07P4 两个不同点记 4 盾，七个点取前六个记 12 盾，只核开场记录。
- 同路与 MapTravel 时间及历史一致，核对实物编号、全局随机下一值和 user:// 顶层文件时间与目录名。未查深层文件内容、实际账号和正式读档。A2 批次置换、轻装、完整八牌差集与图形未验。

## 复跑与退出

Godot 4.7.1.stable.official.a13da4feb。两份隔离副本各自导入，退出均为 0。以下分别在对应项目根运行，图形重放的 lang 依次取 zh、en，out 为各自临时目录。

```bash
"$GODOT" --headless --path . --import
# L1-09
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /test_p07_andreus_feint_run_flow /test_p07_andreus_opener /test_p07_faithless_run
PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_andreus_feint_run_shot.gd -- "$out" "$lang"
# L2-08
"$GODOT" --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_scavenger_return.gd
```

| 定向运行 | 结果 | 退出码 |
|---|---|---|
| L1-09 四套件 | 43 流程、37 无信界面、83 无信规则、188 开场，共 351 项通过 | 0 |
| L1-09 中英大号 | 各三帧 | 各 0 |
| L2-08 一套件 | 94 项通过 | 0 |

两次定向汇总均报跳过 0、未覆盖 0，仅限所选套件。另加 `--debug --breakpoints`，以流程文件第 117、195 行和折返文件第 137、146、166、280 行分别单跑，在断点用 `locals` 读值、`c` 继续，均退出 0，重复断言未累加。L1-09 退出残留与图形清场见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。预期拒绝操作按负例核查。阶段完整回归由检验线负责，真人体验与实机均未测。
