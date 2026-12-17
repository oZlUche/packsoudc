# QA-Enemy-Preview-UID · ten-first r1 修复简报（fix-05）

2026-12-17 · [原单 #ten-first](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/未解决区/QA-Enemy-Preview-UID.md#ten-first) · [检验报告](https://github.com/oZlUche/packsoudc/blob/main/docs/reports/testing/2026-12-17-qa-ten-join.md) · [认领记录](../qa/工作中/fix-05/QA-Enemy-Preview-UID-ten-first-r1.md) · 分支 `fix/QA-Enemy-Preview-UID-ten-first-r1` → PR 目标 `collab/p07-l1-18-andreus-ten-r1`（勿合并）

## 1. 原因

`P07AndreusTen.foe_first`（探头选档与战前侦察行的首击预演）调 `EnemyKit.spec_of` → `board_of` → `ItemInstance.create`。L1-18 目标分支还没有 #1693 的只读预览入口，所以每次预演都按敌人件数占正式编号。#1699 的保存失败重建会再调一次，所以每次重建也多占。

## 2. 修法

- 摘入 #1693 共用入口 `420ae7f4a`（cherry-pick 成 `e179ddfc4`；三个共用文件在 `86f7f1ef0` 与本基线之间无差异，干净套上，含原用例 `test_qa_enemy_preview_uid`）。
- `foe_first` 改 `EnemyKit.spec_of(..., true)`。首击时刻算法、洞察推迟、真实开战都不变（编译按 uid 升序收件，预览编号保持同一相对顺序）。
- 代码 `d71271d2e`。#1699 合进 L1-18 后，其重建路径也走 `foe_first`，随之不再占号，不需改 #1699。

## 3. 自测

| 命令（Godot 4.7.1，HOME/TMPDIR=/tmp/gten） | 结果 |
|---|---|
| `bash tools/test.sh --related test_p07_andreus_ten test_qa_enemy_preview_uid`（修后） | 703 项 / 4 套件通过，退出 0 |
| 同上，只还原 `foe_first` 一行（修前） | 185 项中 3 项失败：预演 5 次 21 → 51；探头选 1、3、2 中英各 33 → 48（每档 5 个，与检验线 40 → 55 一致） |
| `bash tools/test.sh --full` | 68655 项 / 500 套件全部通过，0 SCRIPT ERROR；退出 1 来自两项基线：警告门 3 条（`tools/field_kit/bake.gd`）与 5 条 `test_p07_earth_trial_ui` 的窗口独占 ERROR，后者在基线 `534e8544e` 单独跑同样 5 条 |

新增断言：`tests/run/test_p07_andreus_ten.gd` 预演 5 次正式下一号不变，且预演首击仍等于真打敌方首次出手（原断言保留）；`tests/ui/test_p07_andreus_ten_flow.gd` 探头选 1、3、2 后正式下一号不变（中英）。

## 4. 未覆盖与交接

- 未在本分支重放 #1699 的写失败重建；该路径与选档同走 `foe_first`，合流后由检验线按原单核回滚恢复。
- 战前准备屏临时盘（同单 P2）在 main 另交 r2。
- 接收人：检验线复测；fix-01（#1699 依赖本修复）。
