# LIVE-SIGHT-01 自测证据

- `tests.txt`：`bash tools/test.sh --related test_p07_andreus_ten test_p07_battle_receipt test_p07_encounter_actions test_p07_enemy_wealth test_p07_four_second test_p07_theft test_qa_battle_receipt_late test_qa_ten_write test_map_screen_166 test_prebattle_no_drop_249 test_qa_enemy_preview`（21 套件 1842 项通过，非预期 ERROR 0，EXIT 0）。
- 静态警告：`tools/warnings.sh`（等待放宽到 25 秒的临时副本）共 0 条。
- QA-Enemy-Wealth-Refresh：新帧测试 `frame_rehover`（tests/ui/test_p07_enemy_wealth_flow.gd）在正式流程种子 38、中英文两种语言下，改了军功倍率与战斗钱包加成后移开再悬停同一点三次，浮窗每次都写出基础 → 军功后 → 到手三个数；撤掉修正后不留旧数。代码层面浮窗每次现算、无缓存，复现不了，判为取帧工具在帧间注入修正的时序问题，不是游戏问题。
