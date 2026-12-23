# P06-4 接 4B 与 P07-1K · 核心交接

2026-12-15 · 主 Codex · 两个独立候选，分别运行。**正常开启和双盾免费试摆可继续开发。** 本报告不放行中断自动删源、整阶段或开发 PR 合并。

## 地图上的包裹

[#1466](https://github.com/oZlUche/packsoudc/pull/1466) · [一线简报](https://github.com/oZlUche/packsoudc/blob/1caf41a4a/docs/collaboration/推进/2026-12-15-claude-1-P06-4-r2-join-4b.md) · [开发侧画面](https://github.com/oZlUche/packsoudc/tree/1caf41a4a/docs/reports/testing/evidence/2026-12-15-p06-4-r2-join)

被测 `1cb79155c77a48ec1c9caf40d98912ec04d7f497`。对照 `7ff68a294` 审核判定模块、地图、流程和测试。到 `1caf41a4a` 仅交简报和记录。确认和重访带原请求，先比槽位再核本局、地图、事件、节点、凭据与容器。实际提交再次比事件和物品键，先装箱再取走来源。旧窗口不能重造当前请求。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p06_parcel_join.gd
xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p06_parcel_trip_ui.gd
PACKSDC_TEXT_SIZE=large xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/parcel_join_shot.gd -- /tmp/parcel-en-large en
```

- 主线实跑流程 83、界面 40 项断言通过，均退出 0。地图 A 首败后在种子 70～109 中寻找可正常走到的落点，普通搜索收起后，搜到不能再搜再开包、先开包再搜都能完成。搜索有机会遇敌提前结束，不以固定三次作判据。
- 界面套件触发中英按钮，取消后局外记录未变、仍可开启，确认后进入容器，确认期间换包会被拒绝。确认文案检查覆盖样例物品名。流程套件还验证满包零取撤离、拿一件到地面后落盘、重新创建流程并继续、原点查看余量以及再败排除未取物。连点不重复注入，缺容器暂缓。过期请求的槽位为改请求字段模拟。
- 截图命令按 zh、en × small、medium、large 分目录跑六组，各三帧，退出均为 0。抽看中文中号和英文大号，菜单能区分开包与继续搜索，旧请求及暂缓提示未透露内容。工具直接站点，背景残留选出生点提示，沿用 [QA-Recovery-Hints](../../collaboration/qa/未解决区/QA-Recovery-Hints.md)，不能据此认定自然流程有错。
- [QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md) 补真实拆堆入包、托付、切槽和取消前后对照。地面整件转移不能证明拆堆。中断恢复按 [QA-Recovery-Identity](../../collaboration/qa/未解决区/QA-Recovery-Identity.md) 在合流版独立复测。一线旧版 `bdbb28b50` 全量有一项搜索断言失败，退出 1，另报 bake.gd 警告。本次未重跑全量。

## 万神院双盾免费试摆

[#1491](https://github.com/oZlUche/packsoudc/pull/1491) · [二线简报](https://github.com/oZlUche/packsoudc/blob/38a4e1ed5/docs/collaboration/推进/工作中/claude-2/P07-1K.md) · [开发侧图证与日志](https://github.com/oZlUche/packsoudc/tree/e85b8bdda/docs/collaboration/推进/工作中/claude-2/P07-1K-evidence)

被测 `3769145642ada58daf7852ea50980adcf2a2b02b`。相对 `b6c26f88d` 仅两扇试摆窗、测试、工具及 UID。单盾先放弃拖动、解除模态并隐藏，双盾限制为免费模式，返回再恢复单盾。未改万神院开放条件或另写防护算法。

```sh
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_earth_paired_trial.gd
PACKSDC_TEXT_SIZE=medium xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_paired_trial.gd -- --replay --lang=zh --shot=/tmp/paired-zh-medium
```

- 主线实跑界面 265 项通过，退出 0。中文中号和英文大号两组图形重放各 18 步、0 差异、9 帧、退出 0。抽看入口、共边原规则及试用、双盾初始、返回和再入。开关关闭无入口，开启后单盾改摆、关闭支柱，再借一面。无模拟远征，未发生发现。
- A 在 (1,1)、B 在 (3,3) 对角不传。A 移至 (1,2) 后共边，原额外贡献各 1，试用后分别为 0 和 2，两面盾本体格挡不变。返回单盾保留布局、开关、撤销和焦点。再进开启新草稿。拖动时 Esc 先取消拖动，再按退回。重复返回只退一次，标题栏关闭丢弃两份。
- 重放用内存流程、静音、初始用户文件为零。元数据、物品编号计数和全局随机流未变，未新增用户文件。真实存档、有声、原生窗口和 Tab 顺序见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。其余四档图形、旧演示回归及快速档仅引用二线自测。二线报告快速档断言通过但退出 1，另有独占窗口和 bake.gd 日志，不算整体验收通过。

## 环境与限制

Linux Godot 4.7.1.stable.official.a13da4feb，各用独立项目和用户目录，导入均退出 0。图形为 Xvfb、OpenGL 3。输出目录为示例，截图未提交，以上链接为开发侧留档。图形环境音频打开失败，退出阶段出现 ObjectDB、资源、渲染器或 RID 清理日志，未在这两条主路径观察到因此中断。过期、拒绝、缺失均属预期负例。未做全量、真人体验或实机验证。
