# P07-T11 A2 回放全程

命令：`xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_packing.gd -- --replay --lang=<zh|en>`，主窗 1600×900，中字号（取自截图那一组的输出）。每步都按真实按键操作；`ok` 行是对窗里文字与状态的核对，缩进行是右栏实际写出的内容。中英两次都是 `REPLAY OK · 35 steps · 0 mismatches`，退出码 0。

## zh

```text
     at: set_use_vsync (platform/linuxbsd/x11/gl_manager_x11.cpp:372)
     at: initialize (servers/audio/audio_server.cpp:258)
STEP 1/35 start
   ok  opens on the swap sample, trip 1's preparation page; marked as practice; goal folded; nothing confirmed
   ok  built for the trial, said so: the warehouse's shortsword across A and B, the salve in C
   ok  three lent bags, two own leather bags on the rack, 18 free cells by hand and on the real board
   ok  the board: A A, the shortsword over three cells, B, the salve, C on the first bag row
   ok  undo and hint off; focus on [Confirm]
   ok  main window (1600, 900), seen as (1777.0, 1000.0); the window ([P: (298, 130), S: (1180, 740)]) sits inside what is seen
STEP 2/35 try
   ok  the goal line opens (at least 18 free); nothing changes
STEP 3/35 confirm_start
     还没达成：B 还是借的
     A · 借用皮革包（本趟 t1:A），托着：制式短剑
     B · 借用皮革包（本趟 t1:B），托着：制式短剑
     C · 借用小背包（本趟 t1:C），托着：伤药
     包架：自有 1 号皮革包、自有 2 号皮革包
     制式短剑（9003）压在 A、B
     伤药（9004）压在 C
     空格 18（真实棋盘 18）
     对照（原样 = 起点）
     货物：同一批 2 件，没有少也没有多
     空格：18 → 18
   ok  the start: B is still lent; the same two goods; 18 → 18
STEP 4/35 hint1
   ok  hint 1: look at B
STEP 5/35 hint2
     提示 1/2　看 B：它还是借的
     提示 2/2　同款原位换：包换了，里面和压在上面的东西原地不动，空格不变
     提示 2/2　卸下：东西要先另找地方，这只包本趟不带，空格变少
   ok  hint 2: in place against taking off; the choice unchanged; no third level
STEP 6/35 pick_a
   ok  A picked: the shortsword lights up (B holds it too); both own bags offered; nothing changed; the result stays
STEP 7/35 swap_a
   ok  preview first: nothing changed yet
     还没达成：B 还是借的、A、C 要仍是借的
     A · 自有 1 号皮革包，托着：制式短剑
     B · 借用皮革包（本趟 t1:B），托着：制式短剑
     C · 借用小背包（本趟 t1:C），托着：伤药
     包架：自有 1 号皮革包（在 A 上）、自有 2 号皮革包
     回准备页（本趟不带）：借用皮革包 A
     制式短剑（9003）压在 A、B
     伤药（9004）压在 C
     空格 18（真实棋盘 18）
     对照（原样 = 起点）
     A：借用皮革包 t1:A → 自有 1 号皮革包
     回准备页：借用皮革包 t1:A（本趟不带，不是撤离收回）
     上盘：自有 1 号皮革包，放在 A
     货物：同一批 2 件，没有少也没有多
     空格：18 → 18
   ok  A is own 1: B still lent, A should stay lent
STEP 8/35 undo_a
   ok  undo: A is the same lent bag again, own 1 back on the rack, nothing confirmed
STEP 9/35 preview_b
     A · 借用皮革包（本趟 t1:A），托着：制式短剑
     B · 借用皮革包（本趟 t1:B），托着：制式短剑
     C · 借用小背包（本趟 t1:C），托着：伤药
     包架：自有 1 号皮革包、自有 2 号皮革包
     制式短剑（9003）压在 A、B
     伤药（9004）压在 C
     空格 18（真实棋盘 18）
     预览：B 换成自有 1 号皮革包。制式短剑原地不动，A 也托着；借用皮革包 B 回准备页。不扣不换，按【确定】才换。
     按【确认对照】看结论。
   ok  preview of B → own 1: the shortsword stays, A holds it too, lent B back to the preparation page; nothing changed
STEP 10/35 cancel_b
   ok  cancel: no preview, nothing changed
STEP 11/35 swap_b_1
     达成：B 换成了自有 1 号，A、C 仍借用，同一批货都在，短剑横跨 A、B，空格 18。
     A · 借用皮革包（本趟 t1:A），托着：制式短剑
     B · 自有 1 号皮革包，托着：制式短剑
     C · 借用小背包（本趟 t1:C），托着：伤药
     包架：自有 1 号皮革包（在 B 上）、自有 2 号皮革包
     回准备页（本趟不带）：借用皮革包 B
     制式短剑（9003）压在 A、B
     伤药（9004）压在 C
     空格 18（真实棋盘 18）
     对照（原样 = 起点）
     B：借用皮革包 t1:B → 自有 1 号皮革包
     回准备页：借用皮革包 t1:B（本趟不带，不是撤离收回）
     上盘：自有 1 号皮革包，放在 B
     货物：同一批 2 件，没有少也没有多
     空格：18 → 18
   ok  B is own 1: done; lent B back to the preparation page, not taken back on leaving; the same goods
STEP 12/35 undo_b
   ok  undo: B lent again
STEP 13/35 sword_to_a
   ok  the shortsword two cells left: only in A now
STEP 14/35 swap_b_2
     还没达成：短剑没有横跨 A、B
     A · 借用皮革包（本趟 t1:A），托着：制式短剑
     B · 自有 2 号皮革包
     C · 借用小背包（本趟 t1:C），托着：伤药
     包架：自有 1 号皮革包、自有 2 号皮革包（在 B 上）
     回准备页（本趟不带）：借用皮革包 B
     制式短剑（9003）压在 A
     伤药（9004）压在 C
     空格 18（真实棋盘 18）
     对照（原样 = 起点）
     B：借用皮革包 t1:B → 自有 2 号皮革包
     回准备页：借用皮革包 t1:B（本趟不带，不是撤离收回）
     上盘：自有 2 号皮革包，放在 B
     货物：同一批 2 件，没有少也没有多
     挪动：制式短剑 从 A、B 到 A
     空格：18 → 18
   ok  an empty B swapped for own 2: only the shortsword misses
STEP 15/35 sword_back
     达成：B 换成了自有 2 号，A、C 仍借用，同一批货都在，短剑横跨 A、B，空格 18。
     A · 借用皮革包（本趟 t1:A），托着：制式短剑
     B · 自有 2 号皮革包，托着：制式短剑
     C · 借用小背包（本趟 t1:C），托着：伤药
     包架：自有 1 号皮革包、自有 2 号皮革包（在 B 上）
     回准备页（本趟不带）：借用皮革包 B
     制式短剑（9003）压在 A、B
     伤药（9004）压在 C
     空格 18（真实棋盘 18）
     对照（原样 = 起点）
     B：借用皮革包 t1:B → 自有 2 号皮革包
     回准备页：借用皮革包 t1:B（本趟不带，不是撤离收回）
     上盘：自有 2 号皮革包，放在 B
     货物：同一批 2 件，没有少也没有多
     空格：18 → 18
   ok  the shortsword across A and B again: done with own 2
STEP 16/35 restore
   ok  back to the plan: three lent bags, both own bags offered again, goods where they were
STEP 17/35 unload_b
     A · 借用皮革包（本趟 t1:A），托着：制式短剑
     B · 借用皮革包（本趟 t1:B），托着：制式短剑
     C · 借用小背包（本趟 t1:C），托着：伤药
     包架：自有 1 号皮革包、自有 2 号皮革包
     制式短剑（9003）压在 A、B
     伤药（9004）压在 C
     空格 18（真实棋盘 18）
     预览：卸下 B。制式短剑挪到 (0,1)；这只包本趟不带。按【确定】才卸。
     按【确认对照】看结论。
   ok  preview: the shortsword would move into A
     还没达成：B 上没有包、短剑没有横跨 A、B、空格不到 18
     A · 借用皮革包（本趟 t1:A），托着：制式短剑
     B · 没有包
     C · 借用小背包（本趟 t1:C），托着：伤药
     包架：自有 1 号皮革包、自有 2 号皮革包
     回准备页（本趟不带）：借用皮革包 B
     制式短剑（9003）压在 A
     伤药（9004）压在 C
     空格 9（真实棋盘 9）
     对照（原样 = 起点）
     B：借用皮革包 t1:B → 没有
     B 不带：它的 9 格离开盘面，货占的格数不变，空格就少这 9 格
     回准备页：借用皮革包 t1:B（本趟不带，不是撤离收回）
     货物：同一批 2 件，没有少也没有多
     挪动：制式短剑 从 A、B 到 A
     空格：18 → 9
   ok  B taken off: no bag on B, the shortsword only in A, 9 free (B's own 9 cells left the board)
STEP 18/35 put_back_b
   ok  B put back: the same lent bag on its spot; the shortsword stays in A
STEP 19/35 reset
   ok  start over: the sample's start, nothing to undo
STEP 20/35 depart_plan
     A · 借用皮革包（本趟 t1:A），托着：制式短剑
     B · 自有 1 号皮革包，托着：制式短剑
     C · 借用小背包（本趟 t1:C），托着：伤药
     包架：自有 1 号皮革包（在 B 上）、自有 2 号皮革包
     回准备页（本趟不带）：借用皮革包 B
     制式短剑（9003）压在 A、B
     伤药（9004）压在 C
     空格 18（真实棋盘 18）
     出发前列明（还没出发）
     带上：A 借用皮革包、B 自有 1 号皮革包、C 借用小背包
     留在准备页：B 借用皮革包
     包架上留着：自有 2 号皮革包
     带的货：制式短剑、伤药
     按【确定】出发（副本）。
     按【确认对照】看结论。
   ok  before setting out: A lent, B own 1, C lent go; lent B stays on the preparation page; own 2 stays on the rack
STEP 21/35 depart
   ok  set out on the copy: under way; no confirm, no undo
STEP 22/35 save
   ok  saved and read back: the same bags
STEP 23/35 extract
     撤离去向（先货物，再借包，最后自有包）
     货物
     制式短剑（9003）：进仓库（模拟）
     伤药（9004）：进仓库（模拟）
     随行借包
     借用皮革包 t1:A（536870913）：撤离时收回
     借用小背包 t1:C（536870915）：撤离时收回
     没带的借包
     借用皮革包 t1:B（536870914）：出发时没带，当场归还
     自有包
     自有 1 号皮革包（9001）：回包架（模拟）
     逐号对账：全部对上。货物没有复制，首赠没丢，图鉴只按回仓、回架的各记一次，借包不登记。
     原样（不换包）的借包去向：借用皮革包 t1:A（536870913）撤离时收回；借用皮革包 t1:B（536870914）撤离时收回；借用小背包 t1:C（536870915）撤离时收回
     按所选的借包去向：借用皮革包 t1:A（536870913）撤离时收回；借用皮革包 t1:B（536870914）出发时没带，当场归还；借用小背包 t1:C（536870915）撤离时收回
   ok  leaving: the goods first, then A and C taken back, B returned on setting out, own 1 back on the rack; all accounted for
STEP 24/35 again
   ok  settle again: refused, nothing changes
STEP 25/35 load_again
   ok  read back after settling: refused, nothing changes
STEP 26/35 next
     A · 借用皮革包（本趟 t2:A）
     B · 借用皮革包（本趟 t2:B）
     C · 借用小背包（本趟 t2:C）
     包架：自有 1 号皮革包、自有 2 号皮革包
     空格 22（真实棋盘 22）
     第 2 趟：新借包 A t2:A、B t2:B、C t2:C；包架可换 自有 1 号、自有 2 号。本题只看第 1 趟。
   ok  the next trip: new lent bags t2, both own bags offered, the goal is about trip 1 only
STEP 27/35 full
   ok  the full sample: every bag cell taken, a bought small bag on the rack as own 3
STEP 28/35 full_unload_c
     A · 借用皮革包（本趟 t1:A），托着：制式短剑、铜锭、生兽皮
     B · 借用皮革包（本趟 t1:B），托着：制式短剑、口粮、锁子甲
     C · 借用小背包（本趟 t1:C），托着：伤药、纱布、铜锭
     包架：自有 1 号皮革包、自有 2 号皮革包、自有 3 号小背包
     制式短剑（9003）压在 A、B
     伤药（9004）压在 C
     纱布（9005）压在 C
     口粮（9006）压在 B
     铜锭（9008）压在 A
     生兽皮（9009）压在 A
     锁子甲（9010）压在 B
     铜锭（9011）压在 C
     空格 0（真实棋盘 0）
     放不下：卸下 C 后，伤药、纱布、铜锭没有地方放。取消或被拒都不丢东西，盘面不变。
     按【确认对照】看结论。
   ok  taking C off: the preview says three goods have no room; only [Cancel]
STEP 29/35 full_cancel_c
   ok  cancel: nothing lost, nothing changed
STEP 30/35 full_kinds
   ok  B for the small own 3: refused at once, the board unchanged
STEP 31/35 full_swap_c
   ok  C for own 3 in place: the three goods in C stay
STEP 32/35 full_undo_c
   ok  undo: C lent again
STEP 33/35 full_swap_b
     达成：B 换成了自有 1 号，A、C 仍借用，同一批货都在，短剑横跨 A、B，空格 0。
     A · 借用皮革包（本趟 t1:A），托着：制式短剑、铜锭、生兽皮
     B · 自有 1 号皮革包，托着：制式短剑、口粮、锁子甲
     C · 借用小背包（本趟 t1:C），托着：伤药、纱布、铜锭
     包架：自有 1 号皮革包（在 B 上）、自有 2 号皮革包、自有 3 号小背包
     回准备页（本趟不带）：借用皮革包 B
     制式短剑（9003）压在 A、B
     伤药（9004）压在 C
     纱布（9005）压在 C
     口粮（9006）压在 B
     铜锭（9008）压在 A
     生兽皮（9009）压在 A
     锁子甲（9010）压在 B
     铜锭（9011）压在 C
     空格 0（真实棋盘 0）
     对照（原样 = 起点）
     B：借用皮革包 t1:B → 自有 1 号皮革包
     回准备页：借用皮革包 t1:B（本趟不带，不是撤离收回）
     上盘：自有 1 号皮革包，放在 B
     货物：同一批 8 件，没有少也没有多
     空格：0 → 0
   ok  B for own 1 in place with every cell taken: done (0 free, as at the start)
STEP 34/35 fold
   ok  goal folded: the comparison stays, no verdict, no hints
STEP 35/35 close_window
   ok  back closes the trial and gives the opener its focus back
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 35 steps · 0 mismatches
```

