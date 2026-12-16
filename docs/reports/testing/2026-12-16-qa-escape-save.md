# L1-16 脱身失败保存与回执复核

[#1655](https://github.com/oZlUche/packsoudc/pull/1655) 13ddbb775，截图头 520a09f8d。按[移交](../../collaboration/qa/未解决区/QA-Action-Ledger.md#escape-13dd)验证。**脱身写入失败时错误显示成功，随后重交不落盘。** 限候选开关，优先修复。未见实际坏档、重复付费或重抽。

## 步骤与证据

Godot 4.7.1.stable.official.a13da4feb，隔离开发副本和各自 HOME，导入退出 0。[探针与日志](evidence/2026-12-16-qa-escape-save/)下载后去掉 .txt，escape、resume 放 tests/ui，roll 放 tests/run。分别执行 `godot --headless -s res://tests/run_tests.gd -- test_review_<名称>.gd`。

1. 安德烈乌斯种子 38，选点 7 到普通战点 26，战前保存。正常脱身后继续，回地图，停留点 26、余次 3。原确认 esc:1:1 重交返回首次结果。只改 act 为 fight、ver 为 2 或 enc 为 2 仍收到 ok=true、replay=true、stay，应拒绝。后三项为构造提交。
2. 同输入，在隔离档 AtomicFile.tmp_path 建空目录使写失败，走战前页 escape_try。预期留原页、原待战、原次数及原版本，移开占位后重试一次成功。实际先回地图，内存待战已清、版本 2、停留点 26。移开占位再交原请求只回 replay，磁盘仍待战、版本 1。主探针 5/12 失败，退出 1。
3. 直接 RunSave.read 尚未接回技能，裸读次数 0 不能据此定丢次。改用 GameFlow.continue_run，正常与写失败两路均余 3。失败路恢复战前页，重交才真正执行，13 项退出 0。另用布鲁图斯、固定 95% 夹具，首次、直接重试与继续后同输入均掷 84，6 项退出 0。两个对照仅证明恢复和随机稳定，未消除第 2 步缺陷。
4. [#1653](https://github.com/oZlUche/packsoudc/pull/1653) 7cc5550f6 相对 86cb8df16 更新原池、结算及已知无货。隔离副本取 core、tests、ui 增量运行[原脚本](evidence/2026-12-16-qa-hand-page/pool.gd.txt)，工具变化未使用。读回前后同号换手仍两处错误回放，退出 1。旧脚本基石夹具仍为空，实物覆盖沿用[此前独立样本](2026-12-16-qa-hand-page.md)，本轮仅判手序。

各套件跳过和框架未覆盖 0，无脚本错误。保留退出 ObjectDB、资源和 RID 清理日志。写失败为主动构造，错误成功回执是实际行为。未做真实断电、实机、真人或阶段全量。
