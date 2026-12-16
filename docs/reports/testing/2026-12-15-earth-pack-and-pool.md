# 质变选牌用背包试摆与出征暂避演练 · 2026-12-15

[入口与规则裁定](../../collaboration/推进/acceptance.md#pack-pool)。两条候选分别通过已测核心，未验 1S 合流，未放行正式牌池或阶段版本。

| 候选 | 实测 SHA | 交接证据 |
|---|---|---|
| [1R #1515](https://github.com/oZlUche/packsoudc/pull/1515) | `f56dd6229f7efb640adce0407e27d471ab36cf28` | [一线简报](https://github.com/oZlUche/packsoudc/blob/f56dd6229/docs/collaboration/推进/2026-12-15-claude-1-P07-1R-pack-layout.md) · [开发图证](https://github.com/oZlUche/packsoudc/tree/f56dd6229/docs/reports/testing/evidence/2026-12-15-p07-1r-pack-layout) |
| [1Q #1512](https://github.com/oZlUche/packsoudc/pull/1512) | `713b71b9413c94f8c8d9eed7eed61741f41c6b87` | [二线简报](https://github.com/oZlUche/packsoudc/blob/fd249c0eb/docs/collaboration/推进/工作中/claude-2/P07-1Q.md) · [回放](https://github.com/oZlUche/packsoudc/blob/fd249c0eb/docs/collaboration/推进/工作中/claude-2/P07-1Q-evidence/replay.md)。`fd249c0eb` 与后续 `6d66e81d2` 相对被测版仅补文档和证据。 |

## 主线独立运行

Godot 4.7.1.stable.official.a13da4feb，Linux。工作盘已满，两个 SHA 分别导出到内存盘，隔离 HOME、XDG 和临时目录。1Q 复用初始导入缓存后重新导入。两次 `godot --headless --editor --import` 退出 0。图形用 Xvfb 1920×1200、OpenGL 3 软件渲染。界面测试运行 `godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- <过滤串>`，核心测试将图形参数替换为 `--headless`。

| 过滤串 | 通过断言 | 退出码 |
|---|---:|---:|
| 1R `/ui/test_p07_1r_pack_layout.gd` | 40 | 0 |
| 1Q `/run/test_p07_earth_pool_plan.gd` | 135 | 0 |
| 1Q `/ui/test_p07_earth_pool_plan.gd` | 264 | 0 |

**1R**　核对 1P 至候选的选牌面板、地图退出键与 1M 接线。自由模式，种子 38，andreus 奉大地。两只皮包在 (0,0)、(3,0)，磨刀石 11 在 (2,1)。开局发出 god_earth_stone、god_earth_practice、god_earth_pillar。点「用背包试摆」切换前两张，移动、撤销，拖动时 Esc 取消，再按返回原批与焦点。底层选牌、跳过、禁用、重选均被挡住。背包、编号、随机状态、存档内容未改。实选第二张后，护甲、真实伤害与随机增益层数和原布局预览一致，与未试摆的同种子局快照一致。移走物品导致关闭并提示刷新，旧回调被拒。关闭试验、非大地和普通选牌均无该入口。

**1Q**　核对本趟快照、逐批资格判定和副本临时排除。自由模式种子 1，选择厚土，开局质变不受影响。普通批次生效，重选 2 → 1，未挪用局内移除。途中改为宝石，存读仍暂避厚土，再出发才改用宝石。发牌和选牌调用真实等级模块，经验、初始重选次数及改信条件为演练构造。

- 无头运行 `--script res://tools/p07/earth_pool_plan.gd -- --table=<输出.md>`，退出 0。三组各八批、存读和反例的输出与[开发记录表](https://github.com/oZlUche/packsoudc/blob/fd249c0eb/docs/collaboration/推进/工作中/claude-2/P07-1Q-evidence/table.md)逐字节一致。无配置保持默认。凝练缺前置时原样发牌，资格满足后才暂避。厚土组第 6、8 批即使默认没有厚土，其他牌也可随池子变化，抽取计数与同状态默认一致。
- 两版均以 `PACKSDC_TEXT_SIZE=medium` 配 zh、`large` 配 en 复跑图形。1R `--script res://tools/p07/pack_layout_shot.gd -- <目录> <语言>` 两次 SAME true。1Q `--script res://tools/p07/earth_pool_plan.gd -- --replay --lang=<语言> --shot=<目录>` 各 22 步，0 不符。四次退出均为 0。抽看入口、挪动、过期提示、暂避生效、存读和重开。独立截图临时生成，链接为开发方图证。

## 缺口与交接

1. **测试覆盖**　1R 比较下一批时允许两边均无欠选，未证明下一次真实发牌非空且一致。角色自比较不作为证据，现场值取自日志。1Q 英文大号选中牌字底反差偏低。甄选计数读回类型差异仅引自二线，未认定损失。均交 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。
2. **环境与负例**　ALSA 不可用，静音运行。退出出现纹理、RID、资源与渲染服务清理日志，未确认由本改动引入。未见 SCRIPT ERROR。失效关闭、特殊批次不暂避和短池暂停符合预期。
3. **引用和未测**　开发方报告 1R 早期 `2ed3cf01e` 全量与 1Q 快速档均退出 1，涉及既有窗口日志与告警，1R 另报后续已改同名变量。均不作本轮全量证据。未单独复跑继承套件、三档全部组合、真人、实机和手柄。阶段完整回归归检验线。1Q 正式账号接线未开放。
