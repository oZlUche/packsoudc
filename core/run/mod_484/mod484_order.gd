## MOD-484：物品自带和套装解锁的掉落效果次序。
## 原 SetTracker：item_effects_in_scope 按棋盘上实例 UID 升序取定义自带的该作用域效果（地上不算）；set_effects_in_scope 按在场套装编号排序、
## 档位按表序、档内按效果顺序；effects_in_scope = 先物品后套装。RunState._loot_context 每次新建 LootContext 依次施加。
## 这里用自己的棋盘记录独立排出每一步该有的来源，用不交换的通用掉落修改（Mod484Mark）核终值；逐项核多计与漏计，连续查询用新上下文不得累积。
## 固定增益为空，不重做增益聚合或套装通知；只读，不改宿主。
class_name Mod484Order
extends RefCounted

## 标签 → [套装, 是否包, 边长, 自带效果]；效果写法：M:标记 = 掉落，O:标记 = 地图，shared = 同一个掉落资源
const ITEMS := {
	"ia": ["m484_a", false, 1, ["M:ia"]],
	"ia2": ["m484_a", false, 1, []],
	"ib": ["m484_b", false, 1, ["M:ib", "O:ib_o"]],
	"ix": ["", false, 1, ["shared", "M:ix"]],
	"ig": ["", false, 1, ["M:ig"]],
	"pack": ["", true, 4, ["M:pack"]],
	"bag_a": ["m484_a", true, 2, ["M:baga"]],
}

## 套装 → 档位表（表序）：[件数, 效果]；a 档位表乱序 [3, 1]；b 的 2 档挂着 shared。注册次序 b 在前。
const TIERS := {
	&"m484_b": [[2, ["M:b2a", "shared"]], [4, ["M:b4a"]]],
	&"m484_a": [[3, ["M:a3a", "O:a3o", "M:a3b"]], [1, ["M:a1a"]]],
}


static func scenes() -> Array:
	return [
		{"name": "放入次序与 UID 相反", "ops": [["bind", "plain"], ["put", "ix", 9], ["put", "ib", 7], ["put", "ia", 5], ["put", "ia2", 3]]},
		{"name": "两套同时跨档", "ops": [["bind", "plain"], ["begin"], ["put", "ia", 11], ["put", "ia", 12], ["put", "ia2", 13], ["put", "ib", 14], ["put", "ib", 15], ["end"]]},
		{"name": "同一效果两个来源", "ops": [["bind", "plain"], ["put", "ix", 21], ["put", "ib", 23], ["put", "ib", 22]]},
		{"name": "单件未成套", "ops": [["bind", "plain"], ["put", "ib", 31]]},
		{"name": "撤档", "ops": [["bind", "plain"], ["put", "ia", 41], ["put", "ia", 42], ["put", "ia", 43], ["take", 43], ["take", 42], ["take", 41]]},
		{"name": "地面物", "ops": [["bind", "plain"], ["ground", "ig", 51], ["ground", "ia", 53], ["put", "ia", 52]]},
		{"name": "作包用的", "ops": [["bind", "packed"], ["put", "pack", 61], ["put", "bag_a", 62], ["put", "ia", 63]]},
		{"name": "空追踪器", "ops": [["q"], ["bind", "plain"], ["put", "ia", 71], ["bind", "none"], ["put", "ib", 72]]},
		{"name": "无套装库", "db": false, "ops": [["bind", "plain"], ["put", "ia", 81], ["put", "ib", 82], ["put", "ib", 83]]},
	]


static func scene(name: String) -> Dictionary:
	for s: Dictionary in scenes():
		if String(s["name"]) == name:
			return s
	return {}


# ---------- 资源 ----------

static func _effect(spec: String, pool: Dictionary) -> Effect:
	if pool.has(spec):
		return pool[spec]
	var e: Effect
	if spec.begins_with("O:"):
		var o := Mod484Other.new()
		o.tag = spec.substr(2)
		e = o
	else:
		var m := Mod484Mark.new()
		m.tag = spec.substr(2) if spec.begins_with("M:") else spec
		e = m
	pool[spec] = e
	return e


static func _effects(specs: Array, pool: Dictionary) -> Array[Effect]:
	var out: Array[Effect] = []
	for s: String in specs:
		out.append(_effect(s, pool))
	return out


