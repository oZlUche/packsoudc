# QA-Nature-Graft · L1-11 英文用词 · 证据

- `six.txt`：中/英 × 小/中/大六组截图重放，退出码、张数、日志里 Renewal 次数（都是 0）和两条接枝战记原文。
- `mutate.py` + `mutations.txt`：放回旧英文（整文件、预览、没有对象）、加回 stacks、去掉 Rebirth，5 个变异都被 `test_p07_nature_graft_run` 抓到。
- `legend_before.png` / `legend_after.png`：英文大号选牌帧左侧图例标题，修复前工具出发后才切语言 →「图例」；修复后 →「Legend」。
- 截图：`en_large_1_battle.jpg`（战记）、`en_large_2_offer.jpg`（上次线索、试用说明、预览）、`en_small_5_graft.jpg`（接枝那一行）。
- `warnings.txt`：只剩基线 3 条 bake.gd。

命令：`PACKSDC_TEXT_SIZE=<size> xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_nature_graft_run_shot.gd -- <outdir> <zh|en>`
