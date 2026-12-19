# MOD-587 覆盖失败后的局部重选（工具 tools/mod_587_haven_local_repick.gd 生成）

free_mode 原配置，根 5301～5380。只对原校验覆盖被拒的尝试，从拓扑齐了的同一张图、同一随机状态在副本上重做类型分配：
orig = 原贪心重放；mrv = 最少候选优先；undo@i = 撤回原第 i 个选点再选；dfs = 完整搜索（预算 4000 节点）；局部重选 = mrv，不行再按原选点先后逐个撤回（至多 40 个），第一个救回即止。
每种做法都接着跑原后续各步、加传送点、跑原生成器整套校验。结果：救回 / 转成其他拒因 / 仍失败 / 预算耗尽。选点写法 r12 = 第 12 号点改成 rest，s30 = shop。

## large（80 根，134.5 秒）

- 原版与带记录的生成器整次一致（最终图、尝试次数）：80 / 80 根
- 覆盖被拒的尝试 188 次；原贪心重放与原图最终类型、拒因一致 188 次
- 原拒因：coverage 177，coverage+isolated+reachable 7，coverage+reachable 1，coverage+zone_missing 3
- mrv：仍失败 169，救回 19
- 撤回一次（各选点里最好的）：仍失败 172，救回 16
- 局部重选（mrv → 撤回）：仍失败 164，救回 24
- 完整搜索：仍失败 158，救回 30；搜索结论 found 30，none 158
- 随机状态：覆盖补位前各做法相同 188 / 188；覆盖补位本身不取随机数（mrv 补位后 = 原补位后 188 / 188）；类型分配结束时 dfs 与原版不同 0 次（后续各步按不同类型取随机数）
- 耗时（类型分配，微秒，中位）：原 23468；局部重选合计 135510（试 1 19，2 2，3 5，4 16，5 103，6 31，7 11，8 1 种）；完整搜索 57938
- 同种子成图：接上局部重选后第几次成图变了 18 根（5304：第 12 → 1 次、5306：第 7 → 6 次、5308：第 2 → 1 次、5310：第 10 → 5 次、5328：第 5 → 4 次、5329：第 5 → 1 次、5331：第 6 → 3 次、5332：第 3 → 2 次、5335：第 14 → 3 次、5336：第 5 → 1 次、5338：第 7 → 4 次、5344：第 3 → 2 次、5354：第 5 → 4 次、5356：第 6 → 2 次、5368：第 4 → 2 次、5369：第 2 → 1 次、5370：第 2 → 1 次、5372：第 2 → 1 次）；若改用完整搜索变了 22 根（5301：第 4 → 2 次、5304：第 12 → 1 次、5306：第 7 → 6 次、5308：第 2 → 1 次、5310：第 10 → 5 次、5326：第 7 → 5 次、5328：第 5 → 4 次、5329：第 5 → 1 次、5330：第 4 → 2 次、5331：第 6 → 3 次、5332：第 3 → 2 次、5335：第 14 → 3 次、5336：第 5 → 1 次、5338：第 7 → 4 次、5344：第 3 → 2 次、5354：第 5 → 4 次、5356：第 6 → 2 次、5362：第 3 → 1 次、5368：第 4 → 2 次、5369：第 2 → 1 次、5370：第 2 → 1 次、5372：第 2 → 1 次）

