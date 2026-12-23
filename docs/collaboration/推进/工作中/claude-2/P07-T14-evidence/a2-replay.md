# P07-T14 A2 回放

可测 `2ed09789b`。命令：`xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_trial_appraiser.gd -- --replay --lang=zh`（英文同，`--lang=en`）。下面是中文一轮的每一步与核对项（`ok` = 成立）；右栏原文缩进列出。

    - at: set_use_vsync (platform/linuxbsd/x11/gl_manager_x11.cpp:372)
    - at: initialize (servers/audio/audio_server.cpp:258)

**STEP 1/22 start**

- ok  opens on the trial; marked as practice; goal folded; nothing picked or confirmed
- ok  facts: chapter 1, 2 used, 1 left; appraisal not used; Two samples held; the two spent named
- ok  two same-name pieces, numbered: No.1 two slots to check, No.2 a fixed slot
- ok  nothing picked: no category or count shown; focus on No.1's first slot
- ok  main window (1600, 900), seen as (1777.0, 1000.0); the window ([P: (298, 130), S: (1180, 740)]) sits inside what is seen

**STEP 2/22 try**

- ok  the goal opens; not tried yet

**STEP 3/22 pick_one**

    - 还没有用最后一次预查
    - 已选：骨柄阔剑 1号 · 槽 0
    - 新看 1 个槽，花 1 次（本章剩 1 → 0）
- ok  No.1 slot 0 picked: cost and what is left only

**STEP 4/22 cross**

- ok  a slot of No.2 now: refused on top (one piece a precheck); the selection stays

**STEP 5/22 fixed**

- ok  cleared; No.2's fixed slot refused

**STEP 6/22 confirm_one**

    - 还差一槽：最后一次预查只新看了 骨柄阔剑 1号 的一个槽
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骨柄阔剑 1号
    - 槽 0（固定+1）：数值 1 条，空间 0 条
    - 花 1 次，本章剩 0 次
    - 本题的预查
    - 第 1 章 · 骨柄阔剑 1号 槽 0
- ok  one slot confirmed: shown with its categories and counts, as the rules give them
- ok  one slot short, none left

**STEP 7/22 hints_spent**

    - 提示 1/2：还缺的是次数：本章预查已用完，重试从头再来
    - 提示 2/2：双样一次看两个槽，但两个槽要在同一件上：找一件还有两个能查、没看过的槽
- ok  hint 1: a precheck is missing; hint 2: two slots on one piece; no piece named; no third

**STEP 8/22 retry**

- ok  retry: the start again (1 left, nothing confirmed, no hint); the goal stays open

**STEP 9/22 keys_two**

    - 还没有用最后一次预查
    - 已选：骨柄阔剑 1号 · 槽 0、1
    - 新看 2 个槽，花 1 次（本章剩 1 → 0）
- ok  keyboard: accept picks slot 0, Tab goes to slot 1, accept picks it; focus kept through the refresh
- ok  two new slots, cost 1 (1 → 0); still no category or count

**STEP 10/22 confirm_two**

    - 达标：骨柄阔剑 1号 新看了两个槽，只花一次，本趟鉴定还在
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骨柄阔剑 1号
    - 槽 0（固定+1）：数值 1 条，空间 0 条
    - 槽 1（贴边+2）：数值 1 条，空间 1 条
    - 花 1 次，本章剩 0 次
    - 本题的预查
    - 第 1 章 · 骨柄阔剑 1号 槽 0、1
- ok  both slots shown as the rules give them; met
- ok  hint off once met; the selection cleared

**STEP 11/22 callback_twice**

- ok  the same confirm again: the same result, nothing charged or counted again

**STEP 12/22 close_reopen**

- ok  [Back] closes; the opener has its focus back
- ok  reopened on the kept state: the record stays (met, none left), the selection does not

**STEP 13/22 swapped**

- ok  order swapped: No.2 listed first, numbers follow the pieces
    - 达标：骨柄阔剑 1号 新看了两个槽，只花一次，本趟鉴定还在
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骨柄阔剑 1号
    - 槽 0（固定+1）：数值 1 条，空间 0 条
    - 槽 1（贴边+2）：数值 1 条，空间 1 条
    - 花 1 次，本章剩 0 次
    - 本题的预查
    - 第 1 章 · 骨柄阔剑 1号 槽 0、1
- ok  No.1 still the one: met

**STEP 14/22 moved**

