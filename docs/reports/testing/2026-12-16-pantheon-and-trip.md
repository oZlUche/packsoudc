# P07 · 万神院免费演练目录与安德烈乌斯同趟组合

2026-12-16 · 主 Codex · [交接决定](../../collaboration/推进/acceptance.md#pantheon-trip)

| 范围 | 亲测版本 | 可接续 | 尚未验证或受限 |
|---|---|---|---|
| L1-06 [#1551](https://github.com/oZlUche/packsoudc/pull/1551) | [`0786efbd9`](https://github.com/oZlUche/packsoudc/commit/0786efbd96c02bda27ced4d1540abc42576a0c7b) | 营地入口、四类练习、返回与样本隔离 | [补验日神开局](#depart)，跨档和整局循环待验 |
| L2-03 [#1548](https://github.com/oZlUche/packsoudc/pull/1548) | [`5a88b34cc`](https://github.com/oZlUche/packsoudc/commit/5a88b34cc9f9b063f2860b92c664692e75bcfa57) | 两条五次选牌路线与开场结算 | 探头旧估时不采信，求饶增量未组合，正式战斗未验 |

两个候选分别从对应 SHA 导出。#1551 相对 `8e22ac3ae` 增加目录、万神院入口和练习窗口等，角色页采用 1T。#1548 相对 `52c725325` 通过 `4e276c79a` 取 1V 及其自带的 1T，新增同趟演练，并改为在防御后处理藏身。两个候选未合并，不能据此认为在目录中能玩到同趟组合。

## 复现与结果

在独立用户目录用 Godot 4.7.1.stable.official.a13da4feb 运行。两组最终定向命令均退出 0，所选套件跳过 0、脚本错误 0，测试脚本判定非预期错误 0，内容校验各 38 类一致。

1. #1551 运行 `bash tools/test.sh --focus /test_p07_pantheon_play`，目录 25、界面 82，共 107 项。默认关闭，开启后营地提供入口，出发页选神处无此键。切换日神样本，关窗转到狩猎，再回日神恢复默认。无信者重开获得独立副本。返回后核对焦点、滚动位置、账号、文件和物品编号。
2. Xvfb 1920×1200、Mesa llvmpipe 下运行 `PACKSDC_TEXT_SIZE=large "$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_play_shot.gd -- <输出目录> <zh 或 en>`。两次各 8 帧、退出 0。抽看双语目录、中文大地与日神、英文狩猎与无信者、中文返回目录和英文退出。狩猎仅演练，无信者单列角色。未挂载共享截图目录，截图未归档。
3. #1548 运行 `bash tools/test.sh --focus /test_p07_andreus_opener`，同趟 48、规则 188、界面 603，共 839 项。因藏身计算变更，本次含受影响的单牌演练。另跑 `"$GODOT" --headless --path . --script res://tools/p07/p07_andreus_opener.gd -- --trip`，退出 0。

## 同趟对照

每趟 6、12、18、24、30 级各一次，选通用牌也占一个位置，重复拿牌与用尽后再选的拒绝属于预期负例。用副本的背包和敌人，不掷随机。测试检查样例局、编号、随机流与用户文件隔离。

| ID | 本次结果 |
|---|---|
| 01P1 先手准备 | A 路毒蛇首段全挡，同刻第二段扣 2，先手在 1.6 秒中断。B 路神射手首次实际掉血前有 +3、+6。 |
| 01P2 谈判、01S2 讨个价 | 两项仅列 1T 与 #1530 引用，未测新报价和同趟求饶。 |
| 01P3 藏身 | A、B 共三战采用模拟效果，与 1V 账本对照。填满后第一箭掉 8。不含承伤倍率与识破。 |
| 01P4 暗记 | A 路 18 级混选通用。构造抵达 15、24、再到 15，毒蛇两向，重复不加。偷袭削 40%，次数 3→2。未走真实地图移动。 |
| 01S1 抢先一步 | B 路毒蛇削 20%，手斧首动 0.9→0.0 秒，次数 3→2。 |
| 01S3 探头 | B 路花 1 地图时间，未扣偷袭。旧估时 1.0 秒，实际与账本均 2.0 秒，估时不通过。 |
| 01S4 佯退 | A 路填包后加 12。B 路探头后再决定，首箭全挡加 20，未扣偷袭。 |

<a id="depart"></a>
## 同日补验 · 演练后从出发页奉日神开局

[提交 `3c2bc9731`](https://github.com/oZlUche/packsoudc/commit/3c2bc9731fad9c4fbecf56d8a8dd86579ba614fd) 相对 `0786efbd9` 只增加界面测试。实际取[简报头 `2641600a1`](https://github.com/oZlUche/packsoudc/commit/2641600a15a56089a06d737daa72af77da188de0)，与该提测提交的差异仅在文档和证据。沿用目录结论，仅重跑包含新增方法的界面套件。

- 沿用上述引擎，执行 `bash tools/test.sh --focus /test_p07_pantheon_play_flow.gd`。91 项断言通过（原 82 项加 9 项），退出 0，无脚本错误、无脚本判定的非预期错误。收尾有 2 个 CanvasItem RID、21955 个 ObjectDB 实例和 5132 个资源残留，沿用 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md) 的退出诊断。
- `frame_practice_then_depart` 使用隔离档，预置日神资格与候选开关。在同一游戏对象演练日神、狩猎各一战，打开无信者练习再退出。账号日神发现、偏好、无信者标志未被演练写入。随后通过 `Formal.depart` 走出发页选神，种子 38。实际奉日神，借明线索为 0，无预约、发现、接受或提前提议。
- **A1 主路径可交接。** 不覆盖自然解锁、开局背包与资金逐项差分、狩猎拜访或本趟结算。一线简报自报全量退出 1，涉及独占窗口与 bake 警告，基线归因未独立核实，不计入主线通过项。未重复跑全量。

## 缺口与环境

- [QA-Faithless-Scout](../../collaboration/qa/未解决区/QA-Faithless-Scout.md) 已登记估算缺口。本次发现同趟断言依赖旧偏差，故断言全绿不代表估时正确。未复测 #1552。
- [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md) 接续选中态和退出诊断。目录测试退出有资源残留，图形工具退出有渲染与资源日志，未证明正式游戏中持续增长。
- 初次裁剪导出漏掉 `docs/gods.xlsx`、`docs/techs.xlsx`，继而缺 `docs/techs.md`，内容校验退出 1。补齐各自原提交的三份文件后重新运行，以上仅统计最后一轮。没有重生成配置或改开发代码。
- 本轮不含全量回归、修复复测、小中字号、真人体验和实机。全量与复测由检验线负责。下一步一线回狩猎分标，二线交接组合后继续蛮神。
