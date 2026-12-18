# QA-Entrust-Coverage · MOD-276 A11 到站揭示敌情 · r1 · fix-02 认领

- 原单：[QA-Entrust-Coverage#decision-276](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/qa/%E6%9C%AA%E8%A7%A3%E5%86%B3%E5%8C%BA/QA-Entrust-Coverage.md)「MOD-276 · 主线确认到站揭示」，复现 [#2238](https://github.com/oZlUche/packsoudc/pull/2238)（#qa-intel-276）。12-18 17:56 UTC 经修复区调度由 fix-02 接手；认领时远端无该修复分支、无在途修复 PR。如检验线另有安排，本分支停在认领提交交回
- 分项：P2 A11 敌情只在悬停后记入已见，r1
- 线程：fix-02（修复验收返修(二)）· 会话 3b7e1d42 · 认领 2026-12-18T18:05Z
- 基线：#1838 c986f411a8bd9e5204ff26a802deb6fc55b8dfbd → 唯一分支 fix/QA-Entrust-Coverage-mod276-intel-r1 → 草稿 PR 目标 collab/mod-10-settle-r1；不叠加 #2200
- 写入范围：core/run/run_state.gd 的 A11 揭示（落位时写、查询只读、存读）与 A11 测试、证据、本目录记录
- 下次交接点：实际落位（出生、走到、传送、挂起后接着进）按原距离与侦察取整记入已见；挂起未进、取消抵达不揭示；intel_visible 只读；旧档读回补当前落位

## r1 交件（2026-12-18）

- 代码 `74de9afc2`，只改 `core/run/run_state.gd`，新增 `tests/run/test_qa_intel_276.gd`（+ uid）
- 原因：`intel_visible` 被浮窗或预览查询时才调 `_reveal_intel`，按「当前位置变了」补记一圈。到站后没查询就离开，这一圈就漏了；查询过就记住。同路线结果取决于是否悬停（#2238 四组）
- 修法：
  - 出生站定（`pick_spawn`）和进点（`MapTravel.moved`，走到、传送、挂起后接着进都走这里）时，按落位点记一圈，距离与侦察取整不变
  - 挂起未进（`is_holding`）、取消抵达不揭示
  - `intel_visible` 只读
  - 存档新增 `intel_at`；`install_modules` 末尾若 `intel_at` 与脚下不符（旧档、旧代码到站未查询就存），按脚下补一次。开局未站上出生点不动
- 用例（108 项）：
  - run_route：复测四组，种子 7，3→2→3→2，不悬停、先远、先近、到 3 立即存读。每次落位后一圈齐全；全图查询集合与 `_intel_at` 不变；回到 2 及续玩记得 16，47 未知，浮窗文本对应；四组终集合相同
  - run_spawn：首次落位，有、无望远镜各一组。站上前查询不揭示；出生集合等于出生点一圈；再落 2 为两圈之并
  - run_held：挂起未进、存读后仍挂起不揭示；接着进才揭示并存读保留；取消后退回不揭示，存读一致。挂起用替身闸门模拟「猎手进点前追上」
  - run_legacy：去掉 `intel_at` 并删掉 3 这一圈的旧档，读回装好后补齐 16，47 仍未知；重开一局从空开始，只记出生点一圈
  - run_plain：普通难度全可见、不记
- 命令：`godot --headless -s res://tests/run_tests.gd -- test_qa_intel_276 test_difficulty_a11_360`
- 修前：新用例跑 c986f411a 原代码，108 项中 27 项失败，exit 1（复现）
- 修后：121 项 exit 0
- 邻近：`test_qa_intel_276 test_difficulty test_map_travel test_game_flow test_hunter test_hunters test_run_state test_map_screen_166 test_mod_10 test_save` 共 2644 项 0 失败（未覆盖 1 项 = 过滤词 test_node_tooltip 未命中套件）
- 快速层 `tools/test.sh`：62585 项 / 459 套件通过，SCRIPT ERROR 0，EXIT 0
- warnings：0 条
- 负例：5 个变异 4 个被抓，1 个为等价变异，见 mutations.txt
- 未覆盖：
  - 真实猎手拦截路线（挂起由替身闸门模拟）
  - 侦察取整的非整数值（代码未改）
  - 地图界面悬停实测、实机图形、真人
  - #2200 未叠加
- 证据：[docs/reports/testing/evidence/2026-12-18-fix02-mod276-intel/](../../../../reports/testing/evidence/2026-12-18-fix02-mod276-intel/)
- 下次交接点：检验线独立复测原四组及补充场景