| 根 | 次 | 原拒因 | 原选点 | 配额后超距（rest/shop） | mrv 首个分歧 / 结果 | 撤回一次 | 完整搜索（节点）| dfs 选点 | 卡住的点 | 局部重选 |
|---|---|---|---|---|---|---|---|---|---|---|
| 5301 | 1 | coverage | r79 r24 r2 s10 | 26 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（18） | — | r:10 r:4 r:9 | 仍失败  |
| 5301 | 2 | coverage | r74 r2 r38 r19 s1 | 35 / 6 | 0 / 仍失败 coverage | 仍失败 | 救回 found（19） | r3 r37 r27 r74 s1 | r:11 r:11 r:11 | 仍失败  |
| 5301 | 3 | coverage | r29 r33 r74 r8 s13 | 32 / 14 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（51） | — | r:6 r:6 r:10 | 仍失败  |
| 5303 | 1 | coverage | r22 r86 r16 s2 | 40 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:2 r:2 r:7 | 仍失败  |
| 5303 | 2 | coverage | r75 r25 r14 s2 | 23 / 3 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（15） | — | r:8 r:8 r:23 | 仍失败  |
| 5303 | 3 | coverage | r5 r74 r24 s6 s17 | 33 / 24 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（16） | — | r:9 r:9 r:9 | 仍失败  |
| 5304 | 1 | coverage | r75 r23 r1 s10 | 21 / 10 | 0 / 仍失败 coverage | 救回 | 救回 found（9） | r24 r4 r75 s10 | r:2 r:2 r:2 | 救回 undo@1 |
| 5304 | 2 | coverage | r80 r5 r17 s48 | 24 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（17） | — | r:7 r:7 r:7 | 仍失败  |
| 5304 | 3 | coverage | r73 r4 s5 | 26 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（2） | — | r:3 | 仍失败  |
| 5304 | 4 | coverage | r13 r86 r22 s11 | 25 / 10 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（9） | — | r:10 r:10 r:10 | 仍失败  |
| 5304 | 5 | coverage | r21 r78 r10 s25 | 30 / 19 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（5） | — | r:8 r:8 r:8 | 仍失败  |
| 5304 | 6 | coverage | r86 r13 r22 s2 | 22 / 2 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（369） | — | r:16 r:14 r:13 | 仍失败  |
| 5304 | 7 | coverage | r80 r5 r69 s21 | 29 / 10 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（4） | — | r:5 r:5 r:5 | 仍失败  |
| 5304 | 8 | coverage | r83 r15 r23 s56 | 29 / 7 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:10 r:10 r:10 | 仍失败  |
| 5304 | 9 | coverage+isolated+reachable | r80 r14 r17 s1 s18 s40 | 30 / 10 | 0 / 仍失败 coverage+isolated+reachable | 仍失败 | 仍失败 none（1） | — | r:40 | 仍失败  |
| 5304 | 10 | coverage | r76 r11 r16 s9 | 23 / 14 | 0 / 救回  | 仍失败 | 救回 found（5） | r26 r1 r76 s9 | — | 救回 mrv |
| 5304 | 11 | coverage | r80 r1 r31 s46 s2 | 26 / 11 | 0 / 救回  | 救回 | 救回 found（7） | r76 r16 r20 r79 s24 s14 | — | 救回 mrv |
| 5305 | 1 | coverage | r13 r82 r19 s11 | 28 / 2 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（22） | — | r:10 r:3 r:1 | 仍失败  |
| 5305 | 2 | coverage | r73 r9 r26 s4 | 28 / 1 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（28） | — | r:11 r:11 r:11 | 仍失败  |
| 5306 | 1 | coverage | r14 r78 r27 s1 s20 | 30 / 15 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（7） | — | r:1 r:1 r:1 | 仍失败  |
| 5306 | 2 | coverage+isolated+reachable | r76 r17 r2 | 26 / 1 | 0 / 仍失败 coverage+isolated+reachable | 仍失败 | 仍失败 none（1） | — | r:66 | 仍失败  |
| 5306 | 3 | coverage | r72 r2 r48 s12 s20 | 23 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（5） | — | r:9 r:9 | 仍失败  |
| 5306 | 4 | coverage | r80 r14 r23 s8 | 27 / 10 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（41） | — | r:10 r:10 r:10 | 仍失败  |
| 5306 | 5 | coverage | r79 r21 r1 s2 | 28 / 11 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（25） | — | r:11 r:11 r:11 | 仍失败  |
| 5306 | 6 | coverage | r13 r77 r17 s11 | 28 / 7 | 0 / 仍失败 coverage | 救回 | 救回 found（10） | r77 r28 r1 s11 | r:1 r:1 r:1 | 救回 undo@0 |
| 5307 | 1 | coverage | r23 r78 r9 s5 | 31 / 5 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（25） | — | r:9 r:8 r:7 | 仍失败  |
| 5308 | 1 | coverage | r16 r78 r13 r68 s14 | 32 / 6 | 0 / 救回  | 救回 | 救回 found（5） | r29 r3 r78 s13 | — | 救回 mrv |
| 5310 | 1 | coverage | r78 r3 r28 s1 | 30 / 10 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（19） | — | r:1 r:1 r:12 | 仍失败  |
| 5310 | 2 | coverage | r79 r20 r9 s5 | 28 / 10 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:7 r:7 r:1 | 仍失败  |
| 5310 | 3 | coverage | r10 r76 r21 s9 | 30 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（7） | — | r:13 r:13 r:6 | 仍失败  |
| 5310 | 4 | coverage | r84 r10 r20 s11 | 25 / 4 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:2 r:2 r:2 | 仍失败  |
| 5310 | 5 | coverage | r23 r82 r16 r64 s1 | 32 / 5 | 1 / 仍失败 coverage | 救回 | 救回 found（10） | r24 r18 r82 s1 | r:8 r:8 r:8 | 救回 undo@0 |
| 5310 | 6 | coverage | r85 r3 r27 s10 | 17 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（22） | — | r:11 r:11 r:11 | 仍失败  |
| 5310 | 7 | coverage | r31 r42 r86 r1 s8 | 34 / 6 | 0 / 救回  | 仍失败 | 救回 found（6） | r29 r17 r39 r86 s8 | — | 救回 mrv |
| 5310 | 8 | coverage | r82 r12 r23 s1 | 24 / 3 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:12 r:12 r:12 | 仍失败  |
| 5310 | 9 | coverage | r74 r11 r18 s10 | 26 / 7 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（9） | — | r:3 r:3 r:3 | 仍失败  |
| 5311 | 1 | coverage | r37 r13 r84 r26 s1 s28 | 33 / 8 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（11） | — | r:5 r:5 r:5 | 仍失败  |
| 5312 | 1 | coverage | r87 r16 r22 s1 | 31 / 4 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:1 r:1 r:1 | 仍失败  |
| 5312 | 2 | coverage | r80 r3 s1 | 24 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（2） | — | r:5 | 仍失败  |
| 5313 | 1 | coverage | r77 r5 s4 | 37 / 3 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（4） | — | r:8 r:5 r:4 | 仍失败  |
| 5315 | 1 | coverage | r84 r26 r17 s10 | 27 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（7） | — | r:8 r:8 r:14 | 仍失败  |
| 5318 | 1 | coverage | r9 r77 r17 s2 | 31 / 1 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:6 r:6 r:6 | 仍失败  |
| 5318 | 2 | coverage | r80 r10 r20 r76 s6 | 31 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（598） | — | r:7 r:12 r:10 | 仍失败  |
| 5318 | 3 | coverage | r84 r1 r62 r79 s2 | 40 / 3 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（2） | — | r:1 | 仍失败  |
| 5318 | 4 | coverage | r75 r11 r15 s7 | 24 / 4 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（14） | — | r:10 r:10 r:10 | 仍失败  |
| 5318 | 5 | coverage | r3 r76 r25 s14 | 26 / 5 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（19） | — | r:7 r:7 r:1 | 仍失败  |
| 5320 | 1 | coverage | r33 r13 r78 r23 s46 | 28 / 6 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（60） | — | r:10 r:10 r:10 | 仍失败  |
| 5320 | 2 | coverage | r79 r24 r10 s7 | 25 / 7 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（20） | — | r:17 r:17 r:17 | 仍失败  |
| 5323 | 1 | coverage | r72 r14 r17 s3 s19 | 23 / 13 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:8 r:8 r:8 | 仍失败  |
| 5323 | 2 | coverage | r82 r25 r11 s6 | 25 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:9 r:9 r:9 | 仍失败  |
| 5324 | 1 | coverage | r71 r7 r16 s5 | 19 / 5 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（23） | — | r:10 r:10 r:10 | 仍失败  |
| 5324 | 2 | coverage+isolated+reachable | r8 r77 r18 s6 | 24 / 5 | 0 / 仍失败 coverage+isolated+reachable | 仍失败 | 仍失败 none（6） | — | r:11 r:10 r:9 | 仍失败  |
| 5325 | 1 | coverage | r41 r75 r1 s2 | 31 / 1 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（16） | — | r:10 r:10 r:10 | 仍失败  |
| 5325 | 2 | coverage | r25 r82 r15 s6 | 26 / 3 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（18） | — | r:14 r:14 r:9 | 仍失败  |
| 5326 | 1 | coverage | r12 r72 r23 s56 | 26 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（10） | — | r:9 r:9 r:9 | 仍失败  |
| 5326 | 2 | coverage | r21 r83 r1 r65 s13 s19 s43 | 29 / 11 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（12） | — | r:1 r:1 r:1 | 仍失败  |
| 5326 | 3 | coverage | r82 r6 r18 s3 | 24 / 3 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（29） | — | r:5 r:16 r:4 | 仍失败  |
| 5326 | 4 | coverage | r77 r10 r30 s7 s18 | 27 / 17 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（14） | — | r:3 r:3 r:2 | 仍失败  |
| 5326 | 5 | coverage | r17 r87 r23 s1 | 25 / 12 | 0 / 仍失败 coverage | 仍失败 | 救回 found（9） | r6 r33 r87 s1 | r:15 r:15 r:15 | 仍失败  |
| 5326 | 6 | coverage | r76 r8 r57 s3 | 25 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（3） | — | r:2 r:2 | 仍失败  |
| 5327 | 1 | coverage | r76 r11 r20 r85 s32 s4 | 36 / 18 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（18） | — | r:10 r:9 r:9 | 仍失败  |
| 5327 | 2 | coverage | r82 r26 r2 r69 s8 s17 | 30 / 10 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（14） | — | r:3 r:3 r:3 | 仍失败  |
| 5327 | 3 | coverage | r80 r27 r6 s38 s10 | 30 / 16 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（12） | — | r:9 r:7 r:6 | 仍失败  |
| 5327 | 4 | coverage | r74 r6 s7 | 21 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（2） | — | r:8 | 仍失败  |
| 5327 | 5 | coverage | r76 r12 s1 | 22 / 1 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（4） | — | r:1 r:1 r:1 | 仍失败  |
| 5327 | 6 | coverage | r83 r4 r25 s5 | 25 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（20） | — | r:3 r:3 r:3 | 仍失败  |
| 5328 | 1 | coverage | r21 r76 r4 r72 s9 | 36 / 15 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（1） | — | r:48 | 仍失败  |
| 5328 | 2 | coverage | r85 r8 s12 | 24 / 8 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（4） | — | r:8 r:8 r:8 | 仍失败  |
| 5328 | 3 | coverage | r79 r1 r25 s7 | 20 / 7 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（11） | — | r:9 r:9 r:1 | 仍失败  |
| 5328 | 4 | coverage | r73 r11 r22 s5 | 25 / 8 | 0 / 救回  | 救回 | 救回 found（5） | r16 r24 r73 s5 | — | 救回 mrv |
| 5329 | 1 | coverage | r14 r23 r33 r76 | 23 / 0 | 0 / 救回  | 仍失败 | 救回 found（5） | r76 r17 r40 r7 | — | 救回 mrv |
| 5329 | 2 | coverage | r90 r7 r31 s12 | 28 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:7 r:7 r:7 | 仍失败  |
| 5329 | 3 | coverage | r1 r73 r21 s14 | 30 / 5 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（22） | — | r:12 r:12 r:12 | 仍失败  |
| 5329 | 4 | coverage | r80 r20 r1 s2 | 26 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（15） | — | r:4 r:4 r:6 | 仍失败  |
| 5330 | 1 | coverage | r81 r16 r22 s3 | 27 / 14 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（20） | — | r:8 r:8 r:8 | 仍失败  |
| 5330 | 2 | coverage | r27 r46 r86 r3 s31 | 30 / 14 | 0 / 仍失败 coverage | 仍失败 | 救回 found（10） | r25 r47 r13 r86 s31 | r:1 r:1 r:1 | 仍失败  |
| 5330 | 3 | coverage | r73 r29 r1 s40 | 22 / 16 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:2 r:2 r:2 | 仍失败  |
| 5331 | 1 | coverage | r76 r2 r20 s3 | 31 / 4 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（17） | — | r:12 r:8 r:12 | 仍失败  |
| 5331 | 2 | coverage | r79 r12 r20 | 20 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（31） | — | r:14 r:13 r:12 | 仍失败  |
| 5331 | 3 | coverage | r83 r25 r13 s14 | 33 / 14 | 0 / 救回  | 仍失败 | 救回 found（5） | r24 r13 r83 s14 | — | 救回 mrv |
| 5331 | 4 | coverage | r19 r74 r8 s1 | 25 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（19） | — | r:4 r:2 r:4 | 仍失败  |
| 5331 | 5 | coverage | r75 r29 r1 s8 | 21 / 12 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（27） | — | r:7 r:7 r:7 | 仍失败  |
| 5332 | 1 | coverage | r82 r5 s26 | 21 / 13 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（3） | — | r:1 r:7 | 仍失败  |
| 5332 | 2 | coverage | r22 r80 r1 r71 s6 s16 | 26 / 14 | 0 / 救回  | 救回 | 救回 found（7） | r71 r16 r7 r80 s42 s6 | — | 救回 mrv |
| 5333 | 1 | coverage+reachable | r79 r1 r21 s2 s43 s24 | 21 / 9 | 0 / 仍失败 coverage+reachable | 仍失败 | 仍失败 none（1） | — | r:43 | 仍失败  |
| 5334 | 1 | coverage | r77 r5 r24 s3 | 25 / 7 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（151） | — | r:13 r:13 r:13 | 仍失败  |
| 5334 | 2 | coverage | r71 r26 r6 s7 | 19 / 4 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（12） | — | r:10 r:10 r:10 | 仍失败  |
| 5334 | 3 | coverage+zone_missing | r80 r8 r28 s7 | 24 / 8 | 0 / 仍失败 coverage+zone_missing | 仍失败 | 仍失败 none（19） | — | r:11 r:11 r:11 | 仍失败  |
| 5334 | 4 | coverage | r75 r15 r19 r70 s11 | 28 / 14 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（61） | — | r:8 r:8 r:4 | 仍失败  |
| 5335 | 1 | coverage | r71 r5 r25 s1 | 23 / 3 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（22） | — | r:14 r:13 r:12 | 仍失败  |
| 5335 | 2 | coverage | r1 r76 r22 | 19 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:13 r:13 r:13 | 仍失败  |
| 5335 | 3 | coverage | r77 r15 r17 s1 | 38 / 6 | 0 / 救回  | 救回 | 救回 found（5） | r17 r12 r77 s1 | — | 救回 mrv |
| 5335 | 4 | coverage | r3 r28 r56 r79 s11 s22 | 22 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:1 r:11 r:11 | 仍失败  |
| 5335 | 5 | coverage | r23 r85 r2 r79 s6 | 41 / 12 | 1 / 仍失败 coverage | 仍失败 | 救回 found（14） | r78 r83 r26 r2 s6 | r:1 r:1 r:1 | 仍失败  |
| 5335 | 6 | coverage | r79 r18 r6 s1 s22 | 28 / 13 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（10） | — | r:13 r:4 r:13 | 仍失败  |
| 5335 | 7 | coverage | r75 r16 r6 | 22 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（11） | — | r:1 r:1 r:1 | 仍失败  |
| 5335 | 8 | coverage | r33 r90 r5 s2 | 28 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（17） | — | r:9 r:7 r:6 | 仍失败  |
| 5335 | 9 | coverage | r27 r72 r8 s1 | 17 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（19） | — | r:10 r:9 r:10 | 仍失败  |
| 5335 | 10 | coverage | r74 r19 r14 s11 | 23 / 4 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:15 r:15 r:15 | 仍失败  |
| 5335 | 11 | coverage | r20 r72 r8 r44 s1 | 35 / 4 | 0 / 救回  | 救回 | 救回 found（6） | r17 r8 r45 r72 s1 | — | 救回 mrv |
| 5335 | 12 | coverage | r79 r6 r32 s2 | 20 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（25） | — | r:9 r:5 r:8 | 仍失败  |
| 5336 | 1 | coverage | r42 r18 r87 r29 s10 | 32 / 11 | 0 / 救回  | 仍失败 | 救回 found（6） | r18 r29 r41 r87 s10 | — | 救回 mrv |
| 5336 | 2 | coverage | r80 r29 r17 s16 | 23 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（15） | — | r:11 r:10 r:10 | 仍失败  |
| 5336 | 3 | coverage | r74 r12 s11 | 22 / 8 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（3） | — | r:11 r:11 | 仍失败  |
| 5336 | 4 | coverage | r80 r22 r14 s1 | 24 / 7 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（10） | — | r:1 r:1 r:1 | 仍失败  |
| 5337 | 1 | coverage | r72 r9 r17 s10 | 21 / 14 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:9 r:9 r:9 | 仍失败  |
| 5337 | 2 | coverage+zone_missing | r81 r28 r2 s14 | 26 / 11 | 0 / 仍失败 coverage+zone_missing | 仍失败 | 仍失败 none（15） | — | r:1 r:1 r:1 | 仍失败  |
| 5337 | 3 | coverage | r78 r23 r2 s9 | 28 / 11 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（33） | — | r:12 r:11 r:10 | 仍失败  |
| 5338 | 1 | coverage+isolated+reachable | r29 r79 r7 r75 s13 | 25 / 13 | 0 / 仍失败 coverage+isolated+reachable | 仍失败 | 仍失败 none（7） | — | r:5 r:5 r:5 | 仍失败  |
| 5338 | 2 | coverage | r79 r13 r82 s11 | 39 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（4） | — | r:12 r:12 r:12 | 仍失败  |
| 5338 | 3 | coverage | r71 r4 r22 s9 s17 | 25 / 10 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（11） | — | r:7 r:6 r:4 | 仍失败  |
| 5338 | 4 | coverage | r74 r7 r17 s1 | 20 / 1 | 0 / 救回  | 救回 | 救回 found（5） | r13 r22 r74 s1 | — | 救回 mrv |
| 5338 | 5 | coverage+isolated+reachable | r9 r32 r80 r34 s23 s65 | 28 / 11 | 0 / 仍失败 coverage+isolated+reachable | 仍失败 | 仍失败 none（1） | — | r:65 | 仍失败  |
| 5338 | 6 | coverage | r71 r4 r25 | 21 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（18） | — | r:1 r:1 r:1 | 仍失败  |
| 5341 | 1 | coverage | r79 r10 r29 s1 | 21 / 1 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（42） | — | r:7 r:7 r:7 | 仍失败  |
| 5341 | 2 | coverage | r44 r3 r84 r25 s54 s13 | 32 / 33 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（133） | — | r:1 r:1 r:1 | 仍失败  |
| 5342 | 1 | coverage | r25 r7 r80 s11 | 22 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（15） | — | r:8 r:8 r:8 | 仍失败  |
| 5344 | 1 | coverage | r73 r28 r6 s27 | 18 / 13 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（16） | — | r:16 r:12 r:16 | 仍失败  |
| 5344 | 2 | coverage | r77 r20 r1 s4 | 21 / 10 | 0 / 仍失败 coverage | 救回 | 救回 found（28） | r1 r21 r77 s4 | r:13 r:13 r:13 | 救回 undo@1 |
| 5345 | 1 | coverage | r73 r12 r24 s4 | 24 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（12） | — | r:10 r:10 r:9 | 仍失败  |
| 5345 | 3 | coverage | r26 r5 r75 s13 | 27 / 10 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（28） | — | r:16 r:4 r:4 | 仍失败  |
| 5345 | 4 | coverage | r78 r16 r24 s1 | 31 / 4 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（25） | — | r:14 r:14 r:14 | 仍失败  |
| 5345 | 5 | coverage | r24 r79 r2 s3 | 36 / 16 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（16） | — | r:11 r:3 r:2 | 仍失败  |
| 5345 | 6 | coverage | r26 r87 r1 s5 | 25 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（14） | — | r:5 r:5 r:18 | 仍失败  |
| 5345 | 7 | coverage | r85 r14 r27 s42 | 29 / 15 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（11） | — | r:9 r:9 r:11 | 仍失败  |
| 5349 | 1 | coverage | r83 r13 r21 s4 | 23 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:1 r:1 r:1 | 仍失败  |
| 5350 | 1 | coverage | r19 r84 r10 r81 s13 | 30 / 8 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（17） | — | r:10 r:5 r:10 | 仍失败  |
| 5351 | 1 | coverage | r86 r32 r5 s36 | 29 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（5） | — | r:4 r:4 r:73 | 仍失败  |
| 5351 | 2 | coverage | r25 r83 r1 s3 | 30 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（23） | — | r:14 r:10 r:9 | 仍失败  |
| 5351 | 3 | coverage | r81 r25 r1 s15 | 23 / 5 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（32） | — | r:11 r:10 r:8 | 仍失败  |
| 5351 | 4 | coverage | r71 r23 r3 s4 | 23 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（15） | — | r:14 r:14 r:11 | 仍失败  |
| 5354 | 1 | coverage | r30 r85 r4 r82 s5 | 31 / 5 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（55） | — | r:13 r:13 r:12 | 仍失败  |
| 5354 | 2 | coverage | r79 r5 r16 s6 | 20 / 1 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（27） | — | r:12 r:12 r:12 | 仍失败  |
| 5354 | 3 | coverage | r84 r10 r20 s6 | 22 / 5 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（19） | — | r:4 r:4 r:4 | 仍失败  |
| 5354 | 4 | coverage | r75 r26 r1 s3 | 33 / 1 | 0 / 救回  | 救回 | 救回 found（5） | r27 r6 r74 s1 | — | 救回 mrv |
| 5356 | 1 | coverage | r12 r76 r18 s9 | 22 / 7 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:9 r:9 r:9 | 仍失败  |
| 5356 | 2 | coverage | r83 r16 r19 s3 | 21 / 4 | 0 / 救回  | 仍失败 | 救回 found（5） | r19 r14 r83 s3 | — | 救回 mrv |
| 5356 | 3 | coverage | r72 r16 r21 s2 | 23 / 12 | 0 / 仍失败 coverage | 仍失败 | 救回 found（13） | r4 r29 r72 s2 | r:12 r:12 r:5 | 仍失败  |
| 5356 | 4 | coverage | r27 r73 r8 s4 | 28 / 2 | 0 / 救回  | 仍失败 | 救回 found（5） | r29 r9 r73 s4 | — | 救回 mrv |
| 5356 | 5 | coverage | r17 r27 r84 | 31 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（19） | — | r:10 r:10 r:10 | 仍失败  |
| 5359 | 1 | coverage | r32 r82 r9 s35 s8 | 31 / 20 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（13） | — | r:19 r:18 r:17 | 仍失败  |
| 5359 | 2 | coverage | r75 r5 r53 s6 | 29 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（8） | — | r:8 r:8 r:3 | 仍失败  |
| 5359 | 3 | coverage | r73 r13 r17 s44 | 22 / 13 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（10） | — | r:7 r:6 r:7 | 仍失败  |
| 5360 | 1 | coverage | r79 r2 r24 s44 s3 | 22 / 22 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（43） | — | r:17 r:17 r:1 | 仍失败  |
| 5360 | 2 | coverage | r39 r19 r82 r9 s3 s29 | 33 / 13 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（76） | — | r:25 r:7 r:4 | 仍失败  |
| 5360 | 3 | coverage | r74 r1 | 17 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（4） | — | r:9 r:9 r:9 | 仍失败  |
| 5362 | 1 | coverage | r81 r20 r3 s19 | 26 / 5 | 0 / 仍失败 coverage | 仍失败 | 救回 found（20） | r19 r4 r81 s33 | r:5 r:5 r:37 | 仍失败  |
| 5362 | 2 | coverage | r85 r13 r19 s26 | 30 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（5） | — | r:2 r:2 r:2 | 仍失败  |
| 5364 | 1 | coverage | r27 r83 r15 r78 s6 | 47 / 10 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（80） | — | r:7 r:7 r:7 | 仍失败  |
| 5364 | 2 | coverage | r21 r75 r10 s23 s1 | 34 / 13 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（12） | — | r:9 r:9 r:4 | 仍失败  |
| 5365 | 1 | coverage | r85 r17 r24 s9 | 25 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（18） | — | r:10 r:8 r:10 | 仍失败  |
| 5365 | 2 | coverage+isolated+reachable | r79 r30 r4 s1 s46 | 28 / 10 | 0 / 仍失败 coverage+isolated+reachable | 仍失败 | 仍失败 none（1） | — | r:46 | 仍失败  |
| 5367 | 1 | coverage | r6 r81 r20 s7 | 31 / 18 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:3 r:3 r:3 | 仍失败  |
| 5368 | 1 | coverage | r21 r74 r10 r71 | 24 / 0 | 3 / 仍失败 coverage | 仍失败 | 仍失败 none（33） | — | r:14 r:13 r:13 | 仍失败  |
| 5368 | 2 | coverage | r77 r11 r29 s8 | 25 / 1 | 0 / 救回  | 救回 | 救回 found（5） | r14 r24 r77 s8 | — | 救回 mrv |
| 5368 | 3 | coverage | r83 r26 r7 s12 | 20 / 4 | 0 / 救回  | 救回 | 救回 found（5） | r9 r30 r83 s12 | — | 救回 mrv |
| 5369 | 1 | coverage | r31 r74 r10 s41 | 28 / 9 | 0 / 救回  | 仍失败 | 救回 found（5） | r29 r2 r74 s41 | — | 救回 mrv |
| 5370 | 1 | coverage | r85 r7 r28 s5 | 28 / 7 | 0 / 救回  | 救回 | 救回 found（5） | r23 r13 r85 s5 | — | 救回 mrv |
| 5372 | 1 | coverage | r77 r20 r11 s4 | 22 / 3 | 0 / 仍失败 coverage | 救回 | 救回 found（8） | r21 r14 r77 s4 | r:11 r:11 | 救回 undo@1 |
| 5374 | 2 | coverage | r5 r30 r84 s4 | 20 / 8 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:4 r:3 r:3 | 仍失败  |
| 5375 | 1 | coverage | r82 r5 r51 s8 s20 | 33 / 20 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（9） | — | r:9 r:8 r:8 | 仍失败  |
| 5377 | 1 | coverage | r72 r17 r12 s9 | 21 / 6 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（22） | — | r:9 r:9 r:5 | 仍失败  |
| 5377 | 2 | coverage+zone_missing | r78 r18 r7 s19 | 23 / 5 | 0 / 仍失败 coverage+zone_missing | 仍失败 | 仍失败 none（7） | — | r:6 r:6 r:2 | 仍失败  |
| 5377 | 3 | coverage | r78 r29 r6 s8 | 25 / 7 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（37） | — | r:13 r:13 r:12 | 仍失败  |
| 5377 | 4 | coverage | r14 r86 r21 s56 | 32 / 28 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（30） | — | r:10 r:10 r:10 | 仍失败  |
| 5377 | 5 | coverage | r78 r24 r3 s52 | 23 / 15 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（11） | — | r:12 r:11 r:9 | 仍失败  |
| 5377 | 6 | coverage | r78 r17 r27 s28 | 32 / 14 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（21） | — | r:1 r:1 r:1 | 仍失败  |
| 5377 | 7 | coverage | r85 r1 s5 | 20 / 2 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（4） | — | r:1 r:1 r:1 | 仍失败  |
| 5377 | 8 | coverage | r20 r86 r16 s1 s28 | 33 / 9 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（16） | — | r:12 r:12 r:12 | 仍失败  |
| 5377 | 9 | coverage | r80 r31 r1 r76 s13 s20 | 41 / 20 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（203） | — | r:11 r:13 r:11 | 仍失败  |
| 5377 | 10 | coverage | r19 r87 r13 s1 | 31 / 1 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（18） | — | r:1 r:1 r:1 | 仍失败  |
| 5377 | 11 | coverage | r84 r3 | 26 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（2） | — | r:5 | 仍失败  |
| 5377 | 12 | coverage | r25 r84 r16 s41 | 32 / 25 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（19） | — | r:14 r:14 r:14 | 仍失败  |
| 5377 | 13 | coverage | r12 r85 r33 s13 | 29 / 16 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（31） | — | r:16 r:15 r:14 | 仍失败  |
| 5377 | 14 | coverage+isolated+reachable | r7 r18 r68 r83 s2 | 15 / 11 | 0 / 仍失败 coverage+isolated+reachable | 仍失败 | 仍失败 none（274） | — | s:68 s:68 s:68 | 仍失败  |
| 5377 | 15 | coverage | r78 r23 r2 s9 | 21 / 14 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（26） | — | r:8 r:8 r:8 | 仍失败  |
| 5377 | 16 | coverage | r85 r11 r21 r75 s13 | 32 / 5 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（11） | — | r:13 r:13 r:13 | 仍失败  |
| 5377 | 17 | coverage | r94 r17 s7 | 32 / 10 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（3） | — | r:1 r:1 | 仍失败  |
| 5378 | 1 | coverage | r83 r11 r20 s41 s1 | 26 / 13 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（28） | — | r:3 r:3 r:3 | 仍失败  |
| 5378 | 2 | coverage | r30 r77 r5 s1 | 25 / 6 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（14） | — | r:12 r:5 r:12 | 仍失败  |
| 5378 | 3 | coverage | r72 r5 r45 s1 | 21 / 4 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（3） | — | r:13 r:13 | 仍失败  |
| 5378 | 4 | coverage | r20 r78 r10 s8 | 25 / 10 | 1 / 仍失败 coverage | 仍失败 | 仍失败 none（11） | — | r:13 r:12 r:12 | 仍失败  |
| 5378 | 5 | coverage | r11 r73 r19 r70 s5 | 31 / 3 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（1） | — | r:38 | 仍失败  |
| 5378 | 6 | coverage | r34 r88 r3 s1 | 37 / 16 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（188） | — | r:3 r:3 r:3 | 仍失败  |
| 5378 | 7 | coverage | r80 r8 r19 r49 | 25 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（11） | — | r:8 r:8 r:8 | 仍失败  |
| 5378 | 8 | coverage | r79 r6 r26 s25 | 22 / 9 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（4） | — | r:4 r:4 | 仍失败  |
| 5379 | 1 | coverage | r81 r15 r19 s2 | 21 / 5 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（23） | — | r:12 r:12 r:12 | 仍失败  |
| 5379 | 2 | coverage | r85 r4 r31 r53 r81 s19 | 36 / 14 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（34） | — | r:5 r:5 r:14 | 仍失败  |

