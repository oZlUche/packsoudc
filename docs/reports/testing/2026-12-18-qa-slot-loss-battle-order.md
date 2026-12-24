# 12 月 18 日 · 删档失败、实物保全与双战复核

[QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#probe-2093) · main 556dd13ef · 宿主 [#1838](https://github.com/oZlUche/packsoudc/pull/1838) `c986f411a8bd9e5204ff26a802deb6fc55b8dfbd`。Godot 4.7.1.stable.official.a13da4feb。仅临时副本及隔离测试存档，各候选独立运行。未合流、未阶段放行。

## P1 MOD-198 · 开新档与删除

[菜单和保护模块对照](evidence/2026-12-18-qa-slot-loss-battle-order/slots.txt) · [#2097](https://github.com/oZlUche/packsoudc/pull/2097) `90772b3823d12517d5b6e34e84cbde1fd12734f4`

1. 两位各放一把刀，原位 111 金改到 999，第二位 222。回主菜单打开 SlotsScreen。仅在测试目录临时撤写权限，连续两次调用当前位删除回调。预期未删除时保留原档及内存，提示失败。实际返回 false / true，内存归零，原件哈希未变，磁盘仍 999 金和刀。恢复写权限，执行与 Esc 相同的 to_main_menu，再读原件变成 **0 金、0 件**。非当前位删失败也误报成功，但两份原件均保留。正常删除后主文件不存在。只在明确确认删除后复现，无证据表明无操作自动清档。
2. 原位写入临时路径被目录占用，点空位新建按钮的 pressed，仍切到第二位并开局，第一位读回 111，正常对照 999。目标空位不能写则已切位、无新档、未开局。对已有档直接调用 new_game_in 时删除受阻也返回 true，原件仍在。此覆盖调用未证明可通过菜单触发，已有档显示读取和删除。
3. 同样故障输入调用 Mod198Slots，原档写失败 source_write_failed，删除失败 not_removed，保留原位 999 金和刀。目标写失败 not_created，未开局但当前位已变成 2。建议删除核实成功再清内存，创建失败恢复原位及设置，实际接入后复验。未模拟断电或逐文件部分删除的真实设备场景。MOD-207 读取按钮另验。

## 物品去向

[实物脚本和套件](evidence/2026-12-18-qa-slot-loss-battle-order/items.txt)

- MOD-206 [#2109](https://github.com/oZlUche/packsoudc/pull/2109) `266acdfab6988791b4603b55d3ad7defcdbcb962`。存入 2×2 旧板绷带 UID 410～413，100 金。读回有待处理物，直接 GameFlow.begin 未拒绝，按出发逻辑清空旧板。另恢复旧档，将 4 件绷带、35 金、局号 qa206 的构造结果交 MetaState.absorb。写失败后内存 135 金和新件 500～503，磁盘仍 100 金和原四件。重新读旧档重试后磁盘 135 金、仓库 0 件、新板 4 件，原四件不在。重复同局不再加钱。八件未守恒仅证实于人工并存输入，未复现自然旧版玩家双板路径。建议提交前核齐去向，无法全收时保留原板。候选套件验证不完整时拒绝提交。
- MOD-197 [#2094](https://github.com/oZlUche/packsoudc/pull/2094) `558a04bced8a1461b920e5b4d91d1bf90418619b`。候选沿用宿主实装，默认容量 0 不限，包和刀可原位归还。人工包架限 1 并先塞满，原包离板后无去向，刀进仓库。人工 2×1 原板腾空后另塞满、仓库 1×1 也满，归还损失两件 ale。留空对照无损。候选验证拒收留板、冲突撤回。未证明正常取消整理能造成容量限制或二次填满。

## MOD-186 · [#2093](https://github.com/oZlUche/packsoudc/pull/2093) `0a653db94366b7349f3d6cd111fd434367a8a4e4`

[路线和落盘核对](evidence/2026-12-18-qa-slot-loss-battle-order/battle.txt) · [单项失败对照](evidence/2026-12-18-qa-slot-loss-battle-order/retry.txt)

沿 #2075 路线，free_mode 进阶三、标准装具、种子 5、测试生命 10000，2→12→13→4→5→6→16→26→34。追踪开关各写一次，再各用两个独立读进程续玩重存。两组均 5 胜、135 金、19 件。直接读落盘 JSON 核对统计和回放顺序均为 12 普通、13 精英、4 普通、34 猎手、34 精英，五场均胜。34 两场追踪 ID 相同，序号 4、5 不同。重发第 2 场仍为 2/2/2，秒杀用一次，1 胜、0 回放、0 统计。

统计写失败、单关统计或回放、旧档未开账由套件覆盖。另用同名目录阻断 002.json，胜场/回放/统计变 2/1/2，无回放收据。解除后重报两次均 2/2/2。核 b77cf1542 后 MOD-175 四处旧键预期变更，接线后检验宿主不再生成旧键，旧键兼容改用构造输入，未使用真实历史局档。

开启追踪的路线写进程打印 save=true 后 **134**，四个读进程均 0。单独回放失败探针默认设置打印两次成功补写后也为 134，禁用追踪对照 0。功能结果可复核，异常退出未解决，原因未定。

## MOD-199 · [#2105](https://github.com/oZlUche/packsoudc/pull/2105) `10878239bdf56d5dcf28ea09af0bb2a5cde3241f`

[三组路线和套件](evidence/2026-12-18-qa-slot-loss-battle-order/scaling.txt)。按提交中的独立工具运行，种子 4242，测试生命 1000000、构造难度，走图后两次新建 GameFlow 续玩至核心。全开预览和编译 2.10 / 1.25，首次敌方开火 0.480 秒。关首领速度 2.10 / 1.00，首次 0.600 秒。关首领生命 1.50 / 1.25，首次 0.480 秒。均实际获胜。仅该头有效，非平衡验收。

## 复现与退出

证据按 ===== 分段，脚本放相应副本根目录。每组独立 HOME、XDG 数据、设置、缓存，连续写读组复用本组目录。命令前缀 timeout 135 godot --headless --path <副本>。五个候选 --import 均 0。以下套件均退出 0，跳过 0，未覆盖 0，仅限过滤范围。

| PR | -s res://tests/run_tests.gd -- 后的过滤词 | 断言 |
|---|---|---|
| #2093 | test_mod_186_battle_record test_mod_175_battle_identity | 83 |
| #2105 | test_mod_171_scaling test_mod_199_resume_scaling | 164 |
| #2097 | test_mod_198_slot_replace | 37 |
| #2094 | test_mod_197_stash_return | 45 |
| #2109 | test_mod_206_extraction_board | 32 |

```
1838 -s res://<replaceqa|boardqa>.gd
2097 -s res://guard.gd
2094 -s res://rackqa.gd
2093 -s res://check93.gd -- route <on|off> <writ|read>
2093 -s res://check93.gd -- <smite|repeat> off writ
2093 -s res://<replayfail|rfoff>.gd
2105 -s res://tools/mod_199_route.gd -- <on|speedoff|bossoff>
```

除两次 134 外探针均 0。writ 为非 read 写入分支。python3 verify93.py 在两组 HOME 上级执行，退出 0。重复结算告警及写入阻断为负向输入，另有退出时 ObjectDB、RID 和资源残留。未跑阶段全量、全套自动图形、真人及实机。
