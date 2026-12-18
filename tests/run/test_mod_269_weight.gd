extends RefCounted
## MOD-269：包内减重与总重取整差异。铁矿（每格 3）整件在百宝囊（减重 ×0.5）、在小包、跨两包、移出；
## 同一件重复命中同条规则只算一次、命中多条相加；包本身 0 重；奇数格轻物（解毒包 1 格）在百宝囊里四舍五入；
## 逐件取整之和不等于总重的例子以原版总重为准；换包后刷新；读取不改原实例。

const K := preload("res://core/run/mod_269/mod269_keys.gd")
const M := preload("res://core/run/mod_269/mod269_weight.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _put(board: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, rot: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), rot)
	board.place(inst, at, rot)
	return inst


## 百宝囊 (0,0) 3×2、小包 (3,0) 2×2；a 在百宝囊、b 在小包、x 横跨两包
static func _board(db: ItemDatabase) -> Array:
	var board := GridInventory.new(Vector2i(6, 4), 1, true)
	var bag := _put(board, db, &"treasure_satchel", Vector2i(0, 0))
	_put(board, db, &"bag_small", Vector2i(3, 0))
	var a := _put(board, db, &"iron_ore", Vector2i(0, 0))
	var b := _put(board, db, &"iron_ore", Vector2i(4, 0))
	var x := _put(board, db, &"iron_ore", Vector2i(2, 1), 1)
	return [board, a, b, x, bag]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-269 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: [true]}) == {"on": false, "why": "bad_value"}, "数组：只停这一项")


static func run_places(t: TestCase) -> void:
	t.begin("MOD-269 · 整件入包、小包、跨包、移出、包本身")
	var db := _db()
	var s := _board(db)
	var board: GridInventory = s[0]
	var ra := M.item(s[1], board)
	var rb := M.item(s[2], board)
	var rx := M.item(s[3], board)
	var rbag := M.item(s[4], board)
	t.check(ra["base"] == 6 and ra["bag"] == "treasure_satchel" and ra["bag_mult"] == 0.5 and ra["in_bag"] == 3 and ra["matches"], "百宝囊：6 × 0.5 = 3")
	t.check(rb["bag"] == "bag_small" and rb["in_bag"] == 6 and rb["matches"], "小包：6")
	t.check(rx["bag"] == "" and rx["in_bag"] == 6 and rx["matches"], "跨两包：不减，6")
	t.check(rbag["is_bag"] and rbag["base"] == 0 and rbag["shown"] == 0, "包本身 0 重")
	var a: ItemInstance = s[1]
	var dump := JSON.stringify(a.to_dict())
	board.remove(a.uid)
	board.place(a, Vector2i(0, 2), 0)
	var moved := M.item(a, board)
	t.check(moved["bag"] == "" and moved["in_bag"] == 6 and moved["matches"], "移出百宝囊后刷新：6")
	t.check(JSON.stringify(a.to_dict()).replace("\"origin\":[0,2]", "\"origin\":[0,0]") == dump, "读取不改实例（只有挪动改了位置）")


static func run_rules(t: TestCase) -> void:
	t.begin("MOD-269 · 标签规则：同条重复命中只算一次、多条相加；实例加重、摞数、倍率")
	var db := _db()
	var s := _board(db)
	var board: GridInventory = s[0]
	var dup := [{"tags": ["mineral", "material"], "percent": -20}]
	var r1 := M.item(s[2], board, dup)
	t.check(r1["pct"] == -20 and r1["shown"] == roundi(6 * 0.8) and r1["matches"], "同条两个标签都命中：只算一次 -20%%（%s）" % r1["shown"])
	var two := [{"tags": ["mineral"], "percent": -20}, {"tags": ["nature"], "percent": -30}]
	var r2 := M.item(s[2], board, two)
	t.check(r2["pct"] == -50 and r2["shown"] == 3 and r2["matches"], "两条都命中：相加 -50%%")
	var a: ItemInstance = s[1]
	a.state[ItemInstance.WEIGHT_ADD_KEY] = 1
	a.set_stack(3)
	a.state[ItemWeight.WEIGHT_MULT_KEY] = 1.5
	var r3 := M.item(a, board)
	t.check(r3["add"] == 1 and r3["stack"] == 3 and r3["after_inst"] == roundi(21 * 1.5) and r3["in_bag"] == roundi(roundi(21 * 1.5) * 0.5) and r3["matches"], "(6+1)×3=21 ×1.5→%d，再 ×0.5→%d" % [r3["after_inst"], r3["in_bag"]])


static func run_gap(t: TestCase) -> void:
	t.begin("MOD-269 · 逐件取整之和不等于总重：以原版总重为准")
	var db := _db()
	var board := GridInventory.new(Vector2i(6, 4), 1, true)
	_put(board, db, &"treasure_satchel", Vector2i(0, 0))
	var kits: Array = []
	for i in 3:
		kits.append(_put(board, db, &"antidote_kit", Vector2i(i, 0)))
	t.check(kits.all(func(k: ItemInstance) -> bool: return board.has_item(k.uid)), "三个 1 格解毒包都放进百宝囊")
	var rules := [{"tags": ["remedy"], "percent": -50}]
	var w := M.whole(board, rules)
	var each: Array = (w["rows"] as Array).filter(func(r: Dictionary) -> bool: return not r["is_bag"]).map(func(r: Dictionary) -> Array: return [r["in_bag"], r["exact"], r["shown"]])
	t.check(each.all(func(e: Array) -> bool: return e == [1, 0.5, 1]), "每件：1 格轻物 1 重，百宝囊 ×0.5 四舍五入仍 1，再 -50%% = 0.5 → 显示 1（%s）" % [each])
	t.check(w["shown_sum"] == 3 and w["total"] == 2 and w["gap"] == 1 and is_equal_approx(float(w["exact_sum"]), 1.5), "逐件之和 3，原版总重 round(1.5) = 2，差 1")
	t.check(w["total"] == ItemWeight.total_scaled(board, rules), "总重就是原版 total_scaled")
	var plain := M.whole(board)
	t.check(plain["gap"] == 0 and plain["total"] == ItemWeight.total(board), "没有规则：逐件之和 = 总重")
	t.check(M.whole(board, rules, {K.KEY: false}) == {"on": false, "why": "set"} and M.whole(board, rules, {K.KEY: 1}) == {"on": false, "why": "bad_value"}, "关 / 坏值：只给开关结果")


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-269 · 换包后刷新；两轮存读")
	var db := _db()
	var s := _board(db)
	var board: GridInventory = s[0]
	board.remove((s[3] as ItemInstance).uid)     # 跨包那件先拿走：百宝囊撤掉后它会悬空
	var before := M.whole(board)
	var bag: ItemInstance = s[4]
	var inner: ItemInstance = s[1]
	board.remove(inner.uid)
	board.remove(bag.uid)
	_put(board, db, &"bag_small", Vector2i(0, 0))
	board.place(inner, Vector2i(0, 0), 0)
	var after := M.whole(board)
	var ra: Array = (after["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["uid"] == inner.uid)
	t.check(ra[0]["bag"] == "bag_small" and ra[0]["in_bag"] == 6 and int(after["total"]) == int(before["total"]) + 3, "百宝囊换成小包：这件 3 → 6，总重 +3")
	var back := GridInventory.from_dict(JSON.parse_string(JSON.stringify(GridInventory.from_dict(JSON.parse_string(JSON.stringify(board.to_dict())), db).to_dict())), db)
	var w2 := M.whole(back)
	t.check([w2["total"], w2["shown_sum"]] == [after["total"], after["shown_sum"]], "两轮存读：总重与逐件之和一样")
