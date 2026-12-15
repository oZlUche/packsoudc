# P07-1E 与 1L · 大地试用及牌池演练

2026-12-15 · 主 Codex · **两条核心路线通过开发交接。** 1E 仅限局内试用，1L 仅限演练。跨趟偏好、出征前正式禁用和整阶段均未放行。

## 1E · 先跳过，下次再试

[一线 #1494](https://github.com/oZlUche/packsoudc/pull/1494) · [简报](https://github.com/oZlUche/packsoudc/blob/77cf03179/docs/collaboration/推进/2026-12-15-claude-1-P07-1E-earth-trial.md) · [开发图证](https://github.com/oZlUche/packsoudc/tree/77cf03179/docs/reports/testing/evidence/2026-12-15-p07-1e-earth-trial)

实测 `77cf03179a50061a5d06ddb5a1b2b90d2c55c0b7`。相对 1D `545b5f944` 检查 1A、1B 接入、编译和战后事件。编译器通过换算函数应用一次贡献，普通传递提供试用机会，试用后按实际多给的量认定发现。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_1e_share.gd
xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_1e_share_route.gd
PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_trial_shot.gd -- /tmp/1e-zh zh
```

- 核心 44、界面路线 38 项，各退出 0，合计 82。以本轮分套件输出为准，不按简报再加一次 38。核对旧局、跳过、过期确认、连续接受、移开目标、改信及战败前未生效不记发现。
- 种子 38，安德烈乌斯奉大地，7×6 正式背包。从出生点 7 到搜索点 16 取铆接护板，横放 (1,1) 和 (2,1)，跨到 (2,2) 会落入更深层。搜索点 13 取得钢圆盾，放在 (3,1)。第一件有大地守护，第二件接收。普通传递双方各得 1 点额外格挡。
- 普通三选一附试用。跳过、重开不再弹，下次普通选择可接受。重选不刷新试用时机。接受后从磁盘继续，再战时护板自得 0、圆盾得 2，实际多 1，首次提示出现。退出本趟清掉试用。中文中号、英文大号各两帧，均退出 0，日志各见 EARTH 1、BOX true、FOUND true。
- **证据限制。** [路线工具](https://github.com/oZlUche/packsoudc/blob/77cf03179/tests/ui/test_p07_1e_share_route.gd) 走搜索和装包，但直接调用 fight_content，跳至战斗结尾，以测试经验推进普通升级并强制撤离。未证实自然走入战斗点、战前准备、自然升级和正常撤离的整条路径。交 [QA-Earth-Discovery](../../collaboration/qa/未解决区/QA-Earth-Discovery.md)。截图中出生点残留提示、战后反馈和时间轴挤压及新分栏合流留 [QA-Earth-Facts](../../collaboration/qa/未解决区/QA-Earth-Facts.md)。
- 仅引用一线报告，旧版 `74b4f4ad6` 全量有一项分层失败，交件头改用换算函数。一线报告定向复跑通过，旧版全量不能算交件头全量。

## 1L · 禁用一张可能换牌，也可能完全一样

[二线 #1497](https://github.com/oZlUche/packsoudc/pull/1497) · [简报](https://github.com/oZlUche/packsoudc/blob/53d3f57bc/docs/collaboration/推进/工作中/claude-2/P07-1L.md) · [开发图证和对照表](https://github.com/oZlUche/packsoudc/tree/53d3f57bc/docs/collaboration/推进/工作中/claude-2/P07-1L-evidence)

实测 `6751ed841e76848f5d3795593a80eaeba4b9d482`，到 `53d3f57bc` 无非文档差异。两份独立局从同一样例复制，禁用只写右侧副本。两侧都能重选才调用各自的真实重选。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_earth_pool_draw.gd
xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_earth_pool_draw.gd
PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_pool_draw.gd -- --replay --lang=zh --shot=/tmp/1l-zh
```

- 核心 106、界面 498 项通过。中文中号、英文大号各 28 步、零差异、27 帧，均退出 0。抽看禁用命中、重选前后、两边相同和次数用尽。样例、物品编号、全局随机流和用户文件检查通过。
- 种子 1 的内存升级样例，默认池 25，禁用后 24。禁万钧，默认首张万钧换成玉石俱焚，另两张不变。重选两侧余次从 2 变 1，再到 0，耗尽后拒绝且两边不动。另禁宝石化，首批仍同为万钧、card_regen、card_vitality。以上为样例观察值，不能固定为全局要求。
- 已摆出、质变、改信补选、甄选等拒绝试抽属预期。单侧不足和短池有手改副本，科技重选、已有真实档及原生窗口未覆盖，见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。二线另报快速档断言通过但退出 1，涉及旧独占窗口错误和 bake.gd 警告，未作为全量通过。

## 环境

分别导出两份项目和独立用户目录。Godot 4.7.1.stable.official.a13da4feb，Linux，导入均退出 0。上列图形工具另换英文 en、字号 large 和独立输出路径运行。音频设备不可用回退 Dummy，图形环境不支持垂直同步。1E 界面测试退出时报告 10516 个 ObjectDB 实例、5190 个仍在用的资源与 4 个纹理 RID。与[历史清理日志](../../collaboration/qa/未解决区/QA-Blue-Exit.md)同类，未做同路线父版对照，无法判定增量，未见 SCRIPT ERROR。未跑全量或复测旧缺陷，未做真人、实机、手柄与触屏验证。
