# P07-1I · 大地质变演练核心验收

2026-12-15 · 主 Codex · [任务](../../collaboration/推进/发布/P07-1I.md) · [#1474](https://github.com/oZlUche/packsoudc/pull/1474) · [Claude 简报与证据](https://github.com/oZlUche/packsoudc/blob/8a862c07b/docs/collaboration/推进/工作中/claude-2/P07-1I.md)

**独立演练核心通过。** 测试代码 `136e8e59040a74563ae18a463198c1b98cf1f8a7`。相对 `fed319a98`，游戏侧只新增演练、窗口、工具和两套测试及 UID。简报 `8a862c07b` 无额外代码差异。核对实现使用 LevelModule 的实际候选与 pick，预览另复制布局与等级，确认在演练上执行一次，正式写回入口拒绝。

## 独立运行

Linux 隔离用户及项目目录，Godot 4.7.1.stable.official.a13da4feb，图形用 Xvfb、OpenGL 3、Mesa llvmpipe。下列 godot 指该版本。先执行 `godot --headless --path . --import`，退出 0。

| 命令 | 实测 |
|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_earth_choices.gd` | 80 项，退出 0 |
| `xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_earth_choices.gd` | 300 项，退出 0 |
| `PACKSDC_TEXT_SIZE=medium xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_choices.gd -- --replay --lang=zh --shot=/tmp/choices-zh-medium` | zh、en 各配 small、medium、large，分别用独立输出目录。六次各 19 步，0 不符，均退出 0。每次 18 帧，末步关闭。 |

- 种子 1，7×7 借用棋盘。开局磐石、举重若轻、支柱。磐石预览盾 32 加匕首 16，合计 48。换支柱时长剑与双刃各 5 层随机增益。收起再看回原牌，批次与抽取进度保持。核心套件另验直接选支柱与预览后选支柱的下一批一致。
- 确认磐石后把双刃从支柱移到边缘，该件多 32，合计 48 → 80。恢复原摆法、重练、关窗均符合预期。失效牌、重复确认、越界摆放、甄选时强选质变属于预期拒绝。
- 开局、同级普通优先、升级、已有支柱、质变耗尽转通用的实际候选均无超出可抽集合或隐藏 ID。甄选单列。核对演练样例、物品编号及静音重放随机状态未变。这里验证的是抽到的牌是否合法，不推论全池每张都抽过。
- 本次另看中文中号 02 与 03、中英大号 09。确认后变化与合计可见。选中按钮文字反差不足，交 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)，不影响本次机制交接。

## 范围和日志

无脚本报错。无音频设备时退到空音频驱动，另有垂直同步提示及退出时纹理、RID、ObjectDB 和资源清理日志，未定位成因。Claude 在前版 `7c23f4d60` 的快速档退出 1，简报归因于既有窗口报错与静态警告。本轮未复跑完整回归，未据此判定最终版全量通过。

程序触发按键和移位，未验物理拖动、有声点击、其他种子、正式远征接入或真实存档往返。真人体验与实机留待统一验证。[接续决定](../../collaboration/推进/acceptance.md#earth-choices)。
