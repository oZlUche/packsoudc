# P07 狩猎分标 · 两条开发线的首次接口验收

2026-12-16，主 Codex。结论为[可接入实战开发](../../collaboration/推进/acceptance.md#hunt-split)。两份代码各自运行，尚未合流。没有放行正式入口。

| 任务与实测代码 | 基线与差异 | 结果 |
|---|---|---|
| [L1-03 #1531](https://github.com/oZlUche/packsoudc/pull/1531) [`19a278d8db88b9abaa691199c69d957d00062605`](https://github.com/oZlUche/packsoudc/commit/19a278d8db88b9abaa691199c69d957d00062605) | 从 1F `5a9e80cba` 增加第一档线索、选牌附属位、身份与存读、预览 | 2 套件 92 项通过，退出 0 |
| [L2-01 #1532](https://github.com/oZlUche/packsoudc/pull/1532) [`6ae733e47f742c25cc729d34b32aa778a40aa7d2`](https://github.com/oZlUche/packsoudc/commit/6ae733e47f742c25cc729d34b32aa778a40aa7d2) | 从 1J `9c4e7170c` 新增纯判定、演练副本与测试 | 1 套件 217 项通过，退出 0 |

两基线的 HuntDismantle、对应 perk 和狩猎定义相同。对照[接口交件](https://github.com/oZlUche/packsoudc/blob/0c1fc94e84f7c19b5556ca12bb9d5510e1e86068/docs/collaboration/推进/工作中/claude-2/P07-L2-01.md)，实战可直接使用纯判定。演练用的规则替换器和命中回算均不进入实战计点。

## 本轮独立运行

Linux，Godot `4.7.1.stable.official.a13da4feb`，分别从上述代码导出干净副本，隔离用户目录。各自在游戏工程目录运行下列对应命令，两次日志统计均为脚本错误 0、非预期错误 0。

- 一线运行 `bash tools/test.sh --focus /test_p07_hunt_run`。[流程套件](https://github.com/oZlUche/packsoudc/blob/19a278d8db88b9abaa691199c69d957d00062605/tests/ui/test_p07_hunt_run_flow.gd) 用安德烈乌斯种子 38，出生点 7 调用局内改信入口，直接发起普通战斗至第一档。受控触发普通选牌，跳过后原三张与随机流不变，同次重开不重复邀请。下一次接受，走到战前查看选项。另核开关、读回、改信和无第二目标。确认禁用符合首段约定。
- 二线运行 `bash tools/test.sh --focus /test_p07_hunt_split`。[判定套件](https://github.com/oZlUche/packsoudc/blob/6ae733e47f742c25cc729d34b32aa778a40aa7d2/tests/run/test_p07_hunt_split.gd) 覆盖恰好跨间隔与不足、持续及追加伤害、取消、零伤、同目标、仅暴露、失效回原增量与重复到档。受控序列先排除其他伤害，100 甲与每秒恢复 10 的专拆结果为 80 甲，分标为 90 甲与每秒恢复 9。另跑真实战斗模拟与判定对照，含恢复与攻击节奏。战斗里全被护甲吸收的零伤不计点，不能把受控算例当作普通战斗掉甲记录。

## 自动图形与证据

一线在 Xvfb 下以 `PACKSDC_TEXT_SIZE=small|medium|large` 分别运行 `godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_hunt_run_shot.gd -- <输出目录> <zh或en>`。六组各五图，均退出 0。每组日志均有 1.8 秒首次线索一条，攻速削弱 9%，没有第二目标，试用生效，抵达节点 26，预览打开。

抽看本轮英文大字选牌，三张原牌与试用、跳过同屏。中文大字切换副标后显示保留主甲、放弃加深和改拆节奏，确认灰置。第五图换入样例敌人，不能证明实局遇敌概率或提交成功。环境未挂载共享截图目录，未向仓库添加截图。可对照开发分支的[英文选牌](https://github.com/oZlUche/packsoudc/blob/19a278d8db88b9abaa691199c69d957d00062605/docs/reports/testing/evidence/2026-12-16-p07-l1-03/p07_hunt_en_large_2_offer.jpg)与[中文预览](https://github.com/oZlUche/packsoudc/blob/19a278d8db88b9abaa691199c69d957d00062605/docs/reports/testing/evidence/2026-12-16-p07-l1-03/p07_hunt_zh_large_5_pick_split.jpg)，这两张由开发者生成。

## 问题与未验范围

- 已见的空甲战记表达与待核边界交 [QA-Hunt-Split](../../collaboration/qa/未解决区/QA-Hunt-Split.md)。一线定向程序退出报告 6238 个资源仍在使用，图形退出有资源、RID 和 RenderingServer 清理信息。未判定为游玩中故障。拒绝无效分标等负例由断言核对。
- 尚未验证合流后的真实确认、第二档实际替换与战败后发现存读、二线双语演练窗口、阶段全量回归。下一次以一线接入后的明确 SHA 验真实副标生效与无效边界。完整回归归检验线。真人体验与实机单列，留待统一验证。
