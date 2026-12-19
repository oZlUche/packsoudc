## MOD-466：存档尺寸覆盖后的原位恢复、改放和剩余件。
## 原 GridInventory.from_dict(d, db, size_override, homeless_out)：两轴都 > 0 才算覆盖（只给一轴照存档尺寸）；
## 先包后物（各自按存档次序），逐件放回原位；放不回时 —— 覆盖了进「待改放」，没覆盖有接收数组交出去，都没有告警丢弃；
## 待改放先找第一个空位（行优先、每格按朝向次序），还不行逐行加高再试，最多 RESCUE_ROWS 行；放下了告警加了几行，放不下交出去或告警丢弃。
## 这里从原始记录独立重建这一顺序（只用矩形件，朝向 1 / 3 = 宽高对调），和原读档的最终尺寸、真实占格、剩余数组对照；
## 告警由工具在隔离进程里截输出核对。只核网格本身，不碰仓库分页或全局编号；只读，不改宿主。
class_name Mod466Rehome
extends RefCounted

const RESCUE := 8
const SENTINEL := "mod466_pre"


## 矩形件：w × h，bag = 是否作包
static func rect(id: String, w: int, h: int, bag: bool = false) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName("mod466_" + id)
	def.shape = ItemShape.new()
	var cs: Array[Vector2i] = []
	for y in h:
		for x in w:
			cs.append(Vector2i(x, y))
	def.shape.cells = cs
	def.is_bag = bag
	return def


## 各情形用到的件（id → [w, h, bag]）
const KINDS := {
	"dot": [1, 1, false], "bar3": [3, 1, false], "bar2": [2, 1, false], "sq2": [2, 2, false],
	"sq4": [4, 4, false], "pouch": [2, 2, true], "bar4": [4, 1, false],
}


static func db() -> ItemDatabase:
	var d := ItemDatabase.new()
	for k: String in KINDS:
		var spec: Array = KINDS[k]
		d.register(rect(k, int(spec[0]), int(spec[1]), bool(spec[2])))
	return d


static func _it(uid: int, kind: String, x: int, y: int, rot: int = 0, seq: int = 0) -> Dictionary:
	return {"uid": uid, "kind": kind, "at": Vector2i(x, y), "rot": rot, "seq": seq}


