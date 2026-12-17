# P07 · 协防 A2、留盾与侦察，万神院双入口预检

2026-12-17 · 主线定向验证 · [运行摘录、文件清单与退出码](evidence/2026-12-17-p07-guard-scout-dual/results.txt) · [设计答复](../../collaboration/推进/acceptance.md#trial-bridge)

Linux，Godot 4.7.1.stable.official.a13da4feb。四份候选及一份组合副本分别用独立 HOME，项目根先跑 `godot --headless --import`。所有导入、筛选、取帧与重放均退出 0。以下 232 项按各卡最终受测版本统计，未叠加旧版重复断言。

| 入口 | 被测提交 | `godot --headless -s res://tests/run_tests.gd --` 后的筛选 | 结果 |
|---|---|---|---|
| [L1-20 A2](https://github.com/oZlUche/packsoudc/pull/1716) | d9a1f9cd497ab94335fbbad418fe7c033333d777 | /test_p07_marcus_guard_run | 33 + 32 |
| [T09 A1](https://github.com/oZlUche/packsoudc/pull/1722) | 169ea6c6525dada1eb3aeee8274a6a864014b685（代码 310c8aad4，之后仅记录） | /run/test_p07_trial_guard | 112 |
| [T08 核心](https://github.com/oZlUche/packsoudc/pull/1723) | 626b4a2696e96d637b76241f1625aa63d07e90f2 | /run/test_p07_trial_scout | 55 |

## 实测与对照

- **协防**　实际出征的马库斯，放入圆盾一面、两面，撤去一面，面板 5 → 7 → 5。用同装、同敌、同种子对照首次直接受击，格挡上限由 5 到 7，生效编号为主盾。回放读快照，关闭规则无协防明细。构造天生 14 对盾组 12 时增量 0，天生 11 时生效 12。6c10b0523 仅补文档。
- **图形**　`PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_marcus_guard_run_shot.gd -- <输出目录> zh`。核看五帧，战前显示 7 对 5，回放 1.0 秒挡 7。工具直接放盾并将玩家生命设为 10000，不能据此评估生存平衡。前版 0176049bf 的英文大字同命令末参 en，回放 1.2 秒挡 7，另跑 /test_p07_marcus_guard_run_flow 32 项，均不作新版覆盖。
- **留盾**　再跑 `godot --headless -s res://tools/p07/p07_trial_guard.gd -- --table`，9 行零差异。三处为构造位置，用真实定义格挡。全装 13 没空位，任取一圆盾剩 11 通过，取鸢盾只剩 7。换位后按身份显示贡献。重复上报不腾位。独立来源先到与盾组同为 11 时不达标，降到 10 后可过。
- **侦察**　构造双入口图，实调原演练。直达敌先动，观察 2 同秒，观察 3 严格抢先。绕行观察 2 多耗 4、余血 120、敌首动 2.8 秒，达标。再多观察 1 则超支。未结算、跨非法边、报价取消、二次付款拒绝与撤销属预期边界。没有模拟完整实战胜负。

## T07 可开工依据

用 L1-13 `371016350cd70d4f1f04886256c5a2c41d2f2f8f`，按清单取 T06 `31d5234c3eaf66c5dba2b56de30cd6cd7f65a152` 与 T01 `5f9f1fbee5058c71e88269356e15dbed38dcc0a3` 的 18 个原文件，未改宿主。T01 与代码 67266ad61 的差异仅文档。仅在本地副本验证模块能否共同加载，没有合并开发分支。

- 同一副本筛选 `/test_p07_trial_hunt`，两套件 985 项通过，单列于候选之外。
- 依次以 `godot --headless -s res://tools/p07/<工具>.gd -- --replay --lang=zh` 跑 `p07_trial_picker` 与 `p07_trial_hunt`，大地双盾 11 步、狩猎 20 步均零差异。两次独立运行，未证明同一窗口连续跨神返回。目录接线、回调与真实焦点路径由 [T07](../../collaboration/推进/发布/P07-T07.md) 验证。

## 未覆盖与交接

- 本次未发现新增玩法失败。T06 新版滚动范围与实际点击仍交 [QA-Trial-Picker-Fit](../../collaboration/qa/未解决区/QA-Trial-Picker-Fit.md)。[T05 上轮结果](2026-12-17-p07-guard-skill-picker.md) 保留，39728783d 的截图尺寸参数未重验。T08、T09 的窗口不在本次范围。
- [开发简报](https://github.com/oZlUche/packsoudc/blob/6c10b052326bd23271088a69682a8977a1e8504e/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-20-more.md) 报告前版全量中首敌不直击导致取样失败。新筛选器本轮通过不代表全量通过。[QA-Guard-Join](../../collaboration/qa/未解决区/QA-Guard-Join.md) 跟进候选合流。图形环境提示垂直同步不可设，退出仍有资源、ObjectDB 和显存清理日志，未归为新玩法失败。
- 17 格四盾真实背包、全量回归、各档图形完整矩阵、真人与实机未验证。没有阶段放行。
