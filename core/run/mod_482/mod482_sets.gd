## MOD-482：换盘时套装进度与刷新通知。
## 原 SetTracker：bind(棋盘) 断开旧盘的 changed、接上新盘并立刻 recount；recount 只数棋盘上的（地上不算），跳过作包用的、无套装的、休眠信仰物；
## 套装定义是「不同定义」时同一定义只算一件，没有定义的按实例数；新计数与旧计数相同就不发 activation_changed。progress_of = {件数, 下一档, 是否激活}。
## 这里用自己的棋盘记录独立算每次该有的件数、激活档与下一档，以及该不该发通知；每次通知时读 progress_of 记下来对照。
## 批量操作中途另记一次读数（通知要等 end_batch 才发）。只核棋盘追踪，不做 MOD-160 的战斗编译；只读，不改宿主。
class_name Mod482Sets
extends RefCounted

const SETS := [&"m482_a", &"m482_b", &"m482_none"]

## 标签 → [套装, 是否包, 形状宽高]
const PIECES := {
	"a1": ["m482_a", false, 1], "a1x": ["m482_a", false, 1], "a2": ["m482_a", false, 1], "a3": ["m482_a", false, 1], "a4": ["m482_a", false, 1],
	"b1": ["m482_b", false, 1], "b1x": ["m482_b", false, 1], "b1y": ["m482_b", false, 1],
	"g1": ["m482_none", false, 1], "x1": ["", false, 1],
	"pack": ["", true, 4], "bag_a": ["m482_a", true, 2],
}

## 套装定义：a = 不同定义、档位乱序 [4, 2]；b = 按实例、档位 [2, 3]；none 不注册
const TIERS := {&"m482_a": [4, 2], &"m482_b": [2, 3]}
const DISTINCT := {&"m482_a": true, &"m482_b": false}


static func _def_id(label: String) -> String:
	return "m482_" + label.trim_suffix("x").trim_suffix("y") if label.ends_with("x") or label.ends_with("y") else "m482_" + label


static func set_db() -> SetDatabase:
	var db := SetDatabase.new()
	for sid: StringName in TIERS:
		var d := ItemSetDef.new()
		d.id = sid
		d.count_mode = ItemSetDef.CountMode.DISTINCT_DEFS if bool(DISTINCT[sid]) else ItemSetDef.CountMode.INSTANCES
		var tiers: Array[SetTier] = []
		for p: int in TIERS[sid]:
			var t := SetTier.new()
			t.pieces = p
			tiers.append(t)
		d.tiers = tiers
		db.register(d)
	return db


static func item_defs() -> Dictionary:
	var out := {}
	for label: String in PIECES:
		var id := _def_id(label)
		if out.has(id):
			continue
		var spec: Array = PIECES[label]
		var d := ItemDef.new()
		d.id = StringName(id)
		d.shape = ItemShape.new()
		var cs: Array[Vector2i] = []
		for y in int(spec[2]):
			for x in int(spec[2]):
				cs.append(Vector2i(x, y))
		d.shape.cells = cs
		d.is_bag = bool(spec[1])
		d.set_id = StringName(String(spec[0]))
		out[id] = d
	return out


