# P07 · 让手实战与园丁留籽核心核验

2026-12-16 · 主 Codex · Godot 4.7.1.stable.official.a13da4feb，Linux 隔离目录，Xvfb、OpenGL 兼容渲染、Mesa llvmpipe。按各提交导出项目输入，各自导入退出 0。沿用[上次 A1](2026-12-16-yield-plan-brutus-window.md)，这次接续实战与新操作。以下为主线亲跑，未做阶段全量或真人实机测试。

## [P07-L1-12 A2 · #1618](https://github.com/oZlUche/packsoudc/pull/1618)

[代码 03c23fe82](https://github.com/oZlUche/packsoudc/commit/03c23fe826f3ad52745f21423557839f54a22840) 与 A1 的差异涉及开战锁定、战斗回传、结算、战记、万神院偏好与用例。后续 `2ebb52e04` 为截图，[9ab5ec702](https://github.com/oZlUche/packsoudc/blob/9ab5ec7027fb40dcb91a21d2950d694de1597d10/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-12-yield-live.md) 为简报。

- `godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_skill_yield_run` 3 套件 138 项，退出 0。含费用 2 与 5、耐力 5 的接手实付 5 余 0，耐力 1、3、7、不同刻、第三件竞争等负例，重复相遇、预备与稳手、残心、账目去重、改信、存读及战败入账。战后开启偏好，下一趟只建议。
- `godot --headless --path . --script res://tools/p07/p07_skill_yield_run_route.gd -- 6,8,9,10,11,12,14,18 1,3 keep`，另用 `8,10,12,14 1,2 keep`，均退出 0。种子 38，出生点 7，奉技巧，保留四件装备和原冷却。工具先跑原耐力，再控制上限，测试提高生命保留战斗时长。行 1 和 2 未同刻。行 1 和 3 两把匕首在原耐力下同刻但足付两件，没有发现。
- 上限 10 时，(4,0) 让给 (5,1)，同刻 5 次，只让一次。按万分位原账，2.394 秒有 7.352 耐力，两件各需 4，接手实付 4，剩 3.352。让出方下次就绪 2.994 秒。上限 6、8、9、12、14 也触发，11、18 未触发。该结果只说明这条路线各档实际时序，不外推触发概率。
- `PACKSDC_TEXT_SIZE=large xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_skill_yield_run_shot.gd -- <目录> zh`，两种语言 zh/en 各 small、medium、large，六组各 11 帧，均退出 0。中英大号抽看第 9～11 帧，能读到让出、上场格位及实付和万神院已发现，偏好未勾选。
- **待修与证据缺口。** 每组 149 条共用战记格式错误、2 条选牌回调失效。第 9 帧同名件缺少区分，也未同时拍到接手实付句。见 [QA-Skill-Log](../../collaboration/qa/未解决区/QA-Skill-Log.md#yield-live)、[QA-Brute-Delay](../../collaboration/qa/未解决区/QA-Brute-Delay.md)。没有把该帧判作漏扣或漏记。环境无 ALSA 设备，自动转空音频，退出还有资源与 RID 残留，沿用 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。未验证实局自然让手概率、已停止自主的真实背包、成功撤离发现及全部字号逐行无裁切。

## [P07-L2-11 · #1626](https://github.com/oZlUche/packsoudc/pull/1626)

[首版 acac51446](https://github.com/oZlUche/packsoudc/commit/acac51446f5118b958a357dfc450bf5bff815569) 只新增演练与测试。[f9e094472](https://github.com/oZlUche/packsoudc/commit/f9e094472299ebe001237a4f299275a00fdf5f0b) 加入跨章场景、已嫁接目标拒绝及边界测试。[e00fab63e](https://github.com/oZlUche/packsoudc/commit/e00fab63ebc3d6996a8fdc016871807473bd775c) 仅增量修改窗口、工具和界面测试，核心未变。

| 版本 | 亲跑范围 | 结果 |
|---|---|---|
| acac51446 | 同上无头测试入口，过滤 `/run/test_p07_gardener_seed` | 157 项，退出 0 |
| f9e094472 | 同过滤，含保留与跨章 | 244 项含前 157 项，退出 0 |
| 三版 | 无头 `res://tools/p07/p07_gardener_seed.gd -- --table` | 各退出 0。06P1～4、06S1～4 八项对照无差集 |
| e00fab63e | Xvfb 下 `--audio-driver Dummy --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_gardener_seed_ui` | 1842 项，退出 0 |

图形沿用上面的 Xvfb 和字号组合，改用空音频和 `--script res://tools/p07/p07_gardener_seed.gd -- --lang=zh --replay --shot=<目录>`，另跑 en。六组均为 36 步、0 不符、退出 0，无引擎错误。每组 35 帧，最后一步关窗。抽看中文大号第 20、31 帧和英文大号第 22、27 帧的替换预览、治疗与跨章状态。

- 黑豆三件只算 3 盾，生吃拒绝不改账。表中吃掉唯一蜜瓜时无留籽为 6 盾，有留籽为 9，尝鲜得 3 基础经验。山薯与蜜瓜熬汤，只有汤为 3 盾，加留籽为 9 盾。四种上限 12。满血治疗未浪费混种，汤在低于半血且存活时回复 24，半血与致死不触发。
- 练习存读后撤销能还原两件。换借土对象预告旧件失效，嫁接山梨由 6 盾到 9，移栽只计普通点前两种，收种至第二章剩蜜瓜 3 盾，托付后归零。随机流、实例编号和用户文件核对不变。
- **未覆盖。** 使用真实可种与可食定义、脚本收获、样本角色、对手、价格和下锅。没有验证正式解锁、实际搜索分布、正式料理或经验倍率。[字集与过渡名称](../../collaboration/qa/未解决区/QA-Character-Glyphs.md)留到正式接入前处理。

## 交接

见[规则与接续](../../collaboration/推进/acceptance.md#yield-garden)。引用 Claude 一线简报的全量 67297 项、486 套件、退出 1，开发方归于独占窗口和旧告警，不计独立全量通过。真人体验与实机统一后测。