static func build(with_db: bool) -> Dictionary:
	var pool := {}
	var defs := {}
	for label: String in ITEMS:
		var spec: Array = ITEMS[label]
		var d := ItemDef.new()
		d.id = StringName("m484_" + label)
		d.shape = ItemShape.new()
		var cs: Array[Vector2i] = []
		for y in int(spec[2]):
			for x in int(spec[2]):
				cs.append(Vector2i(x, y))
		d.shape.cells = cs
		d.is_bag = bool(spec[1])
		d.set_id = StringName(String(spec[0]))
		d.effects = _effects(spec[3], pool)
		defs[label] = d
	var db: SetDatabase = null
	if with_db:
		db = SetDatabase.new()
		for sid: StringName in TIERS:
			var sd := ItemSetDef.new()
			sd.id = sid
			sd.count_mode = ItemSetDef.CountMode.INSTANCES
			var tiers: Array[SetTier] = []
			for row: Array in TIERS[sid]:
				var t := SetTier.new()
				t.pieces = int(row[0])
				t.effects = _effects(row[1], pool)
				tiers.append(t)
			sd.tiers = tiers
			db.register(sd)
	var names := {}
	for spec: String in pool:
		names[(pool[spec] as Object).get_instance_id()] = spec.substr(2) if spec.contains(":") else spec
	return {"defs": defs, "db": db, "names": names}


# ---------- 独立计算 ----------

static func _in_scope(spec: String, scope: StringName) -> bool:
	return (scope == EffectScope.MAP) == spec.begins_with("O:")


static func _name(spec: String) -> String:
	return spec.substr(2) if spec.contains(":") else spec


static func expect_items(on: Dictionary, scope: StringName) -> Array:
	var uids: Array = on.keys()
	uids.sort()
	var out: Array = []
	for uid: int in uids:
		for spec: String in ITEMS[on[uid]][3]:
			if _in_scope(spec, scope):
				out.append(_name(spec))
	return out


static func expect_counts(on: Dictionary, packed: bool) -> Dictionary:
	var out := {}
	for uid: int in on:
		var spec: Array = ITEMS[on[uid]]
		var sid := StringName(String(spec[0]))
		if sid == &"" or (packed and bool(spec[1])):
			continue
		out[sid] = int(out.get(sid, 0)) + 1
	return out


static func expect_sets(counts: Dictionary, scope: StringName, with_db: bool) -> Array:
	var out: Array = []
	if not with_db:
		return out
	var ids: Array = counts.keys().map(func(k: StringName) -> String: return String(k))
	ids.sort()     # 按文字排；StringName 直接 sort 不按文字
	for s: String in ids:
		var sid := StringName(s)
		if not TIERS.has(sid):
			continue
		for row: Array in TIERS[sid]:
			if int(counts[sid]) >= int(row[0]):
				for spec: String in row[1]:
					if _in_scope(spec, scope):
						out.append(_name(spec))
	return out


# ---------- 原入口 ----------

static func _labels(list: Array, names: Dictionary) -> Array:
	return list.map(func(e: Object) -> String: return String(names.get(e.get_instance_id(), "?")))


static func _apply(list: Array) -> Dictionary:
	var ctx := LootContext.new()
	for e: LootEffect in list:
		e.modify(ctx)
	return {"trace": ctx.get_meta(&"m484_trace", []), "fold": int(ctx.get_meta(&"m484_fold", 0)), "rolls": ctx.rolls}


static func read(t: SetTracker, names: Dictionary) -> Dictionary:
	return {
		"items": _labels(t.item_effects_in_scope(EffectScope.LOOT), names),
		"sets": _labels(t.set_effects_in_scope(EffectScope.LOOT), names),
		"all": _labels(t.effects_in_scope(EffectScope.LOOT), names),
		"map": _labels(t.effects_in_scope(EffectScope.MAP), names),
	}


