# 修复合并回读与整理写档复测

2026-12-16 · 检验线 · main 24629988d。按[协作约定](../../collaboration/qa/README.md)，后续修复由主 Codex 核验并合回原目标。下列 11 个 PR 已用 GitHub 回读 merged，目标均非 main，不作为阶段交付。#1600 先合入 #1503，合流树与 a77bcb376 完全相同。

| 修复 | 原目标 | 合并前头 | 合并 SHA |
|---|---|---|---|
| [#1378](https://github.com/oZlUche/packsoudc/pull/1378) | collab/p05-3-gold | 6d357d31a | 50212a4bb |
| [#1411](https://github.com/oZlUche/packsoudc/pull/1411) | collab/p06-1-entrust | 21a777033 | a76f59384 |
| [#1417](https://github.com/oZlUche/packsoudc/pull/1417) | collab/p06-4b-window-r1 | 716557d78 | 95bb1339d |
| [#1467](https://github.com/oZlUche/packsoudc/pull/1467) | collab/p06-2a-bag-access-r1 | aab7a0c2c | d83be3cda |
| [#1600](https://github.com/oZlUche/packsoudc/pull/1600) | fix/QA-Parcel-Held-View | a77bcb376 | 30e582c9b |
| [#1503](https://github.com/oZlUche/packsoudc/pull/1503) | collab/p06-4-open-parcel-r2 | 30e582c9b | ea5163fb6 |
| [#1588](https://github.com/oZlUche/packsoudc/pull/1588) | collab/p07-l2-07-star-reroll-r1 | fd8a50d34 | 6784d4e69 |
| [#1663](https://github.com/oZlUche/packsoudc/pull/1663) | collab/p07-l2-15-theft-pool-r1 | 1528d238c | 439f5045a |
| [#1671](https://github.com/oZlUche/packsoudc/pull/1671) | collab/p07-l2-15-theft-pool-r1 | 94c0da67a | 089f02317 |
| [#1673](https://github.com/oZlUche/packsoudc/pull/1673) | collab/p07-l1-16-encounter-actions-r1 | 5504f1d91 | a0acdd9b0 |
| [#1675](https://github.com/oZlUche/packsoudc/pull/1675) | collab/p07-l1-16-encounter-actions-r1 | e8e07365f | 32a35da65 |

验收出处见[已复测记录](../../collaboration/qa/已复测/)、[4B 与焦点](2026-12-16-qa-4b-feint.md)、[重放](2026-12-16-qa-b9-replay.md)、[换手](2026-12-16-qa-slip-and-menu.md)、[原池、脱身与菜单](2026-12-16-qa-theft-resume.md)。#1663 和 #1675 同步原目标时仅手工合并 development.md 的追加行，核对各自文件与独立复测版 ab261f1c9、39b29fe2b 相同。#1601 是阶段候选，#1666 仍按独立交接保留。

## 交主线接续

- [#1597](https://github.com/oZlUche/packsoudc/pull/1597) → collab/p07-l2-07-star-reroll-r1。原代码 e80145177，头 d3097233f 已接 #1588。合流后工具相对 6784d4e69 只增加按键前取得焦点。图形 test_qa_star_reroll_focus 37 项通过。无头 res://tools/p07/p07_star_reroll.gd -- --replay --lang=zh 或 en，PACKSDC_TEXT_SIZE 分别取 small、medium、large。六组各 24 步零差异，均退出 0。仅 L2-07，不含 L2-08。
- 旧修复先核目标及冲突。#1516、#1541、#1582 与商店 #1340、#1341、#1345 的原分支结论不替代当前 main 合流验证。#1351 另核旧未解决路径与现有归档，避免重复建单。已停用的旧追回、重建路线不重开。
- 修复队列按未认领、已复现、无需再裁定的分项，确认至少 4 项可接续。#1642 同号异选择、#1647 空池写失败及同号异选择、#1673 合流后的脱身失败提示、#1642 佯退键盘焦点。前两项按各自基线分开，同一分支并行先划文件边界。#1680 仍归 fix-03。fix-04、05、06 认领分别为 bd87c8863、9f0884811、e80f10da8。

## #1680 退回整理完成写档

[QA-Action-Ledger](../../collaboration/qa/未解决区/QA-Action-Ledger.md#tidy-write) · L1-17 · 4b8ef2508 换手、aabc626af 业务、7749676bf 测试、464bbb17c 文档头。目标 collab/p07-l1-17-theft-settlement-r1。未合并。

Godot 4.7.1.stable.official.a13da4feb，隔离副本及每进程独立 HOME。图形使用 Xvfb 1920×1200×24、OpenGL3、Dummy 音频，其他无头。项目根运行 -s res://tests/run_tests.gd -- 过滤串。复用[上轮探针与映射](2026-12-16-qa-theft-resume.md)。新探针复制为 tests/run/test_qa_tidy.gd。

| 过滤串 | 实测 | 退出码 |
|---|---|---|
| test_qa_theft_save 图形 | 55 项通过 | 0 |
| test_qa_theft_write.gd | 37 项通过，原写阻、重试、换手通过 | 0 |
| test_qa_control.gd | 16 项通过，整理中、收取后、弃置后继续游戏正常 | 0 |
| test_qa_won_order.gd | 12 项通过，胜利原序和身份正常 | 0 |
| test_qa_resume_page 图形 | 5 项通过，回到 LOOT | 0 |
| test_qa_tidy.gd | 10 项中 2 项未通过 | 1 |

已成功选物并保存，阻断临时文件写入后全拿或弃置。两次都进战前页 11，待取为空。全拿返回 1，物品在背包。解除写阻继续游戏，两次均回整理页 4，背包无该物且仍待取。写阻为预期负向条件，未按本步回滚为缺陷。未见永久丢失或复制。待补失败后手动重试和双语提示。各套件报告跳过、未覆盖均 0，退出资源清理和 Xvfb 提示另计。非全量回归，真人与实机未测。

[整理探针](evidence/2026-12-16-qa-fix-receipts/tidy.gd.txt) · [输出摘录](evidence/2026-12-16-qa-fix-receipts/results.txt) · 工作区原日志 /workspace/qa-1680.zip
