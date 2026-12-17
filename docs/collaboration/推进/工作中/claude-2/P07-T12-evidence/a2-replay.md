# P07-T12 A2 回放记录

命令（Godot 4.7.1，独立数据目录，可测 `8fa66aa92`）：

```text
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_honor.gd -- --replay --lang=zh
xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_honor.gd -- --replay --lang=en
```

两次都是 `REPLAY OK · 25 steps · 0 mismatches`，退出码 0；xvfb 下没有 `det == 0`（无头 `--headless` 的输入日志归 QA-Trial-Viewport#t12-input，检验线在核）。每步先打印窗里右栏的全部文字（确认后），再逐条核对（`ok` / `BAD`）。音频、ALSA 提示行已去掉，其余原样。

## 中文全程

```text
ALSA lib confmisc.c:855:(parse_card) cannot find card '0'
ALSA lib conf.c:5208:(_snd_config_evaluate) function snd_func_card_inum returned error: No such file or directory
ALSA lib confmisc.c:422:(snd_func_concat) error evaluating strings
ALSA lib conf.c:5208:(_snd_config_evaluate) function snd_func_concat returned error: No such file or directory
ALSA lib confmisc.c:1342:(snd_func_refer) error evaluating name
ALSA lib conf.c:5208:(_snd_config_evaluate) function snd_func_refer returned error: No such file or directory
ALSA lib conf.c:5731:(snd_config_expand) Evaluate error: No such file or directory
ALSA lib pcm.c:2721:(snd_pcm_open_noupdate) Unknown PCM default
STEP 1/25 start
   ok  opens on the gold start; marked as practice; goal folded; nothing confirmed; the phalera on (3,2)
   ok  the board: K3 across (1,1)-(2,1), K4 down (1,2)-(1,3), the phalera M on (3,2)
   ok  the targets by instance and footprint
   ok  the start lights K1, K2, K3 with 5 free; Drill stated apart
   ok  undo and hint off; focus on [Confirm spot]
   ok  main window (1600, 900), seen as (1777.0, 1000.0); the window ([P: (298, 130), S: (1180, 740)]) sits inside what is seen
STEP 2/25 try
   ok  the goal line opens (K3, K4, at least 4 free); nothing changes
STEP 3/25 keys_to_0_2
     [(3, 3), (2, 3), (1, 3), (0, 3), (0, 2)]
   ok  arrow keys walk the pointer and the focus together: (3,3) (2,3) (1,3) (0,3) (0,2)
   ok  pointing only: the phalera stays on (3,2), nothing confirmed
   ok  preview on (0,2): 5 circle cells, 3 cut off, K3 and K4 lit, 4 free
   ok  tints: the pointed cell, both targets blue
STEP 4/25 edge
   ok  left at the edge: the pointer and the focus stay on (0,2)
   ok  Tab leaves the board for [Confirm spot]; the pointer stays
STEP 5/25 confirm_0_2
     达成：军功牌放在 (0,2)，K3、K4 都受益，空格 4。
     指向 (0,2)：军功牌就在这里；圈 5 格（3 格出了盘边或缺格）；亮：K3（目标）、K4（目标）；空格 4
     原样（军功牌在 (3,2)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 8 格，切掉 0 格
     受益：K1（2 格在圈里，算一件）、K2（2 格在圈里，算一件）、K3（目标）
     圈里不受益：S1（不是武器）
     空格 5
     试摆（军功牌在 (0,2)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 5 格，切掉 3 格
     受益：K3（目标）、K4（目标，2 格在圈里，算一件）
     空格 4
     得到：K4
     保留：K3
     失去：K1、K2
     空格：5 → 4
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2)
   ok  done on (0,2): K3 and K4 gain, 4 free
   ok  gained K4, kept K3, lost K1 and K2; 5 → 4
   ok  K4 is two cells in the circle, counted once
   ok  the phalera moved; history (3,2) → (0,2); hint off once done
STEP 6/25 mouse_0_1
   ok  a click points at (0,1) and the keyboard focus follows to the same cell
   ok  preview: K3 and K4 again, 4 free; the confirmed result stays
STEP 7/25 confirm_0_1
     达成：军功牌放在 (0,1)，K3、K4 都受益，空格 4。
     指向 (0,1)：军功牌就在这里；圈 5 格（3 格出了盘边或缺格）；亮：K3（目标）、K4（目标）；空格 4
     原样（军功牌在 (3,2)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 8 格，切掉 0 格
     受益：K1（2 格在圈里，算一件）、K2（2 格在圈里，算一件）、K3（目标）
     圈里不受益：S1（不是武器）
     空格 5
     试摆（军功牌在 (0,1)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 5 格，切掉 3 格
     受益：K3（目标）、K4（目标）
     空格 4
     得到：K4
     保留：K3
     失去：K1、K2
     空格：5 → 4
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2) → (0,1)
   ok  another answer, also done: (0,1)
STEP 8/25 taken
   ok  pointing at K2's cell: can't go there
     (2,2)：不能放在这里：这一格已经有东西。盘面没有变。上一次的结论不再算。
     指向 (2,2)：不能放在这里：这一格已经有东西
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2) → (0,1)
   ok  refused on top with the cell and the reason; the last success no longer stands
   ok  the board unchanged: still (0,1), history kept
STEP 9/25 hint_refused
   ok  hint 1 names the reason
STEP 10/25 undo_1
   ok  undo: back on (0,2); refusal, result and hints gone
STEP 11/25 undo_2
   ok  undo again: the start; nothing left to undo
STEP 12/25 silver
   ok  silver, 7 points, same board; the phalera stays on (3,2)
   ok  silver's start: four neighbours, K1 and K2 only
STEP 13/25 silver_0_2
     还没达成：还少 K3
     指向 (0,2)：军功牌就在这里；圈 3 格（1 格出了盘边或缺格）；亮：K4（目标）；空格 4
     原样（军功牌在 (3,2)）
     军功 7 点 · 银
     加成：伤害 +5%，急速 +5%，耗耐 -5%
     圈 4 格，切掉 0 格
     受益：K1、K2
     圈里不受益：S1（不是武器）
     空格 5
     试摆（军功牌在 (0,2)）
     军功 7 点 · 银
     加成：伤害 +5%，急速 +5%，耗耐 -5%
     圈 3 格，切掉 1 格
     受益：K4（目标）
     空格 4
     得到：K4
     保留：没有
     失去：K1、K2
     空格：5 → 4
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2)
   ok  silver on (0,2): K4 only, K3 sits on a diagonal; not done
   ok  gained K4, kept none, lost K1 and K2; 5 → 4; both columns at 7
STEP 14/25 silver_hint1
   ok  hint 1: still missing K3
STEP 15/25 silver_hint2
     提示 1/2　还少 K3
     提示 2/2　现在是银，圈能到：上下左右
     提示 2/2　金阶（8 点）的圈还能到斜角，可以换到金阶起点再试；军功牌不会替你挪
   ok  hint 2: silver reaches the four neighbours; gold reaches the diagonals; nothing moved; no third level
STEP 16/25 to_gold
   ok  back to gold: the phalera kept on (0,2) with its history; the result cleared
   ok  same cell at 8: K3 and K4 both lit
     (0,2)：不能放在这里：就是现在的位置。盘面没有变。
     这一格现在：K3、K4 都受益，空格 4
     指向 (0,2)：军功牌就在这里；圈 5 格（3 格出了盘边或缺格）；亮：K3（目标）、K4（目标）；空格 4
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2)
   ok  confirming the spot it stands on: refused as the same spot; the line under it judges that spot at gold: done
STEP 17/25 bench
     还没达成：还少 K4
     指向 (0,2)：军功牌就在这里；圈 5 格（3 格出了盘边或缺格）；亮：K3（目标）；空格 4
     原样（军功牌在 (3,2)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 8 格，切掉 0 格
     受益：K1（2 格在圈里，算一件）、K2（2 格在圈里，算一件）、K3（目标）
     圈里不受益：S1（不是武器）
     空格 5
     试摆（军功牌在 (0,2)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 5 格，切掉 3 格
     受益：K3（目标）
     圈里不受益：K4（不参战）
     空格 4
     得到：没有
     保留：K3
     失去：K1、K2
     空格：5 → 4
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2)
   ok  K4 benched: inside the circle but no gain; only K3; not done
STEP 18/25 tight
   ok  3 free cells: a copper ingot on B; fresh start on (3,2)
     还没达成：空格差 2 格
     指向 (0,2)：军功牌就在这里；圈 5 格（3 格出了盘边或缺格）；亮：K3（目标）、K4（目标）；空格 2
     原样（军功牌在 (3,2)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 8 格，切掉 0 格
     受益：K1（2 格在圈里，算一件）、K2（2 格在圈里，算一件）、K3（目标）
     圈里不受益：S1（不是武器）
     空格 3
     试摆（军功牌在 (0,2)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 5 格，切掉 3 格
     受益：K3（目标）、K4（目标，2 格在圈里，算一件）
     空格 2
     得到：K4
     保留：K3
     失去：K1、K2
     空格：3 → 2
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2)
   ok  (0,2): both targets gain but 2 free, 2 short
STEP 19/25 tight_hints
     提示 1/2　空格现在 2，要 4
     提示 2/2　现在是金，圈能到：上下左右、四个斜角
     提示 2/2　军功牌放进包里会占一格包格；放在包外不占
   ok  hints: 2 free of 4; gold reaches four neighbours and diagonals; on a bag the phalera takes a cell
STEP 20/25 tight_2_0
     还没达成：还少 K4、空格差 1 格
     指向 (2,0)：军功牌就在这里；圈 5 格（3 格出了盘边或缺格）；亮：K1、K3（目标）；空格 3
     原样（军功牌在 (3,2)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 8 格，切掉 0 格
     受益：K1（2 格在圈里，算一件）、K2（2 格在圈里，算一件）、K3（目标）
     圈里不受益：S1（不是武器）
     空格 3
     试摆（军功牌在 (2,0)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 5 格，切掉 3 格
     受益：K1、K3（目标，2 格在圈里，算一件）
     空格 3
     得到：没有
     保留：K1、K3
     失去：K2
     空格：3 → 3
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2) → (2,0)
   ok  (2,0) off the bags: 3 free, still 1 short, and K4 out of reach
STEP 21/25 masked
   ok  pointing at the missing cell: can't go there
     (7,2)：不能放在这里：这一格是缺格。盘面没有变。
     指向 (7,2)：不能放在这里：这一格是缺格
   ok  refused: missing cell; no earlier result to drop
STEP 22/25 bronze
     还没达成：铜阶只标位置，没有加成、还少 K3
     指向 (0,2)：军功牌就在这里；圈 3 格（1 格出了盘边或缺格）；亮：K4（目标）；空格 4
     原样（军功牌在 (3,2)）
     军功 0 点 · 铜
     加成：没有（只标位置）
     圈 4 格，切掉 0 格
     只标出位置：K1、K2
     圈里不受益：S1（不是武器）
     空格 5
     试摆（军功牌在 (0,2)）
     军功 0 点 · 铜
     加成：没有（只标位置）
     圈 3 格，切掉 1 格
     只标出位置：K4（目标）
     空格 4
     新标出：K4
     仍标出：没有
     不再标出：K1、K2
     空格：5 → 4
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2)
   ok  bronze marks cells only: no gain, K3 missing
   ok  hint 1: bronze, then K3
STEP 23/25 reset
     (0,2)：不能放在这里：就是现在的位置。盘面没有变。
     这一格现在：K3、K4 都受益，空格 4
     指向 (0,2)：军功牌就在这里；圈 5 格（3 格出了盘边或缺格）；亮：K3（目标）、K4（目标）；空格 4
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,2)
   ok  back to the start: (3,2), no history, nothing confirmed
STEP 24/25 fold
     达成：军功牌放在 (0,1)，K3、K4 都受益，空格 4。
     指向 (0,1)：军功牌就在这里；圈 5 格（3 格出了盘边或缺格）；亮：K3（目标）、K4（目标）；空格 4
     原样（军功牌在 (3,2)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 8 格，切掉 0 格
     受益：K1（2 格在圈里，算一件）、K2（2 格在圈里，算一件）、K3（目标）
     圈里不受益：S1（不是武器）
     空格 5
     试摆（军功牌在 (0,1)）
     军功 8 点 · 金
     加成：伤害 +10%，急速 +10%，耗耐 -10%
     圈 5 格，切掉 3 格
     受益：K3（目标）、K4（目标）
     空格 4
     得到：K4
     保留：K3
     失去：K1、K2
     空格：5 → 4
     操练（常驻，放哪都一样，不算本题受益）：耗耐 -20%、重量 -20%
     确认过的落点：(3,2) → (0,1)
   ok  goal folded: the comparison stays, no verdict, no hints
STEP 25/25 pad_back
   ok  the pad's back closes the trial and gives the opener its focus back
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 25 steps · 0 mismatches
```

