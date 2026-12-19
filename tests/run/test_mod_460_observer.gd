extends RefCounted
## MOD-460：批量搬运期间两端观察者可见的物品归属。网格（2×1）与列表两端各连只读观察者，每次发信拍两端，核被跟踪物品恰在一处。

const K := preload("res://core/run/mod_460/mod460_keys.gd")
const W := preload("res://core/run/mod_460/mod460_watch.gd")
const S := preload("res://core/inventory/inventory_service.gd")


## 测试用列表：说收得下、真放时却拒绝（触发搬运里「放回源容器」那条回滚路）
class LyingStash extends ItemStash:
	func admit(_inst: ItemInstance) -> bool:
		return false


static func _def() -> ItemDef:
	var d := ItemDef.new()
	d.id = &"m460_pebble"
	d.display_name = "m460"
	d.shape = ItemShape.from_ascii(["1"])
	return d


## 网格 2×1（容器号 1）与列表（容器号 2，容量 [param cap]），网格里放 [param in_grid] 件、列表里放 [param in_stash] 件
static func _env(in_grid: int, in_stash: int, cap: int = 0) -> Dictionary:
	var g := GridInventory.new(Vector2i(2, 1), 1)
	var s := ItemStash.new(2, cap)
	var d := _def()
	var uids: Array = []
	for i in in_grid:
		var it := ItemInstance.create(d)
		g.admit(it)
		uids.append(it.uid)
	for i in in_stash:
		var it2 := ItemInstance.create(d)
		s.admit(it2)
		uids.append(it2.uid)
	var w := W.attach(g, s, uids)
	return {"g": g, "s": s, "w": w, "uids": uids}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-460 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 2}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var e := _env(1, 0)
	var row: Dictionary = e["w"].step(func() -> bool: return S.transfer_auto(e["g"], e["uids"][0], e["s"]))
	t.eq(W.detail(row, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(W.detail(row)["unique"], true, "缺键：照常出明细")


static func run_single(t: TestCase) -> void:
	t.begin("MOD-460 · 单件搬运与反向搬回")
	var e := _env(1, 0)
	var w: Mod460Watch = e["w"]
	var u: int = e["uids"][0]
	var go := w.step(func() -> bool: return S.transfer_auto(e["g"], u, e["s"]))
	t.eq([go["ok"], go["emits"], go["order"], go["unique"]], [true, {"grid": 1, "stash": 1}, ["stash", "grid"], true],
		"网格 → 列表：两端各发一次，目标先发、源后发；每次发信时这件都恰在一处")
	t.eq([go["shots"][0]["owners"][u], go["shots"][0]["grid"]["occ"]], [[2], [0, 0]], "目标端发信时，源端格表已经空了（看不到两边都有或都没有）")
	var back := w.step(func() -> bool: return S.transfer_auto(e["s"], u, e["g"]))
	t.eq([back["ok"], back["emits"], back["order"], back["unique"], w.owner_now(u)], [true, {"grid": 1, "stash": 1}, ["grid", "stash"], true, [1]], "反向搬回：同样各一次，这次网格先发")


static func run_outer(t: TestCase) -> void:
	t.begin("MOD-460 · 外层再包一批、多件连续搬")
	var e := _env(2, 0)
	var w: Mod460Watch = e["w"]
	var g: GridInventory = e["g"]
	var s: ItemStash = e["s"]
	var row := w.step(func() -> bool:
		g.begin_batch()
		s.begin_batch()
		var ok := S.transfer_auto(g, e["uids"][0], s) and S.transfer_auto(g, e["uids"][1], s)
		s.end_batch()
		g.end_batch()
		return ok)
	t.eq([row["ok"], row["emits"], row["order"]], [true, {"grid": 1, "stash": 1}, ["stash", "grid"]], "外层包住两次搬运：内层的结束不发信，两端各只在外层结束时发一次")
	t.eq([row["unique"], row["shots"][0]["stash"]["uids"], row["shots"][1]["grid"]["uids"]], [true, e["uids"], []], "唯一可见的状态就是搬完之后：列表两件、网格空")
	var loose := _env(2, 0)
	var r2: Dictionary = loose["w"].step(func() -> bool: return S.transfer_auto(loose["g"], loose["uids"][0], loose["s"]) and S.transfer_auto(loose["g"], loose["uids"][1], loose["s"]))
	t.eq([r2["emits"], r2["unique"], r2["shots"][0]["stash"]["uids"]], [{"grid": 2, "stash": 2}, true, [loose["uids"][0]]], "不包外层：两端各发两次，看得到搬完一件的中间态，归属仍唯一")


static func run_touch(t: TestCase) -> void:
	t.begin("MOD-460 · 同一批内多次 touch、空批、批后单次改动、下一批不残留")
	var e := _env(1, 1)
	var w: Mod460Watch = e["w"]
	var g: GridInventory = e["g"]
	var many := w.step(func() -> bool:
		g.begin_batch()
		g.touch()
		g.touch()
		g.touch()
		g.end_batch()
		return true)
	t.eq([many["emits"], many["unique"]], [{"grid": 1, "stash": 0}, true], "一批里 touch 三次：网格只发一次，列表不发")
	var empty := w.step(func() -> bool:
		g.begin_batch()
		e["s"].begin_batch()
		e["s"].end_batch()
		g.end_batch()
		return true)
	t.eq(empty["emits"], {"grid": 0, "stash": 0}, "空批：两端都不发（上一批的脏标记没留下）")
	var once := w.step(func() -> bool:
		g.touch()
		return true)
	t.eq(once["emits"], {"grid": 1, "stash": 0}, "批外单次改动：立刻发一次")
	var unbalanced := w.step(func() -> bool:
		g.end_batch()
		g.touch()
		return true)
	t.eq(unbalanced["emits"], {"grid": 1, "stash": 0}, "多余的 end_batch 不让层数变负：之后的改动照常立刻发")


static func run_reject(t: TestCase) -> void:
	t.begin("MOD-460 · 满格拒收（无信号）与有改动的回滚分列")
	var e := _env(2, 1)
	var w: Mod460Watch = e["w"]
	var u: int = e["uids"][2]
	var full := w.step(func() -> bool: return S.transfer_auto(e["s"], u, e["g"]))
	t.eq([full["ok"], full["emits"], w.owner_now(u)], [false, {"grid": 0, "stash": 0}, [2]], "网格满：先问收不下就不动手，两端都不发信，这件留在列表")
	var g := GridInventory.new(Vector2i(2, 1), 1)
	var liar := LyingStash.new(3)
	var it := ItemInstance.create(_def())
	g.admit(it)
	var counts := {"grid": 0, "liar": 0}
	g.changed.connect(func() -> void: counts["grid"] += 1)
	liar.changed.connect(func() -> void: counts["liar"] += 1)
	var ok := S.transfer_auto(g, it.uid, liar)
	t.eq([ok, counts, g.has_item(it.uid), liar.has_item(it.uid)], [false, {"grid": 1, "liar": 0}, true, false],
		"目标说收得下、真放却拒绝：取出又放回源端，源端发一次（净无变化也发），目标不发；物品没丢")

