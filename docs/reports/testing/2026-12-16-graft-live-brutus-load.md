# 接枝转向与布鲁图斯负重演练 · 主线核心核验

2026-12-16 · [开发裁定](../../collaboration/推进/acceptance.md#graft-brutus) · [上轮线索与调序](2026-12-16-graft-clue-marcus-order.md)

| 取样 | 独立运行 | 结论 |
|---|---|---|
| [L1-11 #1605](https://github.com/oZlUche/packsoudc/pull/1605) [`59d9f7595`](https://github.com/oZlUche/packsoudc/commit/59d9f7595c18b317537bec741e1f767dba13f286) | 3 套件 109 项，图形六组各 6 帧 | 接收药物转向、发现判定与读回。免疫、回调和英文仍有缺口 |
| [L2-10 #1617](https://github.com/oZlUche/packsoudc/pull/1617) [`aa922e344`](https://github.com/oZlUche/packsoudc/commit/aa922e3443160707b67374a2594d7b5b67e0a903) | 1 套件 118 项及独立路线表 | 接收 A1 账单。长路与重量拒绝线为构造 |
| [L2-10 在研增量](https://github.com/oZlUche/packsoudc/commit/e0e7e74c02fbde921a82469e98fdb5281ea32daf) `e0e7e74c0` | 2 套件 210 项，含前述 118 项 | 新增 92 项战斗与账目已核，待 A2 交互和图形交件 |

## 复现环境

从各提交提取工程资源、脚本、测试与工具，隔离用户目录。布鲁图斯第二次仅覆盖差异所在的 core/run/faith 和 tests/run 后重导入。Godot `4.7.1.stable.official.a13da4feb`，三个导入及下列命令各退出 0。定向套件无跳过，不能据此推断全工程覆盖。当前环境无共享截图挂载，本次日志与截图暂存 `/workspace/scratch/p07-1431`，不将截图放入仓库。

```sh
"$GODOT" --headless --editor --import --path .
# 接枝，独立目录
"$GODOT" --headless -s res://tests/run_tests.gd -- /test_p07_nature_graft_run
# lang 为 zh 或 en，tier 为 small、medium 或 large，out 每组单独建目录
LIBGL_ALWAYS_SOFTWARE=1 PACKSDC_TEXT_SIZE="$tier" xvfb-run -a -s "-screen 0 1920x1200x24" "$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_nature_graft_run_shot.gd -- "$out" "$lang"
# 布鲁图斯，两个代码版本各跑一次定向，表格在 A1 跑
"$GODOT" --headless -s res://tests/run_tests.gd -- /test_p07_brutus_load
"$GODOT" --headless -s res://tools/p07/p07_brutus_load.gd -- --table
```

## L1-11 药物转向

核对自 `e251d672a` 起的结算接入、战记、万神院偏好及流程测试。种子 38，安德烈乌斯奉自然，工具经战斗内容入口触发战斗，控制选牌时机。跳过、重开、下一次接受，再进入下一战。六组均在第 74 行看到 4.5 秒的转向。药物实回 45，本笔 45 层新生，保留 23，转出 22，实际落下 22，发现为真。战斗记录、局内最后一笔和读回一致。未把 22 层枯萎换算成直接伤害。

- 定向断言覆盖无对象、仅一层不转、正接收才发现、结算记忆、偏好读回与下趟选用。万神院展示和下趟偏好部分有预置已发现状态。抽看中英大号的第 5、6 帧，最后一帧由工具写入展示状态，不能证明一趟从地图自然升级到下趟选择的完整路径。
- 免疫样本当前断言要求转 5、实收 0、不发现。只有不发现符合预期，完全免疫应保留原新生。英文第 5 帧同时出现 Rebirth 与 Renewal。持续回复总量、实际护佑变化和免疫修订不在此次通过范围。见 [QA-Nature-Graft](../../collaboration/qa/未解决区/QA-Nature-Graft.md)。
- 六组均在重开后与接受后各报一次 Lambda capture 错误，随后仍可转向。未证明真实点击后果。见 [QA-Brute-Delay](../../collaboration/qa/未解决区/QA-Brute-Delay.md)。
- 无头退出 26819 个 ObjectDB 实例、5130 个资源残留，图形每组 12155～12186 个实例、6264 个资源，另有纹理、着色器等清场信息。软件渲染垂直同步告警另计。见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。以上不属于预期拒绝日志。

## L2-10 两条路线与战斗边界

对照标准负重规则、MapTravel 计费及 [A1 清单](https://github.com/oZlUche/packsoudc/blob/a0a18957adee4d922b51d7fea84c238922bac7c6/docs/collaboration/推进/工作中/claude-2/P07-L2-10-evidence/a1-table.md)。11 件原重共 167。上限 64 时，51 虽显示 80% 仍为盾 8，52 为 16，64 和 155 均为 24。

- 负重 155，短路耗时 2→1，构造长路 4→3，各付 1。140 不加时，141 才翻倍。负重 28 时构造长路从 2 降至 1 付 3 金，短路仍为 1 且不扣金。重量 160 的拒绝边界只在样本启用。
- 轻装走到 4、5、9 后存 1，等待和传送都保留。读回后折返用掉一次，实耗 0，旧点不再计数。跨章保留存次。未达条件、余额不足、传送和超样本限制均为预期负例。
- A2 增量使用构造对手。压舱加卸货时 2、4、6 秒格挡分别为 10、8、5，卸货仍占重量。另核 40% 边界、致死不续、首战与第五战、战败实扣及保护取高。隔离演练的八牌 ID 差集为空，核对无牌、持牌未用和使用分支，未据此宣称真实地图、全量或界面通过。

两条线均未验正式启用或整合回归。真人体验与实机另列待统一验证。
