# P07-1Q 重放输出

代码 `713b71b94`，Godot 4.7.1，隔离 XDG 与 TMPDIR。

```
godot --headless --path . --script res://tools/p07/earth_pool_plan.gd -- --replay
PACKSDC_TEXT_SIZE=<small|medium|large> xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/earth_pool_plan.gd -- --replay --shot=<目录> --lang=<zh|en>
godot --headless --path . --script res://tools/p07/earth_pool_plan.gd -- --table=<out.md>
```

| 运行 | 退出码 | 结果 | 截图 | SCRIPT ERROR |
|---|---|---|---|---|
| 无头 1（zh） | 0 | REPLAY OK · 22 steps · 0 mismatches | — | 0 |
| 无头 2（zh） | 0 | REPLAY OK · 22 steps · 0 mismatches | — | 0 |
| zh small | 0 | REPLAY OK · 22 steps · 0 mismatches | 21 张 | 0 |
| zh medium | 0 | REPLAY OK · 22 steps · 0 mismatches | 21 张 | 0 |
| zh large | 0 | REPLAY OK · 22 steps · 0 mismatches | 21 张 | 0 |
| en small | 0 | REPLAY OK · 22 steps · 0 mismatches | 21 张 | 0 |
| en medium | 0 | REPLAY OK · 22 steps · 0 mismatches | 21 张 | 0 |
| en large | 0 | REPLAY OK · 22 steps · 0 mismatches | 21 张 | 0 |

八遍的步骤和断言逐字相同，只有最后一行 user:// 文件数不同（无头两遍在前，0 个；截图版跑之前 XDG 数据目录里已有 48 个缓存文件），各遍前后都没变。截图每步一张（最后一步关窗不截），这里收了中文中号、英文大号全套，其余四档各收选牌和重选两张，缩到 960 宽 JPG。

## 完整输出（中文中号）

```
SAMPLE default · seed 1 · god earth · level 1 · draws 0 · rerolls 2 · pick { "level": 1, "qual": true, "generic": false }
STEP 01 open
   ok  departure page: earth normal options, Compress protected (Refine needs it), default / draft / not departed, nothing drawn
STEP 02 choose_hit
   ok  click god_earth_thick: the draft keeps it away; still nothing drawn, no future cards shown
STEP 03 replace
   ok  click god_earth_gem: replaces the draft (one card at most)
STEP 04 cancel
   ok  click it again: cancelled, back to default
STEP 05 protected
   ok  Compress refused: protected (Refine needs it first), draft unchanged
STEP 06 choose_again
   ok  god_earth_thick chosen again
STEP 07 depart
   ok  depart: a copy of the sample, the trip copied from the draft (god_earth_thick), the sample untouched
STEP 08 batch_qual
   ok  first batch is the opening qual slot: it keeps its own rules
STEP 09 take_qual
   ok  took a card: the module took it (real pick)
STEP 10 batch_hit
   ok  normal batch: god_earth_thick kept away; the default original run shows it in the same state
   ok  same draw counter as the default (one draw, no redraw)
STEP 11 reroll
   ok  reroll: 2 → 1 left, still without god_earth_thick, draw counter as the default reroll
STEP 12 take
   ok  took a card; the run's own removed list has no trace of the plan
STEP 13 draft_changed
   ok  draft changed to god_earth_gem during the trip: the trip still keeps god_earth_thick away, the page says so
STEP 14 reload
   ok  save and load: the trip as it was (god_earth_thick, every batch), the draft not re-read
STEP 15 batch_after
   ok  next batch after loading: the same cards, verdict and draw counter as going on without the save / load
STEP 16 take_after
   ok  took a card
STEP 17 batch_more
   ok  another batch dealt and listed
STEP 18 pick_first
   ok  next batch while one is on display: refused, nothing drawn
STEP 19 take_more
   ok  took a card
STEP 20 redepart
   ok  depart again: a new trip from the sample with the draft now (god_earth_gem), the old trip gone
STEP 21 restore
   ok  restore default: the draft keeps nothing away; the trip on its way keeps god_earth_gem
STEP 22 close
   ok  closing drops the draft, the trip and its copy
   ok  sample untouched (level state, random stream, seed, faith, rerolls)
   ok  card table untouched
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (48 before)
REPLAY OK · 22 steps · 0 mismatches
```

记录表：[table.md](table.md)（`--table` 生成，退出码 0）。
