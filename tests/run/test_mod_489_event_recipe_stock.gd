extends RefCounted
## MOD-489：事件判断配方齐备时实际能用的原料。真开一局，RecipeReady 正反两支走 option_state，对照独立账。
## 正式配方：poisoned_knife（knife + poison_vial）、fuse_twin_blades（knife ×2）。

const K := preload("res://core/run/mod_489/mod489_keys.gd")
const B := preload("res://core/run/mod_489/mod489_bench.gd")


static func _agree(t: TestCase, label: String, b: Mod489Bench, want: bool) -> Dictionary:
	var h := b.host()
	var o := b.own()
	t.eq([h.ready, h.ok, h.ok_missing], [o.ready, o.ready, not o.ready], label + "：宿主与独立账一致（正支 = 齐、退路 = 不齐）")
	t.eq(h.ready, want, label + "：齐 = %s" % str(want))
	return {"h": h, "o": o}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


## 空容器、差一件、恰好、分在两处
static func run_counts(t: TestCase) -> void:
	var b := B.make(&"poisoned_knife")
	var r := _agree(t, "空容器", b, false)
	t.eq([r.h.why, r.h.why_missing], ["原料还没凑齐", ""], "正支说明「原料还没凑齐」，退路可选")
	b.put("knife", "board")
	_agree(t, "差一件（只有匕首）", b, false)
	b.put("poison_vial", "ground")
	r = _agree(t, "分在棋盘与地上两处，恰好", b, true)
	t.eq(r.h.why_missing, "原料已经凑齐了", "退路锁住：「原料已经凑齐了」")
	b.dispose()


## 重复需求：两把匕首；锁定后解锁
static func run_repeat_lock(t: TestCase) -> void:
	var b := B.make(&"fuse_twin_blades")
	var k1 := b.put("knife", "board")
	_agree(t, "需要两把，只有一把", b, false)
	var k2 := b.put("knife", "ground")
	_agree(t, "两把，一处一把", b, true)
	k2.set_locked(true)
	var r := _agree(t, "锁住其中一把", b, false)
	t.eq(r.o.rows[0].locked, 1, "独立账：锁住的一把单列")
	k2.set_locked(false)
	_agree(t, "解锁后", b, true)
	t.check(k1 != null, "第一把在")
	b.dispose()


## 同族替代：赐福版匕首顶普通版
static func run_family(t: TestCase) -> void:
	var b := B.make(&"poisoned_knife")
	var fam: Array = b.run.items.variants_of(&"knife").filter(func(id: StringName) -> bool: return id != &"knife")
	t.check(not fam.is_empty(), "匕首有赐福版（%s）" % str(fam))
	b.put(String(fam[0]), "board")
	b.put("poison_vial", "board")
	_agree(t, "赐福匕首 + 毒药", b, true)
	var c := B.make(&"fuse_twin_blades")
	c.put(String(fam[0]), "board")
	c.put("knife", "ground")
	_agree(t, "赐福匕首 + 普通匕首合双刃", c, true)
	b.dispose()
	c.dispose()


## 缺配方：正支永远不过、退路永远可选
static func run_missing_recipe(t: TestCase) -> void:
	var b := B.make(&"m489_no_such_recipe")
	b.put("knife", "board")
	var r := _agree(t, "缺配方", b, false)
	t.eq([r.o.found, r.h.ok_missing], [false, true], "独立账标未找到；退路照样可选")
	b.dispose()


## 堆数与实例数：实表无可堆叠的重复需求，在隔离副本里给一把匕首人为写堆数 2
static func run_stack_vs_instance(t: TestCase) -> void:
	var b := B.make(&"fuse_twin_blades")
	var k := b.put("knife", "board")
	k.set_stack(2)
	var r := _agree(t, "一件堆数 2（隔离副本，人为写入）", b, false)
	t.eq([r.o.rows[0].instances, r.o.rows[0].stacks], [1, 2], "按实例算 1 件（堆数 2 不顶两件）")
	b.dispose()


## 开窗后移走一件再选：退路仍可用，预查不消耗物品
static func run_take_then_choose(t: TestCase) -> void:
	var b := B.make(&"poisoned_knife")
	var k := b.put("knife", "board")
	b.put("poison_vial", "board")
	var before := b.host()
	t.eq([before.ok, before.ok_missing], [true, false], "开窗时齐：正支可选、退路锁")
	var again := b.host()
	t.eq(again.count, before.count, "反复预查不消耗物品（%d 件）" % before.count)
	b.take(k)
	var h := _agree(t, "移走匕首后", b, false)
	t.eq(h.h.ok_missing, true, "退路重新可选")
	t.eq(b.run.events.choose(0), false, "正支已不能选")
	t.eq(b.run.events.choose(1), true, "退路选得上")
	t.eq(b.run.storage.items().size() + b.run.board.items().size(), before.count - 1, "只少了移走的那件，选退路不扣物品")
	b.dispose()


## 明细关：宿主结果不变；两轮隔离重放
static func run_off_replay(t: TestCase) -> void:
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: 2}]:
		var b := B.make(&"fuse_twin_blades", raw)
		b.put("knife", "board")
		b.put("knife", "ground").set_locked(true)
		outs.append(b.host())
		t.eq(b.own().is_empty(), not raw.is_empty(), "明细 %s" % str(raw))
		b.dispose()
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔宿主结果一致")
	var reps: Array = []
	for _n in 2:
		var b := B.make(&"poisoned_knife")
		b.put("knife", "ground")
		b.put("poison_vial", "board")
		reps.append(JSON.stringify([b.host(), b.own()]))
		b.dispose()
	t.eq(reps[0], reps[1], "两轮隔离重放逐字一致")