## medium（80 根，8.3 秒）

- 原版与带记录的生成器整次一致（最终图、尝试次数）：80 / 80 根
- 覆盖被拒的尝试 8 次；原贪心重放与原图最终类型、拒因一致 8 次
- 原拒因：coverage 6，coverage+extract_band 2
- mrv：仍失败 7，转成其他拒因 1
- 撤回一次（各选点里最好的）：仍失败 7，转成其他拒因 1
- 局部重选（mrv → 撤回）：仍失败 7，转成其他拒因 1
- 完整搜索：仍失败 7，转成其他拒因 1；搜索结论 found 1，none 7
- 随机状态：覆盖补位前各做法相同 8 / 8；覆盖补位本身不取随机数（mrv 补位后 = 原补位后 8 / 8）；类型分配结束时 dfs 与原版不同 0 次（后续各步按不同类型取随机数）
- 耗时（类型分配，微秒，中位）：原 8979；局部重选合计 19956（试 2 7，3 1 种）；完整搜索 10802
- 同种子成图：接上局部重选后第几次成图变了 0 根；若改用完整搜索变了 0 根

| 根 | 次 | 原拒因 | 原选点 | 配额后超距（rest/shop） | mrv 首个分歧 / 结果 | 撤回一次 | 完整搜索（节点）| dfs 选点 | 卡住的点 | 局部重选 |
|---|---|---|---|---|---|---|---|---|---|---|
| 5306 | 1 | coverage | r1 | 2 / 0 | 无 / 仍失败 coverage | 仍失败 | 仍失败 none（3） | — | r:2 r:2 | 仍失败  |
| 5308 | 1 | coverage | r34 | 4 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（1） | — | r:6 | 仍失败  |
| 5334 | 1 | coverage | r36 | 4 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（1） | — | r:4 | 仍失败  |
| 5344 | 1 | coverage | r8 | 3 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（4） | — | r:8 r:8 r:8 | 仍失败  |
| 5349 | 1 | coverage+extract_band | r32 | 10 / 0 | 0 / 转成其他拒因 extract_band | 转成其他拒因 | 转成其他拒因 found（3） | r29 r37 | — | 转成其他拒因  |
| 5349 | 3 | coverage | r39 r4 | 5 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（1） | — | r:12 | 仍失败  |
| 5358 | 1 | coverage+extract_band | r1 | 3 / 0 | 无 / 仍失败 coverage+extract_band | 仍失败 | 仍失败 none（2） | — | r:2 | 仍失败  |
| 5358 | 2 | coverage | r39 | 8 / 0 | 0 / 仍失败 coverage | 仍失败 | 仍失败 none（1） | — | r:8 | 仍失败  |

