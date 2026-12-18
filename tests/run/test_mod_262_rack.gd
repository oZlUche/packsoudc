extends RefCounted
## MOD-262：包架同类选择与旧档实例恢复。两种包交叉入架、取走同类首件、插队挪位；
## 正常 UID 数组、旧版只数、删了的定义、不是包、应进仓库的信仰护符（内存替身）；隔离号段核旧版只首次发号、正常重读不增号；预览不发号。

const K := preload("res://core/run/mod_262/mod262_keys.gd")
const M := preload("res://core/run/mod_262/mod262_rack.gd")
const BASE := 900000


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	var amulet := db.get_def(&"bag_small").duplicate() as ItemDef
	amulet.id = &"mod262_amulet"
	var tags: Array[StringName] = []
	tags.assign(amulet.tags)
	tags.append(StringName(FaithTags.PREFIX + "earth"))
	amulet.tags = tags
	db.register(amulet)
	return db


static func _bag(db: ItemDatabase, id: StringName, uid: int) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), 0)
	inst.uid = uid
	return inst


## 交叉入架：小包 501、百宝囊 502、小包 503、百宝囊 504
static func _rack(db: ItemDatabase) -> BagRack:
	var rack := BagRack.new(MetaState.RACK_ID)
	for x in [[&"bag_small", 501], [&"treasure_satchel", 502], [&"bag_small", 503], [&"treasure_satchel", 504]]:
		rack.insert(_bag(db, x[0], x[1]))
	return rack


## 隔离号段：[调用次数] 记在数组里
static func _counter(box: Array) -> Callable:
	return func() -> int:
		box[0] += 1
		return BASE + int(box[0])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-262 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: {}}) == {"on": false, "why": "bad_value"}, "字典：只停这一项")


static func run_view(t: TestCase) -> void:
	t.begin("MOD-262 · 两种包交叉入架：种类顺序与首件 UID")
	var db := _db()
	var rack := _rack(db)
	var v := M.view(rack)
	t.check((v["kinds"] as Array).map(func(r: Dictionary) -> String: return r["id"]) == ["bag_small", "treasure_satchel"], "种类按第一只进来的先后")
	t.check(v["kinds"][0]["uids"] == [501, 503] and v["kinds"][0]["first"] == 501 and v["kinds"][1]["uids"] == [502, 504] and v["kinds"][1]["first"] == 502, "各种的顺序与首件")
	t.check(M.view(rack, {K.KEY: false}) == {"on": false, "why": "set"}, "关：只给开关结果")
	t.check(M.view(rack, {K.KEY: 3}) == {"on": false, "why": "bad_value"}, "坏值：只停这一项")


static func run_pick(t: TestCase) -> void:
	t.begin("MOD-262 · 取件前验证：取走首件、插队挪位、种类不符都拒绝，不拿同名后件顶")
	var db := _db()
	var rack := _rack(db)
	var p := M.pick(rack, &"bag_small")
	t.check(p == {"uid": 501, "id": "bag_small", "index": 0}, "选定小包首件 501（位置 0）")
	t.check(M.check(rack, p)["ok"], "没动：可取")
	rack.remove(501)
	var c := M.check(rack, p)
	t.check(not c["ok"] and c["why"] == "gone" and not c.has("uid"), "首件被取走：拒绝，不给 503 顶上")
	var p2 := M.pick(rack, &"bag_small")
	t.check(p2["uid"] == 503 and p2["index"] == 1, "重新选：503（位置 1）")
	rack.insert(_bag(db, &"treasure_satchel", 505), 0)
	var c2 := M.check(rack, p2)
	t.check(not c2["ok"] and c2["why"] == "moved", "前面插进一只：位置变了，拒绝")
	t.check(M.check(rack, {"uid": 503, "id": "treasure_satchel", "index": rack.index_of(503)})["why"] == "kind_changed", "种类对不上：拒绝")
	t.check(M.check(rack, M.pick(rack, &"war_pack"))["why"] == "none", "架上没有这种：none")


static func run_load(t: TestCase) -> void:
	t.begin("MOD-262 · 读档：UID 数组、旧版只数、删了的定义、不是包、信仰护符；隔离号段")
	var db := _db()
	var save := {"bag_small": 2.0, "treasure_satchel": [600], "no_such_bag": [601], "iron_ore": [602], "mod262_amulet": [603]}
	var g0 := ItemInstance._next_uid
	var p := M.preview(save, db)
	t.check(ItemInstance._next_uid == g0, "预览不动全局发号")
	var st: Array = (p["rows"] as Array).map(func(r: Dictionary) -> Array: return [r["key"], r["form"], r["status"], r["need_new"]])
	t.check(st == [["bag_small", "count", "ok", 2], ["treasure_satchel", "uids", "ok", 0], ["no_such_bag", "uids", "missing_def", 0], ["iron_ore", "uids", "not_bag", 0], ["mod262_amulet", "uids", "to_warehouse", 0]], "逐键：%s" % [st])
	t.check(p["need_new"] == 2 and p["lost"] == ["no_such_bag", "iron_ore", "mod262_amulet"], "要新发 2 个号；lost 三个")
	var box := [0]
	var lost: Array = []
	var rack := BagRack.from_save(save, db, _counter(box), MetaState.RACK_ID, lost)
	t.check(box[0] == 2, "旧版只数：首次读发了 2 个号")
	var d := M.diff(p, rack, lost)
	t.check(d["kept_ok"] and d["fresh_ok"] and d["lost_ok"] and d["fresh"] == [BASE + 1, BASE + 2], "读后对账：保留的 600 在、新号 %s、lost 一样" % [d["fresh"]])
	var again := rack.to_save()
	var box2 := [0]
	var lost2: Array = []
	var rack2 := BagRack.from_save(JSON.parse_string(JSON.stringify(again)), db, _counter(box2), MetaState.RACK_ID, lost2)
	t.check(box2[0] == 0 and lost2.is_empty(), "正常重读：不再发号，没有 lost")
	t.check(rack2.to_save() == again, "第二轮读回与第一轮存档逐只一样")
	var p3 := M.preview(JSON.parse_string(JSON.stringify(rack2.to_save())), db)
	t.check(p3["need_new"] == 0 and (p3["rows"] as Array).all(func(r: Dictionary) -> bool: return r["form"] == "uids" and r["status"] == "ok"), "再预览：全是 UID 数组，不用新号")
	var box3 := [0]
	var rack3 := BagRack.from_save({"bag_small": [701, 702], "treasure_satchel": [703]}, db, _counter(box3))
	t.check(box3[0] == 0 and M.view(rack3)["kinds"][0]["uids"] == [701, 702], "正常 UID 数组：不发号，顺序照存档")
