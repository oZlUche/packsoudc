# QA-Trial-Viewport · MOD-02 无头送键 · r1 · fix-02 认领

- 原单：[QA-Trial-Viewport](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Trial-Viewport.md)「T27 复测、MOD-02 双入口及共用辅助接取」中 MOD-02 项（界面第 58 行 8 条、tools/p07/p07_bag_plan.gd 第 208 行 4 条）；分支与修复 PR 待认领，main 核对时无人认领。按原单「不等待共用文件」，与共用辅助分开交
- 分项：MOD-02 无头送键，r1
- 线程：fix-02（修复验收返修(二)）· 会话 2daab412 · 认领 2026-12-17T12:57Z
- 基线：collab/mod-02-bag-plan-r1 实际头 e5b4731a2fd3b4c4a2243153c9899241445063f8（#1787）→ 唯一分支 fix/QA-Trial-Viewport-MOD02-r1 → 草稿 PR 目标 collab/mod-02-bag-plan-r1
- 写入范围：tests/ui/test_p07_bag_plan.gd、tools/p07/p07_bag_plan.gd、本目录记录与专属证据（局部等价实现，按 推进/验证方式.md#window-input）
- 下次交接点：送键前尺寸有效、变换可逆，8 条与 4 条 det == 0 归零，真实按键与焦点保留
