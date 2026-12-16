# P07 · 偷取结算、十牌选择和闪避事件

2026-12-16 · 主线定向检查。两份独立候选，未合流。下表各行仅说明对应代码的实测范围。

| 候选 | 版本 | 主线判断 |
|---|---|---|
| [L1-17 #1669](https://github.com/oZlUche/packsoudc/pull/1669) | [fb06fdf35](https://github.com/oZlUche/packsoudc/commit/fb06fdf35dc597d3f4519dbfa8ffb02f71bcb9af) | 首手取物与胜利扣除样本通过，继续 A2。原序及异常写档另核 |
| [L2-17 #1674](https://github.com/oZlUche/packsoudc/pull/1674) | [8d260edc9](https://github.com/oZlUche/packsoudc/commit/8d260edc9a759a5d237f3489eae0d3d3a5a8ecd8) | 含 A1 `81b9f20a5` 和 A2 闪避事件增量。五个正常位与隔离计算可供一线接入，尚无完整实战结论 |

## 复现与结果

Linux，Godot `4.7.1.stable.official.a13da4feb`。各自从上述 SHA 导出 project.godot、assets、data、ui、core、tools、tests。每条命令独立 HOME、XDG 数据、配置和缓存目录，360 秒超时。两份先各跑 `godot --path . --headless --editor --import`，均退出 0。其余命令在对应项目根下执行，前缀为 `godot --path . --headless --script`。

| 版本 | 脚本与参数 | 实测 | 退出码 |
|---|---|---|---|
| L1-17 | `res://tests/run_tests.gd -- /run/test_p07_theft_settlement` | 1 套件 38 断言通过，跳过 0 | 0，退出有清理日志 |
| L2-17 | `res://tools/p07/p07_andreus_combos.gd -- --table` | 输出十牌、五位、偷袭、首动、脱身与抵价示例。工具自检随机流、物品编号与 user:// 不变 | 0 |
| L2-17 | `res://tests/run_tests.gd -- /run/test_p07_andreus_combos` | 2 套件 60 + 49 断言通过，跳过 0 | 0 |

### 一线 · 同敌只从原批次扣一次

- [定向场景](https://github.com/oZlUche/packsoudc/blob/fb06fdf35dc597d3f4519dbfa8ffb02f71bcb9af/tests/run/test_p07_theft_settlement.gd)从同种子普通固定战点起步，指定含两件同名物的掉落。分别跑未偷、只看、偷中取一件再胜利。实际调用 GameFlow 偷取与选物，首手机会 3 → 2，同一确认重按没有再扣。整理返回时下一手 70%。按所取实例核余物，读回快照一致，再结算比原批次少且仅少该件。
- 只有保护物时首次查空免费，随后显示已知空。零次与过期页均未锁池，精英点无此入口，关闭候选的存档不多写该键。这些是预期拒绝。
- 测试直接进胜利结算，比较排序后的物品签名，不能证明自然掉落、完整战斗、发物顺序或混批身份。核对导入差异，原池文件与 [#1671](https://github.com/oZlUche/packsoudc/pull/1671) 相同，手序文件尚缺 [#1663](https://github.com/oZlUche/packsoudc/pull/1663) 的同号换手检查。写档失败只见静态风险，见 [QA-Action-Ledger](../../collaboration/qa/未解决区/QA-Action-Ledger.md#settlement-17)。
- 断言结束时 ObjectDB 27779、仍占用资源 4829，见 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md#theft-exit)。不能据一次退出判定局内持续增长。

### 二线 · 选牌、首动与闪避分开核

- [组合套件](https://github.com/oZlUche/packsoudc/blob/8d260edc9a759a5d237f3489eae0d3d3a5a8ecd8/tests/run/test_p07_andreus_combos.gd)与表格列出 01P1～01P5、01S1～01S5。3 级拒绝，6 级选暗记不能再选，12 级略过无法回补，18 级通用，24 级拒缺系统与整趟无机会后仍能选探头，30 级选眼力。临时没次数不禁选。这里演示了三个专属的实际选择，目录十张不等于十张都在实战使用。
- 200 生命两记，普通偷袭剩 120，换抢先一步剩 140。两记加探头 3 合计五层，敌方首动 1.2 → 3.2 秒，己方样例 2.4 → 0.9 秒。
- [闪避套件](https://github.com/oZlUche/packsoudc/blob/8d260edc9a759a5d237f3489eae0d3d3a5a8ecd8/tests/run/test_p07_andreus_combos_dodge.gd)用独立事件区分连续段与新出手。躲藏 20% 搭 5 层，连续成功按 45%、30%、25%、20% 判定。先手十击额外合计 165。无实战时钟或真实敌方出手接线结论。

## 引用与下一步

[L2-16 简报](https://github.com/oZlUche/packsoudc/blob/a1dcebc7da531d077a23bce56948cf34a92557a1/docs/collaboration/推进/工作中/claude-2/P07-L2-16.md)及[回放表](https://github.com/oZlUche/packsoudc/blob/a1dcebc7da531d077a23bce56948cf34a92557a1/docs/collaboration/推进/工作中/claude-2/P07-L2-16-evidence/a2-table.md)的抵价修订代码为 `6791eccb3`。本次只核差异和二线表中 100 抵 105 的示例，付款复测交 [QA-Faithless-Choice](../../collaboration/qa/未解决区/QA-Faithless-Choice.md#ransom-6791)。简报的快速档 61968 项、444 套件在旧 `6d9cb6b9d` 上运行，退出 1，不能作为新版全量通过依据。

一线继续真实连续操作、弃置、留点重入及中途存退。二线继续地图可达性、三条组合演练和逐牌使用差集。两线图形与实际接入均待补，本次未跑阶段全量、未做真人体验及实机验证。见[交接决定](../../collaboration/推进/acceptance.md#ten-slots)。
