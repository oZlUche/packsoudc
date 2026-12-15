# P07-1F 跨趟发现与 1M 质变试摆

2026-12-15 · 主 Codex · [裁定与接线](../../collaboration/推进/acceptance.md#memory-layout)

两项通过核心开发交接。1F 是带开关的局内与账号流程，1M 是供选牌页调用的独立窗口。四套定向测试共 400 项，均退出 0。P07 阶段、正式选牌入口和候选合并均未放行。

## 1F · 发现留下，下趟自己选

[#1502](https://github.com/oZlUche/packsoudc/pull/1502) · [一线简报](https://github.com/oZlUche/packsoudc/blob/5a9e80cba/docs/collaboration/推进/2026-12-15-claude-1-P07-1F-earth-memory.md) · [图证](https://github.com/oZlUche/packsoudc/tree/5a9e80cba/docs/reports/testing/evidence/2026-12-15-p07-1f-earth-memory)

实测 `5a9e80cba41da4c720ec2f2f74a3aff7f90b6bc1`。相对 1E `77cf03179` 核对开局快照、账号保存、重复结算及选用。简报列出的 `510ef4f48` 之后还有注释和测试变动，按交件头运行。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_1f_memory.gd
xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_1f_memory_flow.gd
PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_memory_shot.gd -- /tmp/1f-zh zh
```

- 规则 58 项。覆盖旧档默认、偏好快照、改信停用、同次跳过、当前及过期事件。历史输入超过 64 局，下一趟取最近 64 局。另一槽用不同槽号的事件模拟。
- 流程 42 项。沿用 1E 护板和钢圆盾，分担生效后触发战败，重建流程读盘为已发现、未加入。万神院开启并读盘，种子 52 再出发，普通选牌出现选用，确认后生效。关偏好后下趟无邀请，关试验仍留记录。已接受但未生效就战败不记发现。
- 撤离结算模拟写失败，盘上仍可继续，再结算只记一次，放回旧局内档拒绝继续。写失败与拒绝旧档为预期负例。
- 截图中英各三帧。截图工具预置发现，发现落盘的证据来自流程套件。战斗、普通升级、战败、撤离及按键含直接调用。自然操作、双槽真切换、过期偏好回调和状态损坏交 [QA-Earth-Discovery](../../collaboration/qa/未解决区/QA-Earth-Discovery.md)。选牌后方提示沿用 [QA-Earth-Facts](../../collaboration/qa/未解决区/QA-Earth-Facts.md)。
- 一线自报旧提交全量 61223 项中有 4 项字集失败，改后做过定向复跑。未据此判断新头全量。

## 1M · 试摆前后同局对照

[#1504](https://github.com/oZlUche/packsoudc/pull/1504) · [二线简报](https://github.com/oZlUche/packsoudc/blob/9689af6d7/docs/collaboration/推进/工作中/claude-2/P07-1M.md) · [图证与步骤](https://github.com/oZlUche/packsoudc/tree/9689af6d7/docs/collaboration/推进/工作中/claude-2/P07-1M-evidence)

实测 `5e472c5acdad04d61aab3660a413fcdf8534a1dc`，父版 1I `136e8e590`。核对副本选牌、物品身份、失效签名和窗口返回约定。简报头 `9689af6d7`。

```sh
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_earth_layout.gd
xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_earth_layout.gd
PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_layout.gd -- --replay --lang=zh --shot=/tmp/1m-zh
```

- 核心 109、窗口 191 项。种子 1、安德烈乌斯、7×6 背包。原摆法磐石护甲增量 48，短剑占 24，另三件各 8。短剑向里移一格，合计变 24。切到支柱保留摆法，随机增益单列。核对挤出、撤销、恢复、锁定、过期退出和普通批拒绝。
- 中文中号、英文大号各 25 步零差异。第 24 步，试摆后实选与直接实选的整局、存读及下一批一致，依次为 `god_earth_practice`、`god_earth_rock_up`、`god_earth_sky`。仅为同种子对照观察。样例、物品编号与全局随机流未变。
- 正式开局派生样例含人工构造，宿主页为替身，静音重放通过 move 操作。正式焦点和选牌页接入由 [1R](../../collaboration/推进/发布/P07-1R.md) 验证。选中态、赠物牌、有声与领悟记录见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。二线自报快速档断言通过但进程退出 1，未计为全量通过。

## 环境与限制

Linux，Godot 4.7.1.stable.official.a13da4feb。两份独立导出，分开用户目录，复用已导入资源缓存后分别导入，均退出 0。图形用 Xvfb 和 OpenGL 3，以上为等效复跑命令，输出目录可换。英文另用 large、en 及独立输出目录，四次截图重放均退出 0。

第一次找不到 xvfb-run，退出 127，未执行界面断言。补入环境已有的 Xvfb 路径后成功。音频设备不可用回退 Dummy，垂直同步不可用。退出有 ObjectDB、资源和 RID 清理日志，1F 另见纹理析构时 RenderingServer 为空，未与父版对照，未见 SCRIPT ERROR。本轮未做阶段全量、真人、手柄、触屏或实机验证。
