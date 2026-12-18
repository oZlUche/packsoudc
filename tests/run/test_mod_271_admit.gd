extends RefCounted
## MOD-271：跨包物品的材质与标签准入。药水带（只收药 / 食物，竖 3 格）在 (0,0)，小包（无限制 2×2）在 (1,0)，猎袋（收兽材 / 皮革，竖 3×2）在 (3,0)。
## 跨两包仅一格压到拒收包、材质命中、任一标签命中、无限制包、旋转、禁格、未覆盖、出界、忽略自身；逐位置与原入口比；换包、换物后重算。

const K := preload("res://core/run/mod_271/mod271_keys.gd")
const M := preload("res://core/run/mod_271/mod271_admit.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _put(g: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, rot: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), rot)
	g.place(inst, at, rot)
	return inst


static func _board(db: ItemDatabase) -> GridInventory:
	var g := GridInventory.new(Vector2i(6, 4), 1, true)
	_put(g, db, &"belt_potion", Vector2i(0, 0))
	_put(g, db, &"bag_small", Vector2i(1, 0))
	_put(g, db, &"hunting_bag", Vector2i(3, 0))
	return g


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-271 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: "x"}) == {"on": false, "why": "bad_value"}, "字符串：只停这一项")


static func run_cases(t: TestCase) -> void:
	t.begin("MOD-271 · 各种落点：结论、拒收的包、命中条目，并与原入口一致")
	var db := _db()
	var g := _board(db)
	var ore := db.get_def(&"iron_ore")
	var ale := db.get_def(&"ale")
	var kit := db.get_def(&"antidote_kit")
	var bracer := db.get_def(&"bloodlust_bracer")
	var belt_uid := g.bag_at(Vector2i(0, 0))
	var small_uid := g.bag_at(Vector2i(1, 0))
	var hunt_uid := g.bag_at(Vector2i(3, 0))
	var x := M.check(g, ore, Vector2i(0, 1), 1)
	t.check(x["verdict"] == "bag_reject" and x["rejecting"] == [belt_uid] and x["cross"] and x["matches"], "铁矿横跨药水带与小包，只一格压到药水带：药水带拒收（%s）" % [x["rejecting"]])
	var tch: Array = x["touched"]
	t.check(tch.size() == 2 and tch.filter(func(b: Dictionary) -> bool: return b["uid"] == small_uid)[0]["by"] == "*" and tch.filter(func(b: Dictionary) -> bool: return b["uid"] == belt_uid)[0]["cells"] == 1, "小包无限制收，药水带只被压一格")
	var v := M.check(g, ore, Vector2i(1, 0), 0)
	t.check(v["verdict"] == "ok" and v["owner_bag"] == small_uid and not v["cross"] and v["matches"], "竖放进小包：可放，归属小包")
	var k := M.check(g, kit, Vector2i(0, 2), 0)
	t.check(k["verdict"] == "ok" and k["touched"][0]["by"] == "remedy" and k["matches"], "解毒包进药水带：命中 remedy")
	var a := M.check(g, ale, Vector2i(0, 1), 0)
	t.check(a["verdict"] == "ok" and a["touched"][0]["by"] == "food" and a["matches"], "麦酒进药水带：任一标签命中（food）")
	var br := M.check(g, bracer, Vector2i(3, 0), 0)
	t.check(br["verdict"] == "ok" and br["touched"][0]["by"] == "leather" and br["owner_bag"] == hunt_uid and br["matches"], "皮护腕进猎袋：材质 leather 命中")
	var ab := M.check(g, db.get_def(&"knife"), Vector2i(2, 1), 1)
	t.check(ab["verdict"] == "bag_reject" and ab["rejecting"] == [hunt_uid] and ab["matches"], "匕首横跨小包与猎袋：猎袋拒收")
	var unc := M.check(g, ale, Vector2i(5, 3), 0)
	t.check(unc["verdict"] == "uncovered" and unc["matches"], "没包盖着：未覆盖")
	var oob := M.check(g, ore, Vector2i(5, 3), 0)
	t.check(oob["verdict"] == "out_of_board" and oob["matches"], "出界")
	t.check(g.set_blocked(Vector2i(5, 2), true), "包外的 (5,2) 设成禁格（有包盖着的格原版不让设）")
	var blk := M.check(g, ore, Vector2i(5, 2), 0)
	t.check(blk["verdict"] == "blocked" and blk["matches"], "压到禁格：地形不许，先于未覆盖")
	g.set_blocked(Vector2i(5, 2), false)
	var inst := ItemInstance.create(ore)
	g.place(inst, Vector2i(1, 0), 0)
	var occ := M.check(g, ore, Vector2i(1, 0), 0)
	var self_ := M.check(g, ore, Vector2i(1, 0), 0, inst.uid)
	t.check(occ["verdict"] == "occupied" and occ["occupants"] == [inst.uid] and occ["matches"], "被占着：只是占用，地形允许")
	t.check(self_["verdict"] == "ok" and self_["matches"], "忽略自身：可放")
	t.check(M.check(g, ore, Vector2i(1, 0), 0, -1, {K.KEY: false}) == {"on": false, "why": "set"}, "关：只给开关结果")


static func run_sweep(t: TestCase) -> void:
	t.begin("MOD-271 · 逐位置扫：每个落点、两个朝向、四种物件都与原入口一致；换包后重算")
	var db := _db()
	var g := _board(db)
	var defs := [db.get_def(&"iron_ore"), db.get_def(&"ale"), db.get_def(&"bloodlust_bracer"), db.get_def(&"knife")]
	var bad := 0
	var n := 0
	var kinds := {}
	for d in defs:
		for rot in [0, 1]:
			for y in range(-1, 5):
				for xx in range(-1, 7):
					var r := M.check(g, d, Vector2i(xx, y), rot)
					n += 1
					kinds[r["verdict"]] = true
					if not r["matches"]:
						bad += 1
	t.check(bad == 0 and n == 384, "%d 个落点全一致（不一致 %d）" % [n, bad])
	t.check(kinds.has("ok") and kinds.has("bag_reject") and kinds.has("uncovered") and kinds.has("out_of_board"), "扫到的结论：%s" % [kinds.keys()])
	var before := M.check(g, db.get_def(&"iron_ore"), Vector2i(0, 1), 1)
	var belt := g.get_item(g.bag_at(Vector2i(0, 0)))
	g.remove(belt.uid)
	_put(g, db, &"bag_small", Vector2i(0, 2))
	g.remove(g.bag_at(Vector2i(0, 2)))
	var sack := ItemInstance.create(db.get_def(&"belt_potion"))
	g.place(sack, Vector2i(0, 0), 0)
	var same := M.check(g, db.get_def(&"iron_ore"), Vector2i(0, 1), 1)
	t.check(before["verdict"] == "bag_reject" and same["verdict"] == "bag_reject" and same["rejecting"] == [sack.uid], "换一只同种药水带：拒收的包换成新那只（%s）" % [same["rejecting"]])
	g.remove(sack.uid)
	var after := M.check(g, db.get_def(&"iron_ore"), Vector2i(0, 1), 1)
	t.check(after["verdict"] == "uncovered" and after["matches"], "药水带拿走：那一格没包，未覆盖")
