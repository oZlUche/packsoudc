# P07 狩猎分标 · 实战第二段与可操作演练

2026-12-16 · 主 Codex · [设计答复与接续](../../collaboration/推进/acceptance.md#hunt-combat)

**结论**　L1-03 已在受控战斗中将第二档转给另一目标，并记录本局发现。L2-01 的操作对照可供合流。尚未打通玩家从万神院正常选择狩猎、常规出征和跨局收藏的完整路线。候选保留默认关闭。

## 本轮实测

两份 Git 快照分别导出，Linux，Godot `4.7.1.stable.official.a13da4feb`。并行首跑共用临时日志，结果弃用。改为每份独立 HOME、XDG 和 TMPDIR 后重跑，以下只计隔离结果一次。两份各 2 套件，脚本错误与工具判定的非预期错误均为 0。

| 任务与代码 | 命令 | 结果 |
|---|---|---|
| [#1531](https://github.com/oZlUche/packsoudc/pull/1531) [`4075f86cc33560e815e595c681c5a5890ee997de`](https://github.com/oZlUche/packsoudc/commit/4075f86cc33560e815e595c681c5a5890ee997de) | `bash tools/test.sh --focus /test_p07_hunt_run` | 核心 69，界面 52，退出 0 |
| [#1532](https://github.com/oZlUche/packsoudc/pull/1532) [`5e1957b670730b794365c282b87ef1e2bd15bba5`](https://github.com/oZlUche/packsoudc/commit/5e1957b670730b794365c282b87ef1e2bd15bba5) | `bash tools/test.sh --focus /test_p07_hunt_split` | 核心 222，界面 633，退出 0 |

对比[前次接口验收](2026-12-16-hunt-split-interface.md)，两分支的纯判定与 UID 相同。新版允许空主标按推荐校验。一线在开战时仍传入原规则已确定的主标。确认绑定待战节点和内容，战斗编译换入继承原计点的规则。副标有效才替换第二档，副标独立记层。

### 实战

1. [界面路径](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/tests/ui/test_p07_hunt_run_flow.gd#L144-L191) 用安德烈乌斯种子 38，出生点 7 直接调用局内改信，工具触发战斗和普通选牌。1.8 秒首次线索，跳过后下次试用。经过节点 26 到精英节点 38，在处刑者战前确认主甲、副攻击节奏。
2. 为使战斗持续到第二档，工具把基础生命上限改为 10000。中英文均于 12.7236 秒出现分标事件，战记中攻速 −9%，主甲本档扣 0，本局发现为真。确认、取消、换敌、改信清除、重复收件和本局序列化另有定向断言。无法据此推断正常生命下的成功率。
3. [模拟对照](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/tests/run/test_p07_hunt_run.gd#L284-L310) 中，护甲 100、恢复 20/秒，对照组恢复不变，分标组恢复每秒少 2，未再结算一次主标加深。开战前无恢复走原档。战中途失效和真实手选恢复转空甲仍需一线补证。

### 自动图形与演练

Xvfb、OpenGL 3、软件渲染，`PACKSDC_TEXT_SIZE=large`，两种语言各运行以下入口。四次退出均为 0。小中字号本轮未重跑。

- `godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_hunt_run_shot.gd -- <目录> <zh或en>`，各 7 张。抽看中文大字第二档。开发者[同位置截图](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/docs/reports/testing/evidence/2026-12-16-p07-l1-03/p07_hunt_zh_large_7_split_log.jpg)供对照，本轮环境无共享截图挂载。
- `godot --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_hunt_split.gd -- --replay --shot=<目录> --lang=<zh或en>`，每种语言 15 步、14 张、0 不符，最后一步关窗。脚本核对物品编号、全局随机流与用户文件不变。抽看英文大字恢复弓手，专拆恢复 10 → 9 → 8/秒，分标停在 9/秒并改加 3 层减速。两份借物算例与六份模拟对战分开，均未作为账号发现凭据。

## 局限与下一步

- **玩法与入口**。[神殿就绪条件](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/core/meta/pantheon.gd#L89-L98) 依赖专属牌，当前狩猎无该组。[出征](https://github.com/oZlUche/packsoudc/blob/4075f86cc33560e815e595c681c5a5890ee997de/core/run/game_flow.gd#L1659-L1666) 会读万神院选择。此处为代码核对。L1-06 接正常入口，L1-03 补手选主标、战败后收藏与下趟偏好。无信者和其他神沿用原规则。
- **显示与工具**。空甲显示、神坛百分比与按层实扣、交易提示及统计浮层等证据已交 [QA-Hunt-Split](../../collaboration/qa/未解决区/QA-Hunt-Split.md)。一线定向退出有 ObjectDB、6261 个资源仍占用等清理日志，图形有 V-Sync 及退出清理信息。无效选择和换敌失效属于预期负例。未复测修复 PR。
- **未验**。本轮未跑阶段全量、真人或实机。开发简报中旧版全量退出 1，不能代表这两份新代码。后续按交付版本由检验线独立回归。
