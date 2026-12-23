# 12 月 17 日 · 逃跑、开战、识破与偷取的候选配测

**发现借势开关失效。** [MOD-58 缺件实测](#lean58)中，明确关闭借势后一次闪避仍回复 3 点耐力。仅在候选演练确认。

四组齐件副本通过 247、262、139、328 项断言，合计 976 项，包含重复执行的公共套件。只验证旧模块可在指定组合中一起运行。尚未验证新接线和正式实局，不能用作修复放行。

**游戏行为。** 第五组只给 MOD-56 补 MOD-30，不装 31、53。用正常 open 创建演练，背包供选拒且原状态不变，迎战与偷袭均能开战，实持与乘机加成均为 0。余量分别为 3 和 2，同号再发只读。这两条路径未复现开战中断。

**测试问题。** 同一副本原套退出 1。[`_absent` 第 47 行](https://github.com/oZlUche/packsoudc/blob/b68733b2f88b466af9deb3adc820d4abafbaa3d3/tests/run/test_mod_56_ambush_seize.gd#L44-L57) 用仅含 fights 的字典试探缺件。此时 30 在，go 继续读 s51 报错，后续读 ok 再报错。run_absent 又把 30 在等同于 53 在，其他用例继续期待正常持牌。须分开判定，补真实开局，保留全配套的持牌断言。[交检验线](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#partial56)。

**预期负例。** 缺持牌来源时拒绝供选符合设计。脚本错误、断言失败均属异常。二次截取调用栈时 head 提前关闭管道，grep 提示 Broken pipe，单独的开局脚本退出 0。

**未覆盖。** 未运行全量、图形、双语、真人、正式存档、跨版迁移或恶意损坏状态。缺件探针仅核本次输入、普通路线和同号重放，未测抢先、锁内全部路径或完整生命周期。

<a id="inputs"></a>
## 版本与取件

| PR | 头提交 | 角色 |
|---|---|---|
| [#1907](https://github.com/oZlUche/packsoudc/pull/1907) | [87135603f0d2b4c942d5cee99271bea92e67a28a](https://github.com/oZlUche/packsoudc/commit/87135603f0d2b4c942d5cee99271bea92e67a28a) | collab/mod-48-escape-menu-r1 |
| [#1856](https://github.com/oZlUche/packsoudc/pull/1856) | [a7f159cd49ccab660bd8b9a57a8c188c7689979d](https://github.com/oZlUche/packsoudc/commit/a7f159cd49ccab660bd8b9a57a8c188c7689979d) | collab/mod-30-action-choice-r1 |
| [#1859](https://github.com/oZlUche/packsoudc/pull/1859) | [53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b](https://github.com/oZlUche/packsoudc/commit/53e42e932ec24a9e5e3c91a06ae2a34b9ab2009b) | collab/mod-31-action-ledger-r1 |
| [#1906](https://github.com/oZlUche/packsoudc/pull/1906) | [b68733b2f88b466af9deb3adc820d4abafbaa3d3](https://github.com/oZlUche/packsoudc/commit/b68733b2f88b466af9deb3adc820d4abafbaa3d3) | collab/mod-56-ambush-seize-r1 |
| [#1900](https://github.com/oZlUche/packsoudc/pull/1900) | [b385c2639cc514f44fe8feca9bf998bbf5d03130](https://github.com/oZlUche/packsoudc/commit/b385c2639cc514f44fe8feca9bf998bbf5d03130) | collab/mod-53-seize-hit-r1 |
| [#1902](https://github.com/oZlUche/packsoudc/pull/1902) | [3206884c99393f5352fce9d4d269011b2435600b](https://github.com/oZlUche/packsoudc/commit/3206884c99393f5352fce9d4d269011b2435600b) | collab/mod-54-scurry-growth-r1 |
| [#1908](https://github.com/oZlUche/packsoudc/pull/1908) | [0a7082228fcee687e08c1f7132476ab37c948a40](https://github.com/oZlUche/packsoudc/commit/0a7082228fcee687e08c1f7132476ab37c948a40) | collab/mod-57-choice-pool-r1 |
| [#1866](https://github.com/oZlUche/packsoudc/pull/1866) | [3fd39e475b9a1c72592ef3c0443328251bf9a266](https://github.com/oZlUche/packsoudc/commit/3fd39e475b9a1c72592ef3c0443328251bf9a266) | collab/mod-28-theft-pool-r1 |

按下表每行建立独立目录和独立 HOME、XDG 目录。用 git archive 从起点取 assets、core、data、project.godot、tools、tests、ui，复用导入资源缓存，再依次补入配件 PR 变更中的 core 与 tests 文件（各自 mod_N 目录和 test_mod_N_* 及 UID）。#1856 另取 core/run/faith/ 下 p07_action_choice、p07_action_choice_practice，#1859 另取 p07_action_ledger、p07_action_ledger_cards、p07_action_ledger_practice，均取 .gd 与 .gd.uid。同名文件比较一致才保留起点版本，61、64 的 p07_action_choice 与 UID 相同。无配件写回仓库。

| 日志组 | 起点 | 补入 | 测试过滤参数 | 退出码 |
|---|---|---|---|---|
| 60 | #1907 | #1856、#1859 | `test_mod_48 test_mod_26 test_mod_30 test_mod_31 test_layering` | 导入 0，测试 0 |
| 61 | #1906 | #1856、#1859、#1900 | `test_mod_56 test_mod_51 test_mod_53 test_mod_41 test_mod_30 test_mod_31 test_layering` | 导入 0，测试 0 |
| 62 | #1902 | #1859 | `test_mod_54 test_mod_38 test_mod_31 test_layering` | 导入 0，测试 0 |
| 63 | #1908 | #1856、#1859、#1866 | `test_mod_57 test_mod_50 test_mod_42 test_mod_28 test_mod_30 test_mod_31 test_layering` | 导入 0，测试 0 |
| 64（缺件对照） | #1906 | #1856 | `test_mod_56 test_mod_51 test_mod_30 test_mod_41 test_layering` | 导入 0，测试 1 |

使用 Godot 4.7.1 stable。逐组执行 `godot --path 目录 --headless --import` 和 `godot --path 目录 --headless --script res://tests/run_tests.gd -- 过滤参数`。64 为日志组号。另在该组写临时 probe.gd，执行 `godot --path 目录 --headless --script res://probe.gd`。

```gdscript
extends SceneTree

func _initialize():
	var cfg := Mod56Config.from({})
	var ok := Mod56Keys.present() and not Mod56Keys.has53()
	for act in ["fight", "ambush"]:
		var s: Dictionary = Mod56Start.open("slot1","trip1",cfg)["state"]
		var pick := Mod56Start.offer(s,cfg,"up")
		var it := Mod56Start.look(s,cfg,act)
		var g := Mod56Start.go(s,cfg,it,"r1")
		var r: Dictionary = g.res
		var again := Mod56Start.go(g.state,cfg,it,"r1")
		var cost := int(act == "ambush")
		var row := [act,pick.ok,pick.state == s,g.ok,r.held,r.cost,r.left,r.fight.left,r.fight.first_wait,again.res.replay,again.state == g.state]
		print(row)
		ok = ok and row == [act,false,true,true,0,cost,3-cost,140 if cost else 200,0,true,true]
	quit(0 if ok else 1)
```

### 复跑调用栈节选与探针输出

```text
grep: write error: Broken pipe
SCRIPT ERROR: Invalid access to property or key 's51' on a base object of type 'Dictionary'.
          at: go (res://core/run/mod_56/mod56_start.gd:135)
              [0] go (res://core/run/mod_56/mod56_start.gd:135)
              [1] _absent (res://tests/run/test_mod_56_ambush_seize.gd:47)
              [2] run_copies (res://tests/run/test_mod_56_ambush_seize.gd:68)
              [3] _invoke (res://tests/run_tests.gd:103)
              [4] _initialize (res://tests/run_tests.gd:166)
SCRIPT ERROR: Invalid access to property or key 'ok' on a base object of type 'Dictionary'.
          at: _absent (res://tests/run/test_mod_56_ambush_seize.gd:47)
              [0] _absent (res://tests/run/test_mod_56_ambush_seize.gd:47)
              [1] run_copies (res://tests/run/test_mod_56_ambush_seize.gd:68)
              [2] _invoke (res://tests/run_tests.gd:103)
              [3] _initialize (res://tests/run_tests.gd:166)
SCRIPT ERROR: Invalid access to property or key 's51' on a base object of type 'Dictionary'.
          at: go (res://core/run/mod_56/mod56_start.gd:135)
              [0] go (res://core/run/mod_56/mod56_start.gd:135)
              [1] _absent (res://tests/run/test_mod_56_ambush_seize.gd:47)
              [2] run_fight (res://tests/run/test_mod_56_ambush_seize.gd:107)
              [3] _invoke (res://tests/run_tests.gd:103)
              [4] _initialize (res://tests/run_tests.gd:166)
SCRIPT ERROR: Invalid access to property or key 'ok' on a base object of type 'Dictionary'.
          at: _absent (res://tests/run/test_mod_56_ambush_seize.gd:47)
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

["fight", false, true, true, 0, 0, 3, 200, 0, true, true]
["ambush", false, true, true, 0, 1, 2, 140, 0, true, true]
```

### 首次执行的错误前十行与各套末尾节选

```text
4.7.1.stable.official.a13da4feb
61 identical core/run/faith/p07_action_choice.gd
61 identical core/run/faith/p07_action_choice.gd.uid
64 identical core/run/faith/p07_action_choice.gd
64 identical core/run/faith/p07_action_choice.gd.uid
60 import=0
60 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_48、test_mod_26、test_mod_30、test_mod_31、test_layering」的套件：5 个
最慢套件（仅计方法执行时间）
  6801.0 ms  12 项  res://tests/test_layering.gd
  677.0 ms  57 项  res://tests/run/test_mod_30_action_choice.gd
  82.9 ms  49 项  res://tests/run/test_mod_48_escape_menu.gd
  32.1 ms  63 项  res://tests/run/test_mod_26_chaos.gd
  8.1 ms  66 项  res://tests/run/test_mod_31_ledger.gd
跳过 0，未覆盖 0

======================================================
通过  247 项断言，5 个套件，耗时 7948 ms
======================================================
61 import=0
61 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_56、test_mod_51、test_mod_53、test_mod_41、test_mod_30、test_mod_31、test_layering」的套件：7 个
最慢套件（仅计方法执行时间）
  7254.0 ms  12 项  res://tests/test_layering.gd
  651.9 ms  57 项  res://tests/run/test_mod_30_action_choice.gd
  419.6 ms  40 项  res://tests/run/test_mod_56_ambush_seize.gd
  96.1 ms  33 项  res://tests/run/test_mod_51_ambush_start.gd
  87.8 ms  23 项  res://tests/run/test_mod_53_seize_hit.gd
跳过 0，未覆盖 0

======================================================
通过  262 项断言，7 个套件，耗时 9019 ms
======================================================
62 import=0
62 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_54、test_mod_38、test_mod_31、test_layering」的套件：4 个
最慢套件（仅计方法执行时间）
  6868.6 ms  12 项  res://tests/test_layering.gd
  13.8 ms  30 项  res://tests/run/test_mod_54_scurry_growth.gd
  8.3 ms  66 项  res://tests/run/test_mod_31_ledger.gd
  3.6 ms  31 项  res://tests/run/test_mod_38_rat.gd
跳过 0，未覆盖 0

======================================================
通过  139 项断言，4 个套件，耗时 7197 ms
======================================================
63 import=0
63 exit=0
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

只跑含「test_mod_57、test_mod_50、test_mod_42、test_mod_28、test_mod_30、test_mod_31、test_layering」的套件：7 个
最慢套件（仅计方法执行时间）
  7137.6 ms  12 项  res://tests/test_layering.gd
  645.7 ms  57 项  res://tests/run/test_mod_30_action_choice.gd
  108.8 ms  53 项  res://tests/run/test_mod_42_theft_turn.gd
  77.5 ms  39 项  res://tests/run/test_mod_57_choice_pool.gd
  67.4 ms  46 项  res://tests/run/test_mod_50_theft_ledger.gd
跳过 0，未覆盖 0

======================================================
通过  328 项断言，7 个套件，耗时 8611 ms
======================================================
64 import=0
64 exit=1
SCRIPT ERROR: Invalid access to property or key 's51' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'ok' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 's51' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'ok' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 's51' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'ok' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'fresh' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 's51' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 'ok' on a base object of type 'Dictionary'.
SCRIPT ERROR: Invalid access to property or key 's51' on a base object of type 'Dictionary'.
      期望: 2
      实际: 0
  ✗ [MOD-56 · 普通迎战：满血起步、不扣、按实际先后手与实持结算乘机] 迎战：付 0、余 3、敌 200、先动敌、份数照实持；关偷袭不挡迎战；不进 MOD-41 记录、不作偷袭对照
      期望: [[0, [], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [0, ["combat.wait_hit"], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [0, ["action.ambush"], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [1, [], true, 0, 3, "fight", 200, 0, "foe", 1, true, 0, {  }], [1, ["combat.wait_hit"], true, 0, 3, "fight", 200, 0, "foe", 1, false, 0, {  }], [1, ["action.ambush"], true, 0, 3, "fight", 200, 0, "foe", 1, true, 0, {  }], [2, [], true, 0, 3, "fight", 200, 0, "foe", 2, true, 0, {  }], [2, ["combat.wait_hit"], true, 0, 3, "fight", 200, 0, "foe", 2, false, 0, {  }], [2, ["action.ambush"], true, 0, 3, "fight", 200, 0, "foe", 2, true, 0, {  }]]
      实际: [[0, [], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [0, ["combat.wait_hit"], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [0, ["action.ambush"], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [1, [], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [1, ["combat.wait_hit"], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [1, ["action.ambush"], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [2, [], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [2, ["combat.wait_hit"], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }], [2, ["action.ambush"], true, 0, 3, "fight", 200, 0, "foe", 0, false, 0, {  }]]
  ✗ [MOD-56 · 开战即锁背包；同号重发按首次回执；换敌拒；拒单不扣不开战] 战中同号重发：首次回执（关键后也不重算），不扣、不开战
      期望: [true, true, 4, true]
      实际: [true, true, 0, true]
  ✗ [MOD-56 · 开战即锁背包；同号重发按首次回执；换敌拒；拒单不扣不开战] 回到背包：升级机会照开，拿第二份
      期望: [true, true, 2]
      实际: [false, false, 0]
  ✗ [MOD-56 · 开战即锁背包；同号重发按首次回执；换敌拒；拒单不扣不开战] 换牌后同号：仍按首次回执（1 份 +4），余次不变
      期望: [true, 1, 4, 2]
      实际: [true, 0, 0, 2]
  ✗ [MOD-56 · 两次读回：账本、演练、开战回执、战斗锁、键（含坏值）；读回后同号重放] 读回一致：锁仍在、两份、坏值按关
      期望: [true, "r1", 2, "invalid"]
      实际: [true, "r1", 0, "invalid"]
======================================================
```

<a id="lean58"></a>
## MOD-58 缺假退配件的对照

用 [#1909](https://github.com/oZlUche/packsoudc/pull/1909) [8a4f5dc031fc32fd029ea12f923e47d710f5abf1](https://github.com/oZlUche/packsoudc/commit/8a4f5dc031fc32fd029ea12f923e47d710f5abf1) 作起点。按上表方法只补 #1859 的 31 和账本，不补 34。导入退出 0。过滤参数为 `test_mod_58 test_mod_54 test_mod_38 test_mod_31 test_layering`。原套退出 1。另开同版目录，把下列脚本保存为 probe.gd，运行同一无头脚本命令，退出 0，仅打印观测。

**游戏问题。** 从普通升级取得一份借势，普通开战，耐力 4/10，轻步一份，敌方命中判定掷 0。默认开时闪避回到 7。明确关与非法值都应保持 4，实测也到 7。[缺件分支](https://github.com/oZlUche/packsoudc/blob/8a4f5dc031fc32fd029ea12f923e47d710f5abf1/core/run/mod_58/mod58_fight.gd#L117-L122)直接把持有份数写进 plan.lean，未过滤关闭状态。未证实正式实局存在相同路径。

**测试问题。** 原套 148 项中失败 2 项。run_absent 假定缺 34 即缺账本，错误期待开局、普通开战被拒。这两项未断言借势回耐。**预期负例**为假退请求拒绝 mod58:mod34_absent。未测 34 恢复、开发覆盖、跨版本或真人。请[检验线独立复现](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#lean58)。

```gdscript
extends SceneTree

func _initialize():
	var on := Mod58Config.from({})
	var s: Dictionary = Mod58Fight.open("slot1","trip1",on)["state"]
	s = Mod58Fight.offer(s,on,"up0")["state"]
	s = Mod58Fight.pick(s,on,"up0","momentum","pk0")["state"]
	for raw in [{},{"dodge.lean":false},{"dodge.lean":"bad"}]:
		var cfg := Mod58Config.from(raw)
		var b := Mod58Fight.begin(s,cfg,"F1",{"choice":"plain"},true,{"stamina":4,"stamina_max":10,"light":1})
		var bf := Mod58Fight.begin(s,cfg,"F1",{"choice":"feint"},true)
		var r := Mod58Fight.send(b.state,"F1",{"side":"foe","id":"P","t":30,"kind":"hit","segments":1,"loss":6,"roll":0})
		print([raw,Mod58Keys.has34(),Mod58Fight.lean_held(s),cfg.lean_on(),bf.why,b.ok,b.res.plan,r.state.s54.fights.F1.state.stamina])
	quit()
```

探针依次输出原始设置、有无 34、持牌数、lean_on、假退拒因、普通开战结果、方案和事件后耐力。

```text
4.7.1.stable.official.a13da4feb
Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

[{  }, false, 1, true, "mod58:mod34_absent", true, { "stamina": 4, "stamina_max": 10, "light": 1, "feint": false, "lean": 1 }, 7]
[{ "dodge.lean": false }, false, 1, true, "mod58:mod34_absent", true, { "stamina": 4, "stamina_max": 10, "light": 1, "feint": false, "lean": 1 }, 7]
[{ "dodge.lean": "bad" }, false, 1, true, "mod58:mod34_absent", true, { "stamina": 4, "stamina_max": 10, "light": 1, "feint": false, "lean": 1 }, 7]
4.7.1.stable.official.a13da4feb
65 import=0
65 exit=1
最慢套件（仅计方法执行时间）
  7056.7 ms  12 项  res://tests/test_layering.gd
  13.6 ms  30 项  res://tests/run/test_mod_54_scurry_growth.gd
  9.5 ms  66 项  res://tests/run/test_mod_31_ledger.gd
  3.4 ms  31 项  res://tests/run/test_mod_38_rat.gd
  0.5 ms  9 项  res://tests/run/test_mod_58_scurry_feint.gd
跳过 0，未覆盖 0

======================================================
失败  2 / 148 项断言未通过，另有 0 项未覆盖
------------------------------------------------------
  ✗ [MOD-58 · 账本 / MOD-31 / MOD-34 不在：只拒不写] 开局拒
      期望: [false, "mod54:mod31_absent"]
      实际: [true, ""]
  ✗ [MOD-58 · 账本 / MOD-31 / MOD-34 不在：只拒不写] 开战拒，不写
      期望: [false, true, 0]
      实际: [true, false, 0]
======================================================
失败  2 / 148 项断言未通过，另有 0 项未覆盖
  ✗ [MOD-58 · 账本 / MOD-31 / MOD-34 不在：只拒不写] 开局拒
  ✗ [MOD-58 · 账本 / MOD-31 / MOD-34 不在：只拒不写] 开战拒，不写
```
