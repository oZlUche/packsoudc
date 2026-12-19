# 2026-12-15 · QA-Window-State（修复线）

基线：`collab/p06-4b-window-r1` @ `f0d52305c`（模块 `cd516c654`）。修复分支 `fix/QA-Window-State`，PR 指回该分支。

- 原因：`P06RecoveryWindow._state_ok` 对终态只查了「不挂运行」，漏了两种矛盾：已过期却余次 > 0（只有最后一次机会离章才过期），已取回 / 已过期却一次没扣（取回、过期都得先经过激活，激活必扣）。矛盾记录被当成合法终态，返回 closed 和快照。
- 改法：终态要求 `charged_runs` 非空；`expired` 还要求 `remaining == 0`；`recovered` 余次不限（提前取回合法）。不合规 → invalid、next=null、charged=false，输入不变。`charged_runs` 顺序不查。
- 测试：`tests/run/test_p06_recovery_window.gd` 新用例 `run_closed_contradictions` —— 三种矛盾记录 × 四种事件全 invalid；最后一次 active（余次 0）能取回；合法 recovered / expired / 余次未用完的 recovered 重放都 closed。套件 823 项通过。
- 旧代码对照：24 项不过，[证据](evidence/2026-12-15-qa-window-state/mutation_cd516c654.txt)。
- 命令：`godot --headless --path . --script res://tests/run_tests.gd -- test_p06_recovery_window`（EXIT 0）；`bash tools/warnings.sh` 共 3 条，全是旧有 bake.gd（#1364），新增 0。
- 未跑全量：改动只在纯规则模块和它的专属测试里，模块没有其他调用方（主线接线未落地）。待统一验证：正式局生成路径。
