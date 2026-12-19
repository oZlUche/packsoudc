## MOD-461：网格试摆副本与原件的独立性。
## 原 GridInventory.layout_copy：新盘照抄尺寸、要不要包、空格、准入函数（同一个 Callable）、准入 / 拒收标签（拷数组）、两种锁开关、
## 禁用格 / 占格 / 包覆盖表（拷）、置入序号、所选信仰；每件物品走 ItemInstance.layout_copy（同 UID、同定义资源、位置、朝向、置入序号、
## 容器号照抄，state 深拷贝）。这里搭原盘、两个同级副本和副本的再复制，同 UID 分别在不同盘上移动、移除、改嵌套数组与字典、解锁，
## 再换方向改原盘与再复制；每轮比各盘正反索引、置入序号、实例身份、两轮序列化字段与原盘信号，并按对象身份区分共用资源与可变容器。
## 只读，不改宿主，不进入试摆确认或撤销流程。
class_name Mod461Copy
extends RefCounted

const X_UID := 46101
const Y_UID := 46102
const Z_UID := 46103
const BAG_A := 46110
const BAG_C := 46111
const NAMES := ["原盘", "副本一", "副本二", "副本一的再复制"]


static func piece(id: String, cells: Array, bag: bool = false) -> ItemDef:
	var def := ItemDef.new()
	def.id = StringName(id)
	def.shape = ItemShape.new()
	var cs: Array[Vector2i] = []
	for c: Vector2i in cells:
		cs.append(c)
	def.shape.cells = cs
	def.is_bag = bag
	def.tags = [&"mod461_goods"] as Array[StringName]
	return def


static func _inst(def: ItemDef, uid: int) -> ItemInstance:
	var inst := ItemInstance.create_preview(def, 0, 1)
	inst.uid = uid
	return inst


const SQ2 := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]


## 原盘：5×3 要包，(4,2) 禁用；包 A (0,0)、包 C (2,0) 各 2×2；X 单格在 (0,0)（锁着，state 有嵌套数组与字典）、
## Y 横两格在 (2,0)、Z 单格在 (1,1)；只收 mod461_goods、拒 mod461_bad；生长锁开着；所选信仰写在 meta
static func origin_board() -> GridInventory:
	var b := GridInventory.new(Vector2i(5, 3), 46, true)
	b.set_blocked(Vector2i(4, 2), true)
	b.only_tags = [&"mod461_goods"] as Array[StringName]
	b.reject_tags = [&"mod461_bad"] as Array[StringName]
	b.growth_locks = true
	b.accept_filter = func(d: ItemDef) -> bool: return d != null and d.shape != null
	b.set_meta(FaithState.SELECTED_META, &"faith:mod461")
	b.place(_inst(piece("mod461_bag", SQ2, true), BAG_A), Vector2i(0, 0), 0)
	b.place(_inst(piece("mod461_bag", SQ2, true), BAG_C), Vector2i(2, 0), 0)
	var x := _inst(piece("mod461_x", [Vector2i(0, 0)]), X_UID)
	x.state = {"nest": {"arr": [1, [2, 3]], "d": {"k": 1}}}
	x.set_locked(true)
	b.place(x, Vector2i(0, 0), 0)
	b.place(_inst(piece("mod461_y", [Vector2i(0, 0), Vector2i(1, 0)]), Y_UID), Vector2i(2, 0), 0)
	b.place(_inst(piece("mod461_z", [Vector2i(0, 0)]), Z_UID), Vector2i(1, 1), 0)
	return b


# ---------------------------------------------------------------- 读

## 正向（格 → 物品 / 包）与反向（物品 → 它该占的格）是否一致；返回 {ok, fwd, rev}
static func index(b: GridInventory) -> Dictionary:
	var fwd := {}
	for y in b.size.y:
		for x in b.size.x:
			var c := Vector2i(x, y)
			if b.cell_uid(c) != GridInventory.EMPTY_UID:
				fwd[c] = b.cell_uid(c)
	var rev := {}
	var ok := true
	for it in b.items():
		var inst := it as ItemInstance
		var cells: Array = []
		for c in inst.def.cells_rotated(inst.rotation):
			cells.append(inst.origin + c)
		rev[inst.uid] = cells
		for c: Vector2i in cells:
			var owner := b.bag_at(c) if inst.def.is_bag else b.cell_uid(c)
			if owner != inst.uid:
				ok = false
	for c: Vector2i in fwd:
		var u: int = fwd[c]
		if not rev.has(u) or not (rev[u] as Array).has(c):
			ok = false
	return {"ok": ok, "fwd": fwd, "rev": rev}