## 两轮隔离重放（large 5377，各自新建生成器与配置副本）

- 覆盖被拒 17 / 17 次；orig、mrv、dfs 的选点、结果与结束随机状态逐次相同：是
- 正式配置的覆盖、禁止相邻在跑完后未变：是

## 小图遍举（300 张，6～11 点；覆盖 rest 2 / shop 3，rest–rest、shop–shop 不许相邻，rest ≤ 3、shop ≤ 2，危险度 2 不放不算）

- 完整搜索与子集暴力结论一致：300 / 300（暴力跳过 0，搜索预算耗尽 0）
- 有解 287 张，真无解 13 张；有解里原贪心没找到 34 张，最少候选优先没找到 7 张
- 原贪心漏掉的图（种子 / 点数 / 暴力项数 / mrv 找到）：5/11/16/是；13/9/12/是；30/11/14/是；31/10/16/是；33/6/8/是；39/10/16/是；40/6/6/否；48/9/16/是；55/10/14/是；74/11/16/否；83/7/8/是；91/6/8/否；96/11/20/是；108/11/18/是；110/7/8/是；114/11/16/否；137/11/14/是；139/10/14/是；160/11/18/是；168/11/12/是；176/11/16/是；191/11/18/是；194/9/14/是；199/8/6/是；205/10/14/是；227/8/6/是；232/11/14/是；233/6/6/是；234/11/18/是；251/11/16/是