## 验收情形：A = 要包的 6×4 盘（4×4 无套装的包 + 2×2 套装 a 的包），B = 不要包的 4×4 盘；地上 = ItemStash
static func scenes() -> Array:
	return [
		{"name": "同定义多件", "ops": [["bind", "B"], ["put", "B", "b1"], ["put", "B", "b1x"], ["put", "B", "a1"], ["put", "B", "a1x"], ["put", "B", "b1y"]]},
		{"name": "包和地面物", "ops": [["bind", "A"], ["put", "A", "bag_a"], ["ground", "a2"], ["put", "A", "a1"], ["take", "A", "bag_a"]]},
		{"name": "乱序档位", "ops": [["bind", "B"], ["put", "B", "a1"], ["put", "B", "a2"], ["put", "B", "a3"], ["put", "B", "a4"]]},
		{"name": "跨档撤件", "ops": [["bind", "B"], ["begin", "B"], ["put", "B", "a1"], ["put", "B", "a2"], ["put", "B", "a3"], ["put", "B", "a4"], ["end", "B"],
			["begin", "B"], ["take", "B", "a4"], ["take", "B", "a3"], ["end", "B"], ["take", "B", "a2"], ["begin", "B"], ["take", "B", "a1"], ["put", "B", "a1"], ["end", "B"]]},
		{"name": "无定义", "ops": [["bind", "B"], ["put", "B", "g1"], ["put", "B", "x1"], ["take", "B", "g1"]]},
		{"name": "同计数换盘", "ops": [["bind", "A"], ["put", "A", "a1"], ["put", "A", "a2"], ["put", "B", "a3"], ["put", "B", "a4"], ["bind", "B"], ["bind", "A"]]},
		{"name": "解绑", "ops": [["bind", "B"], ["put", "B", "b1"], ["put", "B", "b1x"], ["bind", "null"], ["put", "B", "b1y"], ["bind", "null"]]},
		{"name": "反复绑定", "ops": [["bind", "A"], ["bind", "B"], ["bind", "A"], ["bind", "A"], ["bind", "B"], ["put", "A", "a1"], ["put", "A", "a2"], ["take", "A", "a1"],
			["put", "B", "b1"], ["put", "B", "b1x"]]},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


# ---------- 独立计算 ----------

static func expect_counts(on_board: Array, bag_board: bool) -> Dictionary:
	var out := {}
	var seen := {}
	for label: String in on_board:
		var spec: Array = PIECES[label]
		var sid := StringName(String(spec[0]))
		if sid == &"":
			continue
		if bag_board and bool(spec[1]):
			continue
		if TIERS.has(sid) and bool(DISTINCT[sid]):
			var k := "%s/%s" % [sid, _def_id(label)]
			if seen.has(k):
				continue
			seen[k] = true
		out[sid] = int(out.get(sid, 0)) + 1
	return out


static func expect_progress(counts: Dictionary) -> Dictionary:
	var out := {}
	for sid: StringName in SETS:
		var n := int(counts.get(sid, 0))
		var nxt := -1
		var active := false
		if TIERS.has(sid):
			for p: int in TIERS[sid]:
				if n >= p:
					active = true
				elif nxt < 0 or p < nxt:
					nxt = p
		out[String(sid)] = [n, nxt, active]
	return out


# ---------- 原入口 ----------

static func read(t: SetTracker) -> Dictionary:
	var out := {}
	for sid: StringName in SETS:
		var p := t.progress_of(sid)
		out[String(sid)] = [int(p["count"]), int(p["next"]), bool(p["active"])]
	return out


static func run(sc: Dictionary) -> Dictionary:
	var defs := item_defs()
	var tracker := SetTracker.create(set_db())
	var boards := {"A": GridInventory.new(Vector2i(6, 4), 4821, true), "B": GridInventory.new(Vector2i(4, 4), 4822, false)}
	var ground := ItemStash.new(4823, 0)
	var insts := {}
	var uid := 48200
	for label: String in PIECES:
		var inst := ItemInstance.create_preview(defs[_def_id(label)], 0, 1)
		uid += 1
		inst.uid = uid
		insts[label] = inst
	# A 先放无套装的大包（承载物）
	(boards["A"] as GridInventory).place(insts["pack"], Vector2i.ZERO, 0)
	var on := {"A": ["pack"], "B": []}
	var slot := {"A": 0, "B": 0}
	var heard: Array = []
	var listen := func() -> void: heard.append(read(tracker))
	tracker.activation_changed.connect(listen)
	var bound := ""
	var depth := {"A": 0, "B": 0}
	var dirty := {"A": false, "B": false}
	var last := {}     # 预期的上次计数
	var rows: Array = []
	var bad: Array = []
	for op: Array in sc["ops"]:
		var before := heard.size()
		var want: Array = []     # 预期这一步的通知
		var act := String(op[0])
		var refresh := false
		var who := String(op[1]) if op.size() > 1 else ""
		match act:
			"bind":
				var g: GridInventory = boards.get(who, null)
				tracker.bind(g)
				bound = who if g != null else ""
				refresh = true
			"put", "take":
				var label := String(op[2])
				var g: GridInventory = boards[who]
				var ok := false
				if act == "put":
					var at: Vector2i
					if label == "bag_a":
						at = Vector2i(4, 0)
					else:
						@warning_ignore("integer_division")
						at = Vector2i(int(slot[who]) % 4, int(slot[who]) / 4)
						slot[who] = int(slot[who]) + 1
					ok = g.place(insts[label], at, 0)
					if ok:
						(on[who] as Array).append(label)
				else:
					ok = g.remove((insts[label] as ItemInstance).uid) != null
					if ok:
						(on[who] as Array).erase(label)
				if not ok:
					bad.append("%s %s %s 没成" % [act, who, label])
				if who == bound:
					if int(depth[who]) > 0:
						dirty[who] = true
					else:
						refresh = true
			"ground":
				ground.admit(insts[String(op[1])])
			"begin":
				(boards[who] as GridInventory).begin_batch()
				depth[who] = int(depth[who]) + 1
			"end":
				(boards[who] as GridInventory).end_batch()
				depth[who] = int(depth[who]) - 1
				if int(depth[who]) == 0 and bool(dirty[who]):
					dirty[who] = false
					refresh = who == bound
		if refresh:
			var fresh := expect_counts(on[bound], bound == "A") if bound != "" else {}
			if fresh != last:
				last = fresh
				want.append(expect_progress(fresh))
		var got: Array = heard.slice(before)
		var now := read(tracker)
		var mid := int(depth.get(who, 0)) > 0
		var row := {"op": " ".join(op.map(func(x: Variant) -> String: return str(x))), "want": want, "got": got, "now": now,
			"truth": expect_progress(expect_counts(on[bound], bound == "A")) if bound != "" else expect_progress({}), "mid": mid,
			"expect_now": expect_progress(last)}
		if str(want) != str(got):
			bad.append("%s：通知 预期 %s 实得 %s" % [row["op"], want, got])
		if str(now) != str(row["expect_now"]):
			bad.append("%s：读数 %s != %s" % [row["op"], now, row["expect_now"]])
		rows.append(row)
	if tracker.activation_changed.get_connections().size() != 1:
		bad.append("通知连接数 %d" % tracker.activation_changed.get_connections().size())
	var conn := {}
	for k: String in boards:
		conn[k] = (boards[k] as GridInventory).changed.is_connected(tracker.recount)
	# 拆掉循环引用（盘 → 追踪器、追踪器 → 监听），避免退出时泄漏
	tracker.activation_changed.disconnect(listen)
	tracker.bind(null)
	return {"name": sc["name"], "rows": rows, "bad": bad, "conn": conn, "bound": bound}


static func look(cfg: Mod482Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod482Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var out: Array = []
	for s: Dictionary in scenes():
		out.append(run(s))
	return {"rows": out}