static func seqs(b: GridInventory) -> Dictionary:
	var s := {"board": b.place_seq}
	for it in b.items():
		s[(it as ItemInstance).uid] = (it as ItemInstance).placed_seq
	return s


static func view(b: GridInventory) -> Dictionary:
	var locked: Variant = null
	if b.has_item(X_UID):
		locked = b.get_item(X_UID).is_locked_by_player()
	return {"index": index(b), "seq": seqs(b), "dict": b.to_dict(), "locked": locked}


## 对象身份：每对盘之间，同 UID 的实例、state、嵌套数组 / 字典、标签数组是不是同一个对象；定义资源与准入函数是不是共用
static func sharing(boards: Array) -> Dictionary:
	var out := {"inst": 0, "state": 0, "nest": 0, "tags": 0, "def_shared": 0, "def_pairs": 0, "filter_shared": 0}
	for i in boards.size():
		for j in range(i + 1, boards.size()):
			var a: GridInventory = boards[i]
			var b: GridInventory = boards[j]
			if is_same(a.only_tags, b.only_tags) or is_same(a.reject_tags, b.reject_tags):
				out["tags"] += 1
			if a.accept_filter == b.accept_filter:
				out["filter_shared"] += 1
			for it in a.items():
				var p := it as ItemInstance
				var q := b.get_item(p.uid)
				if q == null:
					continue
				out["def_pairs"] += 1
				if is_same(p, q):
					out["inst"] += 1
				if is_same(p.state, q.state):
					out["state"] += 1
				if p.def == q.def:
					out["def_shared"] += 1
				if p.state.has("nest") and q.state.has("nest"):
					if is_same(p.state["nest"], q.state["nest"]) or is_same(p.state["nest"]["arr"], q.state["nest"]["arr"]) \
						or is_same(p.state["nest"]["arr"][1], q.state["nest"]["arr"][1]) or is_same(p.state["nest"]["d"], q.state["nest"]["d"]):
						out["nest"] += 1
	return out


static func _watch(b: GridInventory) -> Dictionary:
	var sig := {"placed": 0, "changed": 0}
	b.placed.connect(func(_i: ItemInstance) -> void: sig["placed"] += 1)
	b.changed.connect(func() -> void: sig["changed"] += 1)
	return sig


# ---------------------------------------------------------------- 改

## 同一 UID 在一块盘上：移除 Z、移动 X、改 X 的嵌套数组与字典、解锁 X、多禁一格、准入标签加一个
static func mutate(b: GridInventory, to: Vector2i, tag: String) -> void:
	b.remove(Z_UID)
	var x := b.remove(X_UID)
	b.place(x, to, 0)
	(x.state["nest"]["arr"][1] as Array).append(tag)
	(x.state["nest"]["d"] as Dictionary)[tag] = true
	x.set_locked(false)
	b.set_blocked(Vector2i(4, 0), true)
	b.only_tags.append(StringName(tag))


