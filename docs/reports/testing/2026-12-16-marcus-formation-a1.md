# P07-L2-09 · 马库斯军功牌布阵 A1

2026-12-16 · [任务](../../collaboration/推进/发布/P07-L2-09.md) · [开发记录](https://github.com/oZlUche/packsoudc/blob/5c123a47ed2bb0d2cf91523217f303c6315d9315/docs/collaboration/推进/工作中/claude-2/P07-L2-09.md) · [#1604](https://github.com/oZlUche/packsoudc/pull/1604) · [八问裁定](../../collaboration/推进/acceptance.md#marcus-a1)

**布局演练通过开发交接。** 被测版本 [`eaba04524794d2e60a8d32b60907db27bf919851`](https://github.com/oZlUche/packsoudc/commit/eaba04524794d2e60a8d32b60907db27bf919851)。比对 `9c4e7170c` 共新增 11 个文件，含认领记录、三份规则和演练文件、测试、表格工具及对应 UID。未改正式入口。检查了[四邻与指定资格](https://github.com/oZlUche/packsoudc/blob/eaba04524794d2e60a8d32b60907db27bf919851/core/run/faith/p07_marcus_formation.gd)、[伤害结算](https://github.com/oZlUche/packsoudc/blob/eaba04524794d2e60a8d32b60907db27bf919851/core/run/faith/p07_marcus_formation_effect.gd)与[演练输入](https://github.com/oZlUche/packsoudc/blob/eaba04524794d2e60a8d32b60907db27bf919851/core/run/faith/p07_marcus_formation_practice.gd)。

## 独立执行

Linux 隔离目录和独立 HOME，Godot `4.7.1.stable.official.a13da4feb`。从该提交导出 core、ui、assets、data、project.godot、tests 和 tools，在项目根目录依次运行。

| 命令 | 退出码 | 结果 |
|---|---|---|
| `godot --headless --import` | 0 | 完成导入 |
| `godot --headless -s res://tests/run_tests.gd -- /run/test_p07_marcus_formation.gd` | 0 | 1 套件、87 项断言通过，跳过 0 |
| `godot --headless -s res://tools/p07/p07_marcus_formation.gd -- --table` | 0 | 重建六种布局及首战、第五战逐击对照 |

三份日志均未见 `ERROR:` 或脚本错误。无新增游戏或工具问题。对角、无牌、没有贴边盾等拒绝结果符合预期。套件计数仅代表该套件。

## 实测与复算

演练用真实物品、8×6 棋盘和战斗推进。对手为 400 生命、每 2.5 秒打 28 的构造样本，战斗 12 秒。第五战预置 4 军功，未连打五场。开场盾为演练内部的临时吸收池。

| 牌 | 本次观察 | 对照 |
|---|---|---|
| 02P2 守纪 | 两盾贴边、另有武器，受伤 76 → 62。首击 28 − 11 − 12 = 5，5 秒整 28 − 9 = 19 | 5 + 3 × 19 = 62。武器仅碰角保留 12 盾但无 +2，只有武器无盾时守纪不生效 |
| 02P4 交叉掩护 | 保持两盾，剑斧相对与转角的首战总伤为 204.78 和 196.78，第五战为 223.29 和 213.49 | 差 8 和 9.8，均来自前 6 秒。银阶手斧 6 + 0.3 + 0.6 = 6.9。多格剁刀跨上、左两格仍是一件 |
| 02S1 齐步 | 未指定与无牌一致，指定两件后 196.78 → 206.78 | 两次各加 5，非邻接指定被拒 |
| 02S2 守住阵线 | 单独使用受伤 76 → 60，基础 9 的盾减量封顶 16 | 首击余 19 减到 3。四牌同时生效时先用 12 开场盾，再减余下 5，实际失血 0 |

A1 应测四个 ID 均有无牌、持牌未触发与生效样本。未验 A2 在途提交 `997e20e20` 的其余四牌、换装交互、五位选择及自动图形。未验证正式角色、跨系统合流或全量回归。真人与实机未测，留待统一进行。继续 A2，正式开放另议。