static func run(sc: Dictionary) -> Dictionary:
	var with_db := bool(sc.get("db", true))
	var b := build(with_db)
	var defs: Dictionary = b["defs"]
	var names: Dictionary = b["names"]
	var tracker := SetTracker.create(b["db"])
	var boards := {"plain": GridInventory.new(Vector2i(4, 4), 4841, false), "packed": GridInventory.new(Vector2i(6, 4), 4842, true)}
	var ground := ItemStash.new(4843, 0)
	var rs := RunState.new()
	rs.tracker = tracker
	var on := {"plain": {}, "packed": {}}
	var slot := {"plain": 0, "packed": 0}
	var bound := ""
	var batch := false
	var counted := {}
	var rows: Array = []
	var bad: Array = []
	for op: Array in sc["ops"]:
		var act := String(op[0])
		var tag := " ".join(op.map(func(x: Variant) -> String: return str(x)))
		var recount := false
		match act:
			"bind":
				var who := String(op[1])
				var g: GridInventory = boards.get(who, null)
				tracker.bind(g)
				bound = who if g != null else ""
				recount = true
			"put":
				var label := String(op[1])
				var inst := ItemInstance.create_preview(defs[label], 0, 1)
				inst.uid = int(op[2])
				var who := bound if bound != "" else "plain"
				var g: GridInventory = boards[who]
				var at: Vector2i
				if label == "pack":
					at = Vector2i.ZERO
				elif label == "bag_a":
					at = Vector2i(4, 0)
				else:
					@warning_ignore("integer_division")
					at = Vector2i(int(slot[who]) % 4, int(slot[who]) / 4)
					slot[who] = int(slot[who]) + 1
				if g.place(inst, at, 0):
					(on[who] as Dictionary)[inst.uid] = label
				else:
					bad.append("%s：没放上" % tag)
				recount = who == bound and not batch
			"take":
				var g: GridInventory = boards[bound]
				if g.remove(int(op[1])) == null:
					bad.append("%s：没撤下" % tag)
				(on[bound] as Dictionary).erase(int(op[1]))
				recount = not batch
			"ground":
				var inst := ItemInstance.create_preview(defs[String(op[1])], 0, 1)
				inst.uid = int(op[2])
				ground.admit(inst)
			"begin":
				(boards[bound] as GridInventory).begin_batch()
				batch = true
			"end":
				(boards[bound] as GridInventory).end_batch()
				batch = false
				recount = true
		var here: Dictionary = on[bound] if bound != "" else {}
		if recount:
			counted = expect_counts(here, bound == "packed")
		var want := {
			"items": expect_items(here, EffectScope.LOOT),
			"sets": expect_sets(counted, EffectScope.LOOT, with_db),
		}
		want["all"] = (want["items"] as Array) + (want["sets"] as Array)
		want["map"] = expect_items(here, EffectScope.MAP) + expect_sets(counted, EffectScope.MAP, with_db)
		var got := read(tracker, names)
		for k: String in ["items", "sets", "all", "map"]:
			if str(got[k]) != str(want[k]):
				bad.append("%s：%s 预期 %s 实得 %s（多 %s，漏 %s）" % [tag, k, want[k], got[k], _minus(got[k], want[k]), _minus(want[k], got[k])])
		# 终值：两次查询各用新上下文
		var once := _apply(tracker.effects_in_scope(EffectScope.LOOT))
		var again := _apply(tracker.effects_in_scope(EffectScope.LOOT))
		var fold_want := Mod484Mark.fold_of(want["all"])
		if int(once["fold"]) != fold_want or str(once["trace"]) != str(want["all"]):
			bad.append("%s：终值 %d != %d" % [tag, once["fold"], fold_want])
		if str(once) != str(again):
			bad.append("%s：连续查询不一致" % tag)
		var c1 := rs._loot_context()
		var c2 := rs._loot_context()
		var run_trace: Array = c1.get_meta(&"m484_trace", [])
		if str(run_trace) != str(want["all"]) or int(c1.get_meta(&"m484_fold", 0)) != fold_want:
			bad.append("%s：_loot_context 次序 %s" % [tag, run_trace])
		if str(c2.get_meta(&"m484_trace", [])) != str(run_trace) or c2.rolls != c1.rolls:
			bad.append("%s：_loot_context 连续两次不一致" % tag)
		rows.append({"op": tag, "want": want, "got": got, "fold": once["fold"], "rolls": once["rolls"], "run_rolls": c1.rolls,
			"mid": batch, "counted": counted.duplicate()})
	# 同一上下文施两次（对照：不是原入口的用法，只说明标记会累加）
	var reuse := LootContext.new()
	for _i in 2:
		for e: LootEffect in tracker.effects_in_scope(EffectScope.LOOT):
			e.modify(reuse)
	var reused: Array = reuse.get_meta(&"m484_trace", [])
	tracker.bind(null)
	rs.tracker = null
	return {"name": sc["name"], "rows": rows, "bad": bad, "reuse": reused.size()}


static func _minus(a: Array, b: Array) -> Array:
	var left := b.duplicate()
	var out: Array = []
	for x: Variant in a:
		var i := left.find(x)
		if i >= 0:
			left.remove_at(i)
		else:
			out.append(x)
	return out


static func look(cfg: Mod484Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod484Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var out: Array = []
	for s: Dictionary in scenes():
		out.append(run(s))
	return {"rows": out}
