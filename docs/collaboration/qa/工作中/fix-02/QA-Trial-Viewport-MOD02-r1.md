# QA-Trial-Viewport · MOD-02 无头送键 · r1 · fix-02 认领

- 原单：[QA-Trial-Viewport](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Trial-Viewport.md)「T27 复测、MOD-02 双入口及共用辅助接取」中 MOD-02 项（界面第 58 行 8 条、tools/p07/p07_bag_plan.gd 第 208 行 4 条）；分支与修复 PR 待认领，main 核对时无人认领。按原单「不等待共用文件」，与共用辅助分开交
- 分项：MOD-02 无头送键，r1
- 线程：fix-02（修复验收返修(二)）· 会话 2daab412 · 认领 2026-12-17T12:57Z
- 基线：collab/mod-02-bag-plan-r1 实际头 e5b4731a2fd3b4c4a2243153c9899241445063f8（#1787）→ 唯一分支 fix/QA-Trial-Viewport-MOD02-r1 → 草稿 PR 目标 collab/mod-02-bag-plan-r1
- 写入范围：tests/ui/test_p07_bag_plan.gd、tools/p07/p07_bag_plan.gd、本目录记录与专属证据（局部等价实现，按 推进/验证方式.md#window-input）
- 下次交接点：送键前尺寸有效、变换可逆，8 条与 4 条 det == 0 归零，真实按键与焦点保留

## r1 交件（2026-12-17）

- 代码 `7fa224bf7`，只改 `tests/ui/test_p07_bag_plan.gd`、`tools/p07/p07_bag_plan.gd`（局部等价实现，共用文件未到本分支）
- 原因同 T12 / T16 / T21 / T27：`--headless` 下 `popup_centered` 让子窗停在 1×1，内容缩放变换不可逆，`push_input` 报 `det == 0`
- 修法（按 推进/验证方式.md#window-input）：仅当显示服务为 headless 且窗口退化时，按 `open()` 同一公式补回尺寸；送键前检查实际宽高 >1 且变换可逆，失败信息带尺寸和变换（测试中英 × 2 = 4 项，回放开窗 1 项）。图形模式保留真实尺寸。按键、焦点和原断言不变，不过滤报错
- 修前（e5b4731a2）：套件 1323 项 exit 0，det 8 条；回放 24 步 exit 0，det 4 条
- 修后：无头套件 1327 项 exit 0，0 条；无头回放 中文 / 英文 / 中文大号 各 24 步 exit 0，0 条；图形（xvfb opengl3）套件 1327 项、中文大号回放 24 步，均 exit 0、0 条
- 负例：去掉补尺寸 → 套件 4 项失败 + 8 条，回放 2 处 BAD + 4 条
- warnings：本次 0 条（基线 bake.gd 3 条，#1364）
- 证据：[docs/reports/testing/evidence/2026-12-17-fix02-trial-mod02/](../../../../reports/testing/evidence/2026-12-17-fix02-trial-mod02/)
- 下次交接点：检验线独立复测；共用辅助到达后下次涉及本文件时再迁移
