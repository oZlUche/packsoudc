# QA-Brute-Delay · L1-11 接枝选牌回调 · 证据

- `before_after.txt`：修复前英文中号重放两条 Lambda 报错（重开后、接受后各一）；修复后中/英 × 小/中/大六组都退出 0、0 报错、6 张图齐。
- `mutate.py` + `mutations.txt`：回到匿名函数、去掉一次性两个变异都被 `tests/ui/test_qa_brute_l110_pick.gd` 抓到。
- `warnings.txt`：只剩基线 3 条 bake.gd。
- 截图：`en_medium_3_reopen.jpg`（同一时机重开）、`zh_large_4_accepted.jpg`（接受后的选牌）。

命令：`PACKSDC_TEXT_SIZE=<size> xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_nature_graft_run_shot.gd -- <outdir> <zh|en>`