static func run_all() -> Dictionary:
	var o := origin_board()
	var s1 := o.layout_copy()
	var s2 := o.layout_copy()
	var s11 := s1.layout_copy()
	var boards := [o, s1, s2, s11]
	var sigs: Array = []
	for b: GridInventory in boards:
		sigs.append(_watch(b))
	var base: Array = boards.map(func(b: GridInventory) -> Dictionary: return view(b))
	var share0 := sharing(boards)
	var keep_s2 := s2.get_item(X_UID)
	var keep_s1 := s1.get_item(X_UID)
	var fresh := {"filter_conn": s1.changed.get_connections().size() - 1, "meta": s1.get_meta(FaithState.SELECTED_META, &""),
		"growth": s1.growth_locks, "lock_all": s1.lock_all, "requires_bag": s1.requires_bag}
	# 第一轮：只改副本一
	mutate(s1, Vector2i(1, 0), "s1")
	var r1: Array = boards.map(func(b: GridInventory) -> Dictionary: return view(b))
	var sig1: Array = sigs.map(func(s: Dictionary) -> Dictionary: return s.duplicate())
	# 第二轮：换方向，改原盘与副本一的再复制（X 挪到不同的格）
	mutate(o, Vector2i(0, 1), "o")
	mutate(s11, Vector2i(1, 1), "s11")
	var r2: Array = boards.map(func(b: GridInventory) -> Dictionary: return view(b))
	var sig2: Array = sigs.map(func(s: Dictionary) -> Dictionary: return s.duplicate())
	var share2 := sharing(boards)
	# 判定
	var checks := {}
	checks["复制后四盘序列化相同"] = base[1]["dict"] == base[0]["dict"] and base[2]["dict"] == base[0]["dict"] and base[3]["dict"] == base[0]["dict"]
	checks["复制后四盘正反索引一致"] = base.all(func(v: Dictionary) -> bool: return bool(v["index"]["ok"]))
	checks["第一轮：原盘、副本二、再复制不变"] = r1[0]["dict"] == base[0]["dict"] and r1[2]["dict"] == base[2]["dict"] and r1[3]["dict"] == base[3]["dict"] \
		and r1[0]["seq"] == base[0]["seq"] and r1[0]["locked"] == true and r1[3]["locked"] == true
	checks["第一轮：副本一变了且索引一致"] = r1[1]["dict"] != base[1]["dict"] and bool(r1[1]["index"]["ok"]) and r1[1]["locked"] == false
	checks["第一轮：只有副本一发信号"] = sig1[0] == {"placed": 0, "changed": 0} and sig1[2] == {"placed": 0, "changed": 0} and sig1[3] == {"placed": 0, "changed": 0} \
		and int(sig1[1]["placed"]) == 1 and int(sig1[1]["changed"]) > 0
	checks["第二轮：副本一停在第一轮、副本二不变"] = r2[1]["dict"] == r1[1]["dict"] and r2[2]["dict"] == base[2]["dict"] and sig2[2] == {"placed": 0, "changed": 0} \
		and sig2[1] == sig1[1]
	checks["第二轮：原盘与再复制各按自己的改动、索引一致"] = bool(r2[0]["index"]["ok"]) and bool(r2[3]["index"]["ok"]) \
		and r2[0]["index"]["rev"][X_UID] == [Vector2i(0, 1)] and r2[3]["index"]["rev"][X_UID] == [Vector2i(1, 1)] and r2[1]["index"]["rev"][X_UID] == [Vector2i(1, 0)]
	checks["嵌套 state 各盘各一份"] = _arr(o) == [2, 3, "o"] and _arr(s1) == [2, 3, "s1"] and _arr(s2) == [2, 3] and _arr(s11) == [2, 3, "s11"]
	checks["准入标签各盘各一份"] = s2.only_tags == ([&"mod461_goods"] as Array[StringName]) and o.only_tags.size() == 2 and s1.only_tags.size() == 2
	checks["实例、state、嵌套容器、标签数组都不共用"] = share0["inst"] == 0 and share0["state"] == 0 and share0["nest"] == 0 and share0["tags"] == 0 \
		and share2["inst"] == 0 and share2["state"] == 0 and share2["nest"] == 0
	checks["定义资源与准入函数共用（只读）"] = share0["def_shared"] == share0["def_pairs"] and share0["filter_shared"] == 6
	checks["副本照抄开关与所选信仰，不带信号连接"] = fresh["meta"] == &"faith:mod461" and fresh["growth"] == true and fresh["lock_all"] == false \
		and fresh["requires_bag"] == true and fresh["filter_conn"] == 0
	checks["同盘实例身份两轮不变（移动的是同一个实例）"] = is_same(s2.get_item(X_UID), keep_s2) and is_same(s1.get_item(X_UID), keep_s1)
	var ok := true
	for k: String in checks:
		ok = ok and bool(checks[k])
	return {"base": base, "r1": r1, "r2": r2, "sig1": sig1, "sig2": sig2, "share0": share0, "share2": share2, "fresh": fresh,
		"checks": checks, "ok": ok}


static func _arr(b: GridInventory) -> Array:
	return (b.get_item(X_UID).state["nest"]["arr"][1] as Array).duplicate()


static func look(cfg: Mod461Config) -> Dictionary:
	var why := cfg.why()
	if why != "":
		return {"stopped": why}
	return run_all()