## 英文（只列核对行）

```text
STEP 1/25 start
   ok  opens on the gold start; marked as practice; goal folded; nothing confirmed; the phalera on (3,2)
   ok  the board: K3 across (1,1)-(2,1), K4 down (1,2)-(1,3), the phalera M on (3,2)
   ok  the targets by instance and footprint
   ok  the start lights K1, K2, K3 with 5 free; Drill stated apart
   ok  undo and hint off; focus on [Confirm spot]
   ok  main window (1600, 900), seen as (1777.0, 1000.0); the window ([P: (298, 130), S: (1180, 740)]) sits inside what is seen
STEP 2/25 try
   ok  the goal line opens (K3, K4, at least 4 free); nothing changes
STEP 3/25 keys_to_0_2
   ok  arrow keys walk the pointer and the focus together: (3,3) (2,3) (1,3) (0,3) (0,2)
   ok  pointing only: the phalera stays on (3,2), nothing confirmed
   ok  preview on (0,2): 5 circle cells, 3 cut off, K3 and K4 lit, 4 free
   ok  tints: the pointed cell, both targets blue
STEP 4/25 edge
   ok  left at the edge: the pointer and the focus stay on (0,2)
   ok  Tab leaves the board for [Confirm spot]; the pointer stays
STEP 5/25 confirm_0_2
   ok  done on (0,2): K3 and K4 gain, 4 free
   ok  gained K4, kept K3, lost K1 and K2; 5 → 4
   ok  K4 is two cells in the circle, counted once
   ok  the phalera moved; history (3,2) → (0,2); hint off once done
STEP 6/25 mouse_0_1
   ok  a click points at (0,1) and the keyboard focus follows to the same cell
   ok  preview: K3 and K4 again, 4 free; the confirmed result stays
STEP 7/25 confirm_0_1
   ok  another answer, also done: (0,1)
STEP 8/25 taken
   ok  pointing at K2's cell: can't go there
   ok  refused on top with the cell and the reason; the last success no longer stands
   ok  the board unchanged: still (0,1), history kept
STEP 9/25 hint_refused
   ok  hint 1 names the reason
STEP 10/25 undo_1
   ok  undo: back on (0,2); refusal, result and hints gone
STEP 11/25 undo_2
   ok  undo again: the start; nothing left to undo
STEP 12/25 silver
   ok  silver, 7 points, same board; the phalera stays on (3,2)
   ok  silver's start: four neighbours, K1 and K2 only
STEP 13/25 silver_0_2
   ok  silver on (0,2): K4 only, K3 sits on a diagonal; not done
   ok  gained K4, kept none, lost K1 and K2; 5 → 4; both columns at 7
STEP 14/25 silver_hint1
   ok  hint 1: still missing K3
STEP 15/25 silver_hint2
   ok  hint 2: silver reaches the four neighbours; gold reaches the diagonals; nothing moved; no third level
STEP 16/25 to_gold
   ok  back to gold: the phalera kept on (0,2) with its history; the result cleared
   ok  same cell at 8: K3 and K4 both lit
   ok  confirming the spot it stands on: refused as the same spot; the line under it judges that spot at gold: done
STEP 17/25 bench
   ok  K4 benched: inside the circle but no gain; only K3; not done
STEP 18/25 tight
   ok  3 free cells: a copper ingot on B; fresh start on (3,2)
   ok  (0,2): both targets gain but 2 free, 2 short
STEP 19/25 tight_hints
   ok  hints: 2 free of 4; gold reaches four neighbours and diagonals; on a bag the phalera takes a cell
STEP 20/25 tight_2_0
   ok  (2,0) off the bags: 3 free, still 1 short, and K4 out of reach
STEP 21/25 masked
   ok  pointing at the missing cell: can't go there
   ok  refused: missing cell; no earlier result to drop
STEP 22/25 bronze
   ok  bronze marks cells only: no gain, K3 missing
   ok  hint 1: bronze, then K3
STEP 23/25 reset
   ok  back to the start: (3,2), no history, nothing confirmed
STEP 24/25 fold
   ok  goal folded: the comparison stays, no verdict, no hints
STEP 25/25 pad_back
   ok  the pad's back closes the trial and gives the opener its focus back
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 25 steps · 0 mismatches
```
