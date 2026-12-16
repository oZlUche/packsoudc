# 12 月 16 日 · 偷取存读与四项分支复测

main c57b40894，接 [#1670](2026-12-16-qa-slip-and-menu.md)。本轮主干增量为 #1672、#1676 的交接资料，已复测区无新增合流记录。P05-7 #1601 仍待正式交付。仅做候选定向测试，不放行阶段。

## QA-Action-Ledger · [#1669](https://github.com/oZlUche/packsoudc/pull/1669) 64e7d0f2f

1859e47f1 仅追加截图。以下限 L1-17 A2，优先返修。普通固定战点，现有测试夹具进入战前，分别在首手、仅金条和小包的空池、选物前确认成功保存。用空目录占住测试档临时写入路径。预期返回写失败且不改变原状态，移开目录后同请求可完成一次。每组分别做直接读回和解除写阻原样重试后读回。

| 操作 | 写失败后 | 直接继续 | 解除写阻再试 |
|---|---|---|---|
| 首手 | 报命中，3 次变 2，有候选 | 3 次，无候选 | 回放并补写，读回 2 次及原候选 |
| 查空 | 返回 empty，记为空池，无扣次 | 未知 | stale，读回仍未知 |
| 选物 | 返回实例，进入整理 | 回待选 | 返回空，读回仍待选 |

同号只把手序改为 2，GameFlow 仍成功回放第一手。独立池在原态、读回也均错误接受。需接入 #1663 的换手判断。建议将池、行动次数、待取物和回执一起提交，写失败恢复原状，避免提前切页。

### 无写阻的恢复问题

1. 图形种子 38，出生点 7，走到普通战点 26，点偷取与第一件，进入整理页。显式保存成功后继续游戏，待整理身份仍在，pending_loot 有 1 件，但实际显示 prebattle_screen.gd（11），期望 LOOT（4）。
2. 无头用原始掉落分别全拿、弃置，再直接继续游戏。恢复到此前的待取状态，收取样本背包失去刚收的物品。对照组在全拿或弃置后额外保存，读回正常，胜利不再发该编号。建议在整理未结束时优先恢复整理页，结束时补存并处理失败。未验证正常退出菜单是否另行保存。
3. ordered 与 trace 直接在旧档恢复后调用胜利结算，看到同号物品。control 证实旧物仍在待整理区，直接结算混入旧物。**不能据此判定复制或永久丢失**。候选期和整理期读回后先完成整理，按实际遍历顺序比较编号、位置、朝向、状态均通过。

## 本轮可接入范围

| 分支与代码 | 独立结果 | 边界 |
|---|---|---|
| [#1671](https://github.com/oZlUche/packsoudc/pull/1671) e35933e4c，头 94c0da67a | 14、12、11 取 11 后仍为 14、12。混批 A#11、B#11 暂停拒取，胜利各一份。原态和读回均通过 | #1669 池文件一致。#1653 未合流 |
| [#1673](https://github.com/oZlUche/packsoudc/pull/1673) aaf806e5a，头 5504f1d91 | 免费、付费、概率脱身分支通过。溜走写失败返回 save_failed，留战前剩 2，重试一次剩 1，读回一致。异动作、版本、遭遇均 stale | 未覆盖 #1669 偷取写档。写失败反馈文案待主线裁定 |
| [#1675](https://github.com/oZlUche/packsoudc/pull/1675) 63747c44f，头 39b29fe2b | 中英双语大字号收纳、中字号分列、菜单展开通过。大字号取帧逻辑 1600×1250，有效宽 1280 | QA-Action-Menu 分支归档，未合流 |
| [#1661](https://github.com/oZlUche/packsoudc/pull/1661) 6791eccb3，头 a1dcebc7d | 十牌求饶第 35 步报价 100、估价 70 抵 105，钱包 30 不变，余量 1。余量 0 也不耗。估价 40 抵 60，讨价省 40 耗 1。报价 30、估价 18 补 3、17 补 5。同价取首件，足额后撤回不自动重开，余额不足不扣，重放不重复付 | #1674 62361941e 算式文件相同。仅演练，未验一线正式支付及存读。旧版快速档退出 1 不作为本版结论 |

## 复现与真实退出码

Godot 4.7.1.stable.official.a13da4feb，Linux 隔离副本、每进程独立 HOME。图形 Xvfb 1920×1200×24、OpenGL3 llvmpipe、Dummy 音频。套件参数 `-s res://tests/run_tests.gd -- <过滤串>`，其余为无头。所有套件报告跳过与未覆盖均 0，未覆盖的业务范围见上表。导入均退出 0。

| PR | 过滤串或探针 | 断言或观察 | 退出码 |
|---|---|---|---|
| #1669 | /test_p07_theft_settlement.gd 两进程、图形 /test_p07_theft_settlement_flow | 各 54、图形 20 通过 | 0、0、0 |
| #1669 | check、hand | 37 项失败 9，10 组失败 2 | 1、1 |
| #1669 | ordered、trace、control、图形 page | 分别失败 1/12、5/10、3/14、1/5，前两组受未整理旧物影响 | 均 1 |
| #1671 | /test_p07_theft_pool.gd、win | 57 项及原 4 组通过 | 均 0 |
| #1673 | 图形 test_qa_escape_save、test_qa_slip.gd | 48、13 项通过 | 均 0 |
| #1675 | 图形 /test_p07_encounter_actions、p07_encounter_actions_shot.gd | 207 项通过，large 中英 narrow 各 6 帧 | 均 0 |
| #1661 | 图形 test_p07_escape_odds、ransom、tray、p07_escape_odds.gd | 1331 项通过，计算及改盘通过，--a2 和 --replay 中英各 36 步回放无差异 | 均 0 |

[证据摘录](evidence/2026-12-16-qa-theft-resume/results.txt)及[本轮探针](evidence/2026-12-16-qa-theft-resume/)。去掉 .txt，check、ordered、trace、control 放 tests/run，page 放 tests/ui，依次命名 test_qa_theft_write、test_qa_won_order、test_qa_trace、test_qa_control、test_qa_resume_page，保留 .gd 后缀并按文件名过滤。ransom、tray 用 -s 直接执行。hand、win、slip 复用[上轮探针](evidence/2026-12-16-qa-slip-and-menu/)。截图及完整日志在工作区 /workspace/qa-c57b40894.zip。

QA-Earth-Preview 沿原项记录退出清理。A1 的 38 项为 27779 对象、4829 资源，A2 的 54 项两次均为 44151、4829。套件扩充，无法据此推断局内增长。Xvfb 同步提示及退出 RID、纹理、ObjectDB 日志另计。写阻为预期负向条件，业务状态未回滚为缺陷。真人体验、实机未测。