## 验收情形。size = 存档尺寸；over = 读档时给的覆盖尺寸
static func scenes() -> Array:
	return [
		{"name": "原尺寸", "size": Vector2i(4, 3), "over": Vector2i(4, 3), "bag": false, "blocked": [], "seq": 5,
			"items": [_it(1, "bar3", 0, 0, 0, 2), _it(2, "sq2", 2, 1, 0, 4), _it(3, "dot", 0, 2, 0, 3)]},
		{"name": "不覆盖", "size": Vector2i(4, 3), "over": Vector2i.ZERO, "bag": false, "blocked": [], "seq": 3,
			"items": [_it(1, "bar3", 0, 0, 0, 1), _it(2, "dot", 3, 2, 0, 3)]},
		{"name": "仅单轴有效·宽", "size": Vector2i(4, 3), "over": Vector2i(2, 0), "bag": false, "blocked": [], "seq": 2,
			"items": [_it(1, "bar3", 1, 0, 0, 1), _it(2, "dot", 1, 0, 0, 2), _it(3, "dot", 3, 2, 0, 0)]},
		{"name": "仅单轴有效·高", "size": Vector2i(4, 3), "over": Vector2i(0, 1), "bag": false, "blocked": [], "seq": 1,
			"items": [_it(1, "sq2", 2, 1, 0, 1)]},
		{"name": "缩宽", "size": Vector2i(5, 3), "over": Vector2i(3, 3), "bag": false, "blocked": [6], "seq": 6,
			"items": [_it(1, "bar2", 3, 0, 0, 1), _it(2, "dot", 0, 0, 0, 2), _it(3, "dot", 4, 2, 0, 3), _it(4, "bar2", 0, 1, 1, 4)]},
		{"name": "物包倒序", "size": Vector2i(4, 3), "over": Vector2i.ZERO, "bag": true, "blocked": [], "seq": 4,
			"items": [_it(2, "dot", 1, 1, 0, 3), _it(3, "bar2", 0, 0, 0, 4), _it(1, "pouch", 0, 0, 0, 1)]},
		{"name": "物包倒序·缩宽", "size": Vector2i(4, 3), "over": Vector2i(3, 3), "bag": true, "blocked": [], "seq": 4,
			"items": [_it(2, "dot", 3, 1, 0, 3), _it(1, "pouch", 2, 0, 0, 1), _it(3, "pouch", 0, 1, 0, 2)]},
		{"name": "必须旋转", "size": Vector2i(4, 2), "over": Vector2i(2, 4), "bag": false, "blocked": [], "seq": 2,
			"items": [_it(1, "bar3", 0, 0, 0, 1), _it(2, "dot", 0, 1, 0, 2)]},
		{"name": "加一行刚好", "size": Vector2i(3, 3), "over": Vector2i(3, 2), "bag": false, "blocked": [], "seq": 3,
			"items": [_it(1, "bar3", 0, 0, 0, 1), _it(2, "bar3", 0, 1, 0, 2), _it(3, "bar3", 0, 2, 0, 3)]},
		{"name": "两向都过宽", "size": Vector2i(4, 4), "over": Vector2i(3, 3), "bag": false, "blocked": [], "seq": 2,
			"items": [_it(1, "sq4", 0, 0, 0, 1)]},
		{"name": "加行后旋转", "size": Vector2i(4, 3), "over": Vector2i(3, 3), "bag": false, "blocked": [], "seq": 2,
			"items": [_it(1, "bar4", 0, 0, 0, 1), _it(2, "bar3", 0, 1, 0, 2), _it(3, "bar3", 0, 2, 0, 3)]},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


## 存档记录（与 GridInventory.to_dict 同形）
static func save_of(s: Dictionary) -> Dictionary:
	var items: Array = []
	for it: Dictionary in s["items"]:
		var at: Vector2i = it["at"]
		items.append({"uid": int(it["uid"]), "def": "mod466_" + String(it["kind"]), "rot": int(it["rot"]),
			"origin": [at.x, at.y], "seq": int(it["seq"]), "state": {}})
	var sz: Vector2i = s["size"]
	return {"id": 466, "size": [sz.x, sz.y], "requires_bag": bool(s["bag"]), "blocked": (s["blocked"] as Array).duplicate(),
		"items": items, "place_seq": int(s["seq"])}


# ---------- 独立重建 ----------

static func _cells(kind: String, at: Vector2i, rot: int) -> Array:
	var spec: Array = KINDS[kind]
	var w := int(spec[0])
	var h := int(spec[1])
	if posmod(rot, 2) == 1:
		var t := w
		w = h
		h = t
	var out: Array = []
	for y in h:
		for x in w:
			out.append(at + Vector2i(x, y))
	return out


static func _rots(kind: String) -> int:
	var spec: Array = KINDS[kind]
	return 1 if int(spec[0]) == int(spec[1]) else 2


static func _is_bag(s: Dictionary, kind: String) -> bool:
	return bool(s["bag"]) and bool((KINDS[kind] as Array)[2])


static func _fits(m: Dictionary, s: Dictionary, kind: String, at: Vector2i, rot: int) -> bool:
	var sz: Vector2i = m["size"]
	for c: Vector2i in _cells(kind, at, rot):
		if c.x < 0 or c.y < 0 or c.x >= sz.x or c.y >= sz.y:
			return false
		if (m["blocked"] as Dictionary).has(c):
			return false
		if _is_bag(s, kind):
			if (m["cover"] as Dictionary).has(c):
				return false
		else:
			if (m["occ"] as Dictionary).has(c):
				return false
			if bool(s["bag"]) and not (m["cover"] as Dictionary).has(c):
				return false
	return true


static func _put(m: Dictionary, s: Dictionary, it: Dictionary, at: Vector2i, rot: int) -> void:
	var uid := int(it["uid"])
	var key := "cover" if _is_bag(s, String(it["kind"])) else "occ"
	for c: Vector2i in _cells(String(it["kind"]), at, rot):
		(m[key] as Dictionary)[c] = uid
	(m["at"] as Dictionary)[uid] = [at, rot]


static func _first_fit(m: Dictionary, s: Dictionary, it: Dictionary) -> Array:
	var sz: Vector2i = m["size"]
	for y in sz.y:
		for x in sz.x:
			for r in _rots(String(it["kind"])):
				if _fits(m, s, String(it["kind"]), Vector2i(x, y), r):
					return [Vector2i(x, y), r]
	return []


## 推算：mode = none（不给接收数组）/ array（空数组）/ prefilled（已有一个元素）
static func expect(s: Dictionary, mode: String) -> Dictionary:
	var over: Vector2i = s["over"]
	var overridden := over.x > 0 and over.y > 0
	var sz: Vector2i = over if overridden else s["size"]
	var m := {"size": sz, "blocked": {}, "occ": {}, "cover": {}, "at": {}}
	for i: int in s["blocked"]:
		if i >= 0 and i < sz.x * sz.y:
			@warning_ignore("integer_division")
			(m["blocked"] as Dictionary)[Vector2i(i % sz.x, i / sz.x)] = true     # 按原样的扁平下标落在新宽度上
	var order: Array = []
	for it: Dictionary in s["items"]:
		if _is_bag(s, String(it["kind"])):
			order.append(it)
	for it: Dictionary in s["items"]:
		if not _is_bag(s, String(it["kind"])):
			order.append(it)
	var has_arr := mode != "none"
	var handed: Array = []
	var warns: Array = []
	var pending: Array = []
	var steps: Array = []
	for it: Dictionary in order:
		if _fits(m, s, String(it["kind"]), it["at"], int(it["rot"])):
			_put(m, s, it, it["at"], int(it["rot"]))
			steps.append("%d 原位" % int(it["uid"]))
		elif overridden:
			pending.append(it)
		elif has_arr:
			handed.append(int(it["uid"]))
			steps.append("%d 交出" % int(it["uid"]))
		else:
			warns.append("discard:%d" % int(it["uid"]))
			steps.append("%d 丢弃" % int(it["uid"]))
	for it: Dictionary in pending:
		var fit := _first_fit(m, s, it)
		var grown := 0
		while fit.is_empty() and grown < RESCUE:
			m["size"] = Vector2i((m["size"] as Vector2i).x, (m["size"] as Vector2i).y + 1)
			grown += 1
			fit = _first_fit(m, s, it)
		if not fit.is_empty():
			_put(m, s, it, fit[0], int(fit[1]))
			if grown > 0:
				warns.append("grown:%d:%d" % [int(it["uid"]), grown])
				steps.append("%d 加 %d 行" % [int(it["uid"]), grown])
			else:
				steps.append("%d 改放" % int(it["uid"]))
		elif has_arr:
			handed.append(int(it["uid"]))
			steps.append("%d 加满 %d 行交出" % [int(it["uid"]), grown])
		else:
			warns.append("grow_fail:%d" % int(it["uid"]))
			steps.append("%d 加满 %d 行丢弃" % [int(it["uid"]), grown])
	var top := 0
	var seqs := {}
	for it: Dictionary in s["items"]:
		if (m["at"] as Dictionary).has(int(it["uid"])):
			seqs[int(it["uid"])] = int(it["seq"])
			top = maxi(top, int(it["seq"]))
	return {"size": m["size"], "occ": _cells_by_uid(m["occ"]), "cover": _cells_by_uid(m["cover"]), "at": m["at"],
		"handed": handed, "warns": warns, "seqs": seqs, "place_seq": maxi(int(s["seq"]), top), "steps": steps,
		"pre": 1 if mode == "prefilled" else 0}


static func _cells_by_uid(map: Dictionary) -> Dictionary:
	var out := {}
	for c: Vector2i in map:
		var u := int(map[c])
		if not out.has(u):
			out[u] = []
		(out[u] as Array).append(c)
	for u in out:
		(out[u] as Array).sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return out


# ---------- 原读档 ----------

static func actual(s: Dictionary, mode: String, data: ItemDatabase = null) -> Dictionary:
	var d := data if data != null else db()
	var arr: Array = []
	if mode == "prefilled":
		arr.append(SENTINEL)
	var g: GridInventory
	if mode == "none":
		g = GridInventory.from_dict(save_of(s), d, s["over"])
	else:
		g = GridInventory.from_dict(save_of(s), d, s["over"], arr)
	var occ := {}
	var cover := {}
	for y in g.size.y:
		for x in g.size.x:
			var c := Vector2i(x, y)
			if g.cell_uid(c) != GridInventory.EMPTY_UID:
				occ[c] = g.cell_uid(c)
			if g.bag_at(c) != GridInventory.EMPTY_UID:
				cover[c] = g.bag_at(c)
	var at := {}
	var seqs := {}
	for inst: ItemInstance in g.items():
		at[inst.uid] = [inst.origin, inst.rotation]
		seqs[inst.uid] = inst.placed_seq
	var handed: Array = []
	var pre := 0
	for x: Variant in arr:
		if x is ItemInstance:
			handed.append((x as ItemInstance).uid)
		elif x is String and String(x) == SENTINEL:
			pre += 1
	var pre_first := mode != "prefilled" or (not arr.is_empty() and arr[0] is String and String(arr[0]) == SENTINEL)
	# 重存：成功件无重复、与交出的不相交
	var saved := g.to_dict()
	var uids: Array = []
	var dup := 0
	for raw: Dictionary in saved["items"]:
		if uids.has(int(raw["uid"])):
			dup += 1
		uids.append(int(raw["uid"]))
	var cross := 0
	for u: int in handed:
		if uids.has(u):
			cross += 1
	var re := GridInventory.from_dict(saved, d, Vector2i.ZERO, [])
	return {"size": g.size, "occ": _cells_by_uid(occ), "cover": _cells_by_uid(cover), "at": at, "handed": handed,
		"seqs": seqs, "place_seq": g.place_seq, "pre": pre, "pre_first": pre_first, "dup": dup, "cross": cross,
		"resave_n": uids.size(), "reload_n": re.item_count(), "reload_size": re.size}


## 对照：返回不一致项（空 = 一致）。告警不在这里比（进程内截不到），见 warn_lines
static func compare(e: Dictionary, a: Dictionary) -> Array:
	var bad: Array = []
	if e["size"] != a["size"]:
		bad.append("尺寸 %s != %s" % [e["size"], a["size"]])
	if not _same(e["occ"], a["occ"]):
		bad.append("占格")
	if not _same(e["cover"], a["cover"]):
		bad.append("包覆盖")
	if not _same(e["at"], a["at"]):
		bad.append("落点")
	if e["handed"] != a["handed"]:
		bad.append("交出 %s != %s" % [e["handed"], a["handed"]])
	if not _same(e["seqs"], a["seqs"]):
		bad.append("序号")
	if int(e["place_seq"]) != int(a["place_seq"]):
		bad.append("计数 %d != %d" % [int(e["place_seq"]), int(a["place_seq"])])
	if int(e["pre"]) != int(a["pre"]) or not bool(a["pre_first"]):
		bad.append("已有元素")
	if int(a["dup"]) != 0 or int(a["cross"]) != 0:
		bad.append("重存重复")
	if int(a["reload_n"]) != int(a["resave_n"]) or a["reload_size"] != a["size"]:
		bad.append("重存再读")
	return bad


static func _same(x: Dictionary, y: Dictionary) -> bool:
	if x.size() != y.size():
		return false
	for k: Variant in x:
		if not y.has(k) or str(x[k]) != str(y[k]):
			return false
	return true


## 告警行归一（截下来的输出 → discard:uid / grown:uid:n / grow_fail:uid）
static func warn_lines(text: String) -> Array:
	var out: Array = []
	var re := RegEx.create_from_string("uid (\\d+) (无法放回|在算出的.*临时加了 (\\d+) 行|加行也放不下)")
	for line: String in text.split("\n"):
		if not line.contains("GridInventory.from_dict"):
			continue
		var r := re.search(line)
		if r == null:
			continue
		var uid := r.get_string(1)
		var what := r.get_string(2)
		if what.begins_with("无法放回"):
			out.append("discard:" + uid)
		elif what.begins_with("加行"):
			out.append("grow_fail:" + uid)
		else:
			out.append("grown:%s:%s" % [uid, r.get_string(3)])
	return out


## 一行对照（工具 / 隔离进程共用）
static func row(s: Dictionary, mode: String, cfg: Mod466Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod466Config.from({})
	if c.why() != "":
		return {"name": s["name"], "mode": mode, "why": c.why()}
	var e := expect(s, mode)
	var a := actual(s, mode)
	return {"name": s["name"], "mode": mode, "why": "", "expect": e, "actual": a, "bad": compare(e, a)}
