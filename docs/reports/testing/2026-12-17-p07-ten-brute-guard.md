# P07 · 战前十牌、压怒挑战与协防演练

2026-12-17 · 主 Codex · [规则答复](../../collaboration/推进/acceptance.md#ten-four) · [命令退出码与原始输出摘录](evidence/2026-12-17-p07-ten-brute-guard/results.txt)

## 独立定向结果

在隔离副本切到下表提交。各自独立 HOME，Godot 4.7.1.stable.official.a13da4feb，先运行 `godot --headless --import`，再用 `godot --headless -s res://tests/run_tests.gd --` 加表内参数。十个套件合计 4477 项，所有列出的进程均退出 0。只核对应玩法，未跑阶段全量。

| 交件与实际运行版本 | 过滤参数 | 断言 | 开发结论 |
|---|---|---:|---|
| [#1677](https://github.com/oZlUche/packsoudc/pull/1677) [534e8544e](https://github.com/oZlUche/packsoudc/commit/534e8544eebcbc2816ca80577876db3deaf6df86) | `/test_p07_andreus_ten /test_p07_faithless_run` | 300 | 已测战前路线可继续。附着、改信及完整预演另列 |
| [#1704](https://github.com/oZlUche/packsoudc/pull/1704) [e1a6cbc02](https://github.com/oZlUche/packsoudc/commit/e1a6cbc02fb12fb88dbbda8d8b2c08987dd7462a) | `/test_p07_trial_brute` | 911 | 蛮神挑战可接续 |
| [#1703](https://github.com/oZlUche/packsoudc/pull/1703) [d990de96d](https://github.com/oZlUche/packsoudc/commit/d990de96d2a57df92ae5a9d4549a2204ae89ec45) | `/test_p07_marcus_guard` | 3266 | 协防副本可供接入，未测实局受击 |

### 安德烈乌斯

[简报](https://github.com/oZlUche/packsoudc/blob/534e8544eebcbc2816ca80577876db3deaf6df86/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-18-more.md) 的 c7e9b3f14 到实测头只改了两份测试，核对过游戏代码相同。差异包括以出手为单位取消伤害包、首件就绪调序、首击行、求饶和地图再入。定向包含假退、躲藏、先手、抢先、求饶、暗记和 A—E—B。构造持牌和初始棋盘，不代表从零选齐十牌。

图形运行 `res://tools/p07/p07_andreus_ten_shot.gd -- <输出目录> zh a2`。种子 38，探头选付 2，倒计时 60 → 58，洞察 1 → 3，进入 20 号点。第 3 帧见敌方 0.6 → 1.8 秒、闪避 21%、假退迎战和抢先一步。按假退后进入战斗。第 1、3 帧仍有起点提示，辅助构造与常规入口待区分。[检验单 13](../../collaboration/qa/未解决区/QA-Faithless-Scout.md#ten-impact) 含同一命中附着和十牌改信差集，无证据断言附着已出错。完整四秒比较转 [L1-22](../../collaboration/推进/发布/P07-L1-22.md)。本次未包含修复 #1699 或 #1708。

### 蛮神与马库斯

两项分别用 `godot --headless -s res://tools/p07/p07_trial_brute.gd -- --table` 和 `godot --headless -s res://tools/p07/p07_marcus_guard.gd -- --a2`。同工具改为 `--replay --lang=en` 无头重放，中文大号图形改为 `--replay --lang=zh --shot=<输出目录>`。三项图形均用 `PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s` 接对应工具和参数，Mesa llvmpipe。核对重放日志和关键帧，未作逐帧审美验收。

- [蛮神交件](https://github.com/oZlUche/packsoudc/blob/d2315147eb2e514b63128774d9c1d9b8787ce522/docs/collaboration/推进/工作中/claude-3/P07-T03.md) 用同初态实打两局。72 行表中 2 秒档早段少 0.8、6 秒多 0.8，净差 0 仍达标。2.6 秒档 5.2 秒接到，4.5 秒结束失败。1 秒档保留原节拍。中英各 19 步零不符，抽看达标和提示第二级。未独验暂存未进入与禁止压怒的专门界面。
- 协防 A2 经副本棋盘、实际编译取层，再交 A1 算法。方阵、军功牌移远与构造散放均为 11，另两角色均为 5。鸢盾失效后 7，恢复到 13。非法重叠被拒且副本未变。中英各 51 步零不符，抽看四盾、换角色与庇护。真实受击、损坏时机和回调留 L1-20，未把推演当实战。

## 日志与未测

没有脚本错误。无效移入等是预期拒绝。VSync 不可设置出现在虚拟显示下。蛮神及十牌进程退出时出现 ObjectDB、资源清理日志，十牌图形另有退出时 RenderingServer、RID 和分配器提示。摘录保留日志，未做父版归因，不能称零错误。未将 Claude 自测、阶段全量、其他字号、真人体验或实机验证计入本次结果。
