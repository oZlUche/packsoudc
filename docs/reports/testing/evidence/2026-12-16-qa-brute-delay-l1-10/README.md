# QA-Brute-Delay · L1-10 选牌回调与英文取帧 · 证据

- `before_after.txt`：英文中号重放，修复前（两条 Lambda 报错，「生效」停在第 1 行）与修复后（0 报错，第 41 行整行）。
- `six.txt`：中/英 × 小/中/大六组重放，每组退出码、Lambda 报错数、三处取帧的行。
- `mutate.py` + `mutations.txt`：4 个变异全部抓到。
- `warnings.txt`：静态警告，只剩基线 3 条 bake.gd。
- 截图：`en_medium_3_reopen.jpg`（同一时机重开不再附）、`en_medium_6_enter.jpg`、`zh_large_6_enter.jpg`（暂存生效那一行）。

命令：`PACKSDC_TEXT_SIZE=<size> xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_brute_delay_run_shot.gd -- <outdir> <zh|en>`