## en

```text
     at: set_use_vsync (platform/linuxbsd/x11/gl_manager_x11.cpp:372)
     at: initialize (servers/audio/audio_server.cpp:258)
STEP 1/35 start
   ok  opens on the swap sample, trip 1's preparation page; marked as practice; goal folded; nothing confirmed
   ok  built for the trial, said so: the warehouse's shortsword across A and B, the salve in C
   ok  three lent bags, two own leather bags on the rack, 18 free cells by hand and on the real board
   ok  the board: A A, the shortsword over three cells, B, the salve, C on the first bag row
   ok  undo and hint off; focus on [Confirm]
   ok  main window (1600, 900), seen as (1777.0, 1000.0); the window ([P: (298, 130), S: (1180, 740)]) sits inside what is seen
STEP 2/35 try
   ok  the goal line opens (at least 18 free); nothing changes
STEP 3/35 confirm_start
     Not yet: B is still lent
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword
     B · lent Leather Bag (this trip t1:B), holding: Issue Shortsword
     C · lent Small Bag (this trip t1:C), holding: Salve
     Rack: own 1 Leather Bag, own 2 Leather Bag
     Issue Shortsword (9003) on A, B
     Salve (9004) on C
     Free cells 18 (real board 18)
     Against the start
     Goods: the same 2, none missing, none extra
     Free cells: 18 → 18
   ok  the start: B is still lent; the same two goods; 18 → 18
STEP 4/35 hint1
   ok  hint 1: look at B
STEP 5/35 hint2
     Hint 1/2 · Look at B: it is still lent
     Hint 2/2 · Swapping in place for the same kind: the bag changes, what is in it or on it stays put, the free cells stay
     Hint 2/2 · Taking a bag off: what is in it must find another spot, that bag stays behind this trip, fewer free cells
   ok  hint 2: in place against taking off; the choice unchanged; no third level
STEP 6/35 pick_a
   ok  A picked: the shortsword lights up (B holds it too); both own bags offered; nothing changed; the result stays
STEP 7/35 swap_a
   ok  preview first: nothing changed yet
     Not yet: B is still lent, A and C must stay lent
     A · own 1, Leather Bag, holding: Issue Shortsword
     B · lent Leather Bag (this trip t1:B), holding: Issue Shortsword
     C · lent Small Bag (this trip t1:C), holding: Salve
     Rack: own 1 Leather Bag (on A), own 2 Leather Bag
     Back to the preparation page (not taken this trip): lent Leather Bag A
     Issue Shortsword (9003) on A, B
     Salve (9004) on C
     Free cells 18 (real board 18)
     Against the start
     A: lent Leather Bag t1:A → own 1 Leather Bag
     Back to the preparation page: lent Leather Bag t1:A (not taken this trip; not a bag taken back on leaving)
     On the board: own 1 Leather Bag in A
     Goods: the same 2, none missing, none extra
     Free cells: 18 → 18
   ok  A is own 1: B still lent, A should stay lent
STEP 8/35 undo_a
   ok  undo: A is the same lent bag again, own 1 back on the rack, nothing confirmed
STEP 9/35 preview_b
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword
     B · lent Leather Bag (this trip t1:B), holding: Issue Shortsword
     C · lent Small Bag (this trip t1:C), holding: Salve
     Rack: own 1 Leather Bag, own 2 Leather Bag
     Issue Shortsword (9003) on A, B
     Salve (9004) on C
     Free cells 18 (real board 18)
     Preview: B becomes own 1 Leather Bag. Issue Shortsword stays where it is, A holds it too; lent Leather Bag B goes back to the preparation page. Nothing changes until [OK].
     Press [Confirm] for the result.
   ok  preview of B → own 1: the shortsword stays, A holds it too, lent B back to the preparation page; nothing changed
STEP 10/35 cancel_b
   ok  cancel: no preview, nothing changed
STEP 11/35 swap_b_1
     Done: B is now own 1, A and C are still lent, the same goods are there, the shortsword lies across A and B, 18 free cells.
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword
     B · own 1, Leather Bag, holding: Issue Shortsword
     C · lent Small Bag (this trip t1:C), holding: Salve
     Rack: own 1 Leather Bag (on B), own 2 Leather Bag
     Back to the preparation page (not taken this trip): lent Leather Bag B
     Issue Shortsword (9003) on A, B
     Salve (9004) on C
     Free cells 18 (real board 18)
     Against the start
     B: lent Leather Bag t1:B → own 1 Leather Bag
     Back to the preparation page: lent Leather Bag t1:B (not taken this trip; not a bag taken back on leaving)
     On the board: own 1 Leather Bag in B
     Goods: the same 2, none missing, none extra
     Free cells: 18 → 18
   ok  B is own 1: done; lent B back to the preparation page, not taken back on leaving; the same goods
STEP 12/35 undo_b
   ok  undo: B lent again
STEP 13/35 sword_to_a
   ok  the shortsword two cells left: only in A now
STEP 14/35 swap_b_2
     Not yet: the shortsword is not across A and B
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword
     B · own 2, Leather Bag
     C · lent Small Bag (this trip t1:C), holding: Salve
     Rack: own 1 Leather Bag, own 2 Leather Bag (on B)
     Back to the preparation page (not taken this trip): lent Leather Bag B
     Issue Shortsword (9003) on A
     Salve (9004) on C
     Free cells 18 (real board 18)
     Against the start
     B: lent Leather Bag t1:B → own 2 Leather Bag
     Back to the preparation page: lent Leather Bag t1:B (not taken this trip; not a bag taken back on leaving)
     On the board: own 2 Leather Bag in B
     Goods: the same 2, none missing, none extra
     Moved: Issue Shortsword from A, B to A
     Free cells: 18 → 18
   ok  an empty B swapped for own 2: only the shortsword misses
STEP 15/35 sword_back
     Done: B is now own 2, A and C are still lent, the same goods are there, the shortsword lies across A and B, 18 free cells.
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword
     B · own 2, Leather Bag, holding: Issue Shortsword
     C · lent Small Bag (this trip t1:C), holding: Salve
     Rack: own 1 Leather Bag, own 2 Leather Bag (on B)
     Back to the preparation page (not taken this trip): lent Leather Bag B
     Issue Shortsword (9003) on A, B
     Salve (9004) on C
     Free cells 18 (real board 18)
     Against the start
     B: lent Leather Bag t1:B → own 2 Leather Bag
     Back to the preparation page: lent Leather Bag t1:B (not taken this trip; not a bag taken back on leaving)
     On the board: own 2 Leather Bag in B
     Goods: the same 2, none missing, none extra
     Free cells: 18 → 18
   ok  the shortsword across A and B again: done with own 2
STEP 16/35 restore
   ok  back to the plan: three lent bags, both own bags offered again, goods where they were
STEP 17/35 unload_b
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword
     B · lent Leather Bag (this trip t1:B), holding: Issue Shortsword
     C · lent Small Bag (this trip t1:C), holding: Salve
     Rack: own 1 Leather Bag, own 2 Leather Bag
     Issue Shortsword (9003) on A, B
     Salve (9004) on C
     Free cells 18 (real board 18)
     Preview: take B off. Issue Shortsword moves to (0,1); that bag is not taken this trip. Nothing changes until [OK].
     Press [Confirm] for the result.
   ok  preview: the shortsword would move into A
     Not yet: B has no bag, the shortsword is not across A and B, fewer than 18 free cells
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword
     B · no bag
     C · lent Small Bag (this trip t1:C), holding: Salve
     Rack: own 1 Leather Bag, own 2 Leather Bag
     Back to the preparation page (not taken this trip): lent Leather Bag B
     Issue Shortsword (9003) on A
     Salve (9004) on C
     Free cells 9 (real board 9)
     Against the start
     B: lent Leather Bag t1:B → none
     B not taken: its 9 cells leave the board while the goods take as many cells as before, so 9 fewer free cells
     Back to the preparation page: lent Leather Bag t1:B (not taken this trip; not a bag taken back on leaving)
     Goods: the same 2, none missing, none extra
     Moved: Issue Shortsword from A, B to A
     Free cells: 18 → 9
   ok  B taken off: no bag on B, the shortsword only in A, 9 free (B's own 9 cells left the board)
STEP 18/35 put_back_b
   ok  B put back: the same lent bag on its spot; the shortsword stays in A
STEP 19/35 reset
   ok  start over: the sample's start, nothing to undo
STEP 20/35 depart_plan
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword
     B · own 1, Leather Bag, holding: Issue Shortsword
     C · lent Small Bag (this trip t1:C), holding: Salve
     Rack: own 1 Leather Bag (on B), own 2 Leather Bag
     Back to the preparation page (not taken this trip): lent Leather Bag B
     Issue Shortsword (9003) on A, B
     Salve (9004) on C
     Free cells 18 (real board 18)
     Before setting out (not yet)
     Taken along: A lent Leather Bag, B own 1 Leather Bag, C lent Small Bag
     Left on the preparation page: B lent Leather Bag
     Staying on the rack: own 2 Leather Bag
     Goods taken: Issue Shortsword, Salve
     [OK] sets out (on the copy).
     Press [Confirm] for the result.
   ok  before setting out: A lent, B own 1, C lent go; lent B stays on the preparation page; own 2 stays on the rack
STEP 21/35 depart
   ok  set out on the copy: under way; no confirm, no undo
STEP 22/35 save
   ok  saved and read back: the same bags
STEP 23/35 extract
     Where everything went (goods, then lent bags, then own bags)
     Goods
     Issue Shortsword (9003): to the warehouse (simulated)
     Salve (9004): to the warehouse (simulated)
     Lent bags taken along
     lent Leather Bag t1:A (536870913): taken back on leaving
     lent Small Bag t1:C (536870915): taken back on leaving
     Lent bags not taken
     lent Leather Bag t1:B (536870914): not taken, returned on setting out
     Own bags
     own 1 Leather Bag (9001): back to the rack (simulated)
     Number by number: everything accounted for. No good copied, no first gift lost, the codex counts only what reached the warehouse or rack, lent bags are not entered.
     Lent bags if nothing is swapped: lent Leather Bag t1:A (536870913) taken back on leaving; lent Leather Bag t1:B (536870914) taken back on leaving; lent Small Bag t1:C (536870915) taken back on leaving
     Lent bags with your choice: lent Leather Bag t1:A (536870913) taken back on leaving; lent Leather Bag t1:B (536870914) not taken, returned on setting out; lent Small Bag t1:C (536870915) taken back on leaving
   ok  leaving: the goods first, then A and C taken back, B returned on setting out, own 1 back on the rack; all accounted for
STEP 24/35 again
   ok  settle again: refused, nothing changes
STEP 25/35 load_again
   ok  read back after settling: refused, nothing changes
STEP 26/35 next
     A · lent Leather Bag (this trip t2:A)
     B · lent Leather Bag (this trip t2:B)
     C · lent Small Bag (this trip t2:C)
     Rack: own 1 Leather Bag, own 2 Leather Bag
     Free cells 22 (real board 22)
     Trip 2: new lent bags A t2:A, B t2:B, C t2:C; own bags offered own 1, own 2. The goal is about trip 1 only.
   ok  the next trip: new lent bags t2, both own bags offered, the goal is about trip 1 only
STEP 27/35 full
   ok  the full sample: every bag cell taken, a bought small bag on the rack as own 3
STEP 28/35 full_unload_c
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword, Copper Ingot, Raw Hide
     B · lent Leather Bag (this trip t1:B), holding: Issue Shortsword, Ration, Chain Mail
     C · lent Small Bag (this trip t1:C), holding: Salve, Bandage, Copper Ingot
     Rack: own 1 Leather Bag, own 2 Leather Bag, own 3 Small Bag
     Issue Shortsword (9003) on A, B
     Salve (9004) on C
     Bandage (9005) on C
     Ration (9006) on B
     Copper Ingot (9008) on A
     Raw Hide (9009) on A
     Chain Mail (9010) on B
     Copper Ingot (9011) on C
     Free cells 0 (real board 0)
     No room: with C off, Salve, Bandage, Copper Ingot would have nowhere to go. Cancelling or the refusal loses nothing; the board stays as it is.
     Press [Confirm] for the result.
   ok  taking C off: the preview says three goods have no room; only [Cancel]
STEP 29/35 full_cancel_c
   ok  cancel: nothing lost, nothing changed
STEP 30/35 full_kinds
   ok  B for the small own 3: refused at once, the board unchanged
STEP 31/35 full_swap_c
   ok  C for own 3 in place: the three goods in C stay
STEP 32/35 full_undo_c
   ok  undo: C lent again
STEP 33/35 full_swap_b
     Done: B is now own 1, A and C are still lent, the same goods are there, the shortsword lies across A and B, 0 free cells.
     A · lent Leather Bag (this trip t1:A), holding: Issue Shortsword, Copper Ingot, Raw Hide
     B · own 1, Leather Bag, holding: Issue Shortsword, Ration, Chain Mail
     C · lent Small Bag (this trip t1:C), holding: Salve, Bandage, Copper Ingot
     Rack: own 1 Leather Bag (on B), own 2 Leather Bag, own 3 Small Bag
     Back to the preparation page (not taken this trip): lent Leather Bag B
     Issue Shortsword (9003) on A, B
     Salve (9004) on C
     Bandage (9005) on C
     Ration (9006) on B
     Copper Ingot (9008) on A
     Raw Hide (9009) on A
     Chain Mail (9010) on B
     Copper Ingot (9011) on C
     Free cells 0 (real board 0)
     Against the start
     B: lent Leather Bag t1:B → own 1 Leather Bag
     Back to the preparation page: lent Leather Bag t1:B (not taken this trip; not a bag taken back on leaving)
     On the board: own 1 Leather Bag in B
     Goods: the same 8, none missing, none extra
     Free cells: 0 → 0
   ok  B for own 1 in place with every cell taken: done (0 free, as at the start)
STEP 34/35 fold
   ok  goal folded: the comparison stays, no verdict, no hints
STEP 35/35 close_window
   ok  back closes the trial and gives the opener its focus back
   ok  item uid counter untouched
   ok  global random stream untouched
   ok  files under user:// untouched (0 before, nothing written or added)
REPLAY OK · 35 steps · 0 mismatches
```