- ok  slots swapped: No.1's slot 0 is fixed now
    - 达标：骨柄阔剑 2号 新看了两个槽，只花一次，本趟鉴定还在
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骨柄阔剑 2号
    - 槽 0（固定+1）：数值 0 条，空间 2 条
    - 槽 1（比例+5%）：数值 0 条，空间 2 条
    - 花 1 次，本章剩 0 次
    - 本题的预查
    - 第 1 章 · 骨柄阔剑 2号 槽 0、1
- ok  No.2 two slots: met (the choice follows the piece)

**STEP 15/22 no_p2**

- ok  without Two samples a second slot is refused; contrast, no goal
- ok  hints: two new slots missing, one slot a precheck here

**STEP 16/22 empty**

- ok  the plates can't be appraised anyway: said in the note
- ok  plate No.1: slots 0 and 1 have no legal replacement
- ok  refused: no legal replacement
    - 达标：骑士板甲 2号 新看了两个槽，只花一次，本趟鉴定还在
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骑士板甲 2号
    - 槽 0（固定+8）：数值 0 条，空间 2 条
    - 槽 1（比例+5%）：数值 0 条，空间 2 条
    - 花 1 次，本章剩 0 次
    - 本题的预查
    - 第 1 章 · 骑士板甲 2号 槽 0、1
- ok  plate No.2 two slots: met

**STEP 17/22 seen_one**

- ok  No.1 slot 0 seen before; contrast note
- ok  new + old: one new slot, still costs 1
    - 仅演练，不设目标 · 还差一槽：最后一次预查只新看了 骨柄阔剑 1号 的一个槽
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骨柄阔剑 1号
    - 槽 0（固定+1）：数值 1 条，空间 0 条
    - 槽 1（贴边+2）：数值 1 条，空间 1 条
    - 花 1 次，本章剩 0 次
    - 本题的预查
    - 第 1 章 · 骨柄阔剑 1号 槽 0、1
- ok  charged 1, none left; both slots shown; practice only, one slot short shown

**STEP 18/22 seen_again**

- ok  all seen now: a free look again even with none left
    - 仅演练，不设目标 · 还差一槽：最后一次预查只新看了 骨柄阔剑 1号 的一个槽
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骨柄阔剑 1号
    - 槽 0（固定+1）：数值 1 条，空间 0 条
    - 槽 1（贴边+2）：数值 1 条，空间 1 条
    - 回看，不花次数
    - 本题的预查
    - 第 1 章 · 骨柄阔剑 1号 槽 0、1
    - 第 1 章 · 骨柄阔剑 1号 槽 0、1（回看）
- ok  looked again: free, nothing new

**STEP 19/22 next_chapter**

    - 还差一槽：最后一次预查只新看了 骨柄阔剑 1号 的一个槽
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骨柄阔剑 1号
    - 槽 0（固定+1）：数值 1 条，空间 0 条
    - 花 1 次，本章剩 0 次
    - 本题的预查
    - 第 1 章 · 骨柄阔剑 1号 槽 0
- ok  next chapter: 3 prechecks back; No.1 slot 0 still seen
    - 还差一槽：最后一次预查只新看了 骨柄阔剑 1号 的一个槽
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骨柄阔剑 1号
    - 槽 0（固定+1）：数值 1 条，空间 0 条
    - 槽 1（贴边+2）：数值 1 条，空间 1 条
    - 花 1 次，本章剩 2 次
    - 本题的预查
    - 第 1 章 · 骨柄阔剑 1号 槽 0
    - 第 2 章 · 骨柄阔剑 1号 槽 0、1
- ok  chapter 2's precheck does not count for the trial
- ok  hint: only chapter 1 counts

**STEP 20/22 unload**

- ok  unloaded: the selection goes; marked unloaded
- ok  an unloaded piece can't be prechecked
- ok  put back: carried again

**STEP 21/22 swap_piece**

- ok  a same-name piece in its place, No.3; the selection goes
    - 达标：骨柄阔剑 3号 新看了两个槽，只花一次，本趟鉴定还在
    - 还没选槽。确认前只显示能不能查、花几次、剩几次
    - 预查结果 · 骨柄阔剑 3号
    - 槽 0（固定+1）：数值 1 条，空间 0 条
    - 槽 1（贴边+2）：数值 1 条，空间 1 条
    - 花 1 次，本章剩 0 次
    - 本题的预查
    - 第 1 章 · 骨柄阔剑 3号 槽 0、1
- ok  No.3 two slots: met

**STEP 22/22 pad_back**

- ok  the pad's back closes the trial and gives the opener its focus back
- ok  item uid counter untouched
- ok  global random stream untouched
- ok  files under user:// untouched (0 before, nothing written or added)

中文：`REPLAY OK · 22 steps · 0 mismatches`
英文：`REPLAY OK · 22 steps · 0 mismatches`
