# P07-1G 提示重放日志

代码 `b6c26f88d`，Godot 4.7.1，隔离 XDG 与 TMPDIR。

## 无头 zh：`godot --headless --path . --script res://tools/p07/earth_demo.gd -- --hints`（退出码 0）

```
STEP 01 h_start
   ok  no source picked: one passive line, hint keys off
STEP 02 h_sample
   ok  1A sample A (1,1), B (3,1): A can pass to B, still no hint shown
STEP 03 h_select
   ok  hint keys left layout, undo stack, practice save, events and uids alone
   ok  click A: picked, no move, ready to B, own table A+1 B+1 -> A+0 B+2
STEP 04 h_apart
   ok  B to (3,3): A is a pillar without a valid neighbour
STEP 05 h_gap
   ok  hint keys left layout, undo stack, practice save, events and uids alone
   ok  what's missing: corner contact only, cells (2,2) / (3,3)
STEP 06 h_example
   ok  hint keys left layout, undo stack, practice save, events and uids alone
   ok  example 1: A one step to (2,1), checked on a copy
STEP 07 h_another
   ok  hint keys left layout, undo stack, practice save, events and uids alone
   ok  example 2: A to (1,2), checked on a copy
STEP 08 h_follow
   ok  A put there by hand: example folded, A ready to B
STEP 09 h_share
   ok  sharing on: A +0, B +2 marked now
STEP 10 h_undo
   ok  undo: corner contact again, gap follows
STEP 11 h_other_side
   ok  other-side pillar A (4,3) under B (3,1): ready to B
STEP 12 h_pick_b
   ok  hint keys left layout, undo stack, practice save, events and uids alone
   ok  click B: no layer, moving cannot fix, no layout offered
STEP 13 h_fold
   ok  hint keys left layout, undo stack, practice save, events and uids alone
   ok  hide: back to the passive line
STEP 14 close
   ok  closed: sandboxes destroyed
   ok  uid counter untouched
   ok  global random stream untouched
REPLAY OK · 14 steps · 0 mismatches
```

## xvfb 截图 6 组：`PACKSDC_TEXT_SIZE=<档> xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_demo.gd -- --hints --lang=<语言> --shot=<目录>`

| 语言 | 字号 | 结果 | 退出码 |
|---|---|---|---|
| zh | small | REPLAY OK · 14 steps · 0 mismatches | 0 |
| zh | medium | REPLAY OK · 14 steps · 0 mismatches | 0 |
| zh | large | REPLAY OK · 14 steps · 0 mismatches | 0 |
| en | small | REPLAY OK · 14 steps · 0 mismatches | 0 |
| en | medium | REPLAY OK · 14 steps · 0 mismatches | 0 |
| en | large | REPLAY OK · 14 steps · 0 mismatches | 0 |

## 1C 原重放：`… -- --replay`（退出码 0）

```
REPLAY OK · 19 steps · 0 mismatches
```
