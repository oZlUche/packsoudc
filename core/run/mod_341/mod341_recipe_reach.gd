## MOD-341：锻造材料的来源与配方链可达性 —— 照 MaterialSupplyAudit.external_sources / reachable / audit 还原每一格「从哪来、怎么一步步做出来」。
## 两种口径：新档（= 原函数的 open：锁着的道具不算外部来源、要科技的配方不打）与全开（= 原函数的 full）。
## 每个道具给第一条可达链（照原闭包的同一顺序记下是哪一轮、哪张配方、用了哪几件），拿不到的给阻断原因（逐层往下追到底）。
## 另给「件数凑没凑够」：拿一份现有的件数（道具 id → 件数），照配方的固定料与材料格逐件分配，一件只顶一格。
## 止于来源资格：不改科技、配方或产量，不读不写存档。
class_name Mod341RecipeReach
extends RefCounted

const KEY := &"smith.recipe_reach"

const NEW := "new"     # 新档（原函数 open = true）
const FULL := "full"     # 全开（open = false）

## 阻断原因
const NO_DEF := "no_def"     # 库里没有这件
const NO_ITEM := "no_item"     # 这一格库里没有顶得上的
const LOCKED := "locked"     # 新档：有外部来源，但要解锁成就
const NO_SOURCE := "no_source"     # 没有外部来源，也没有配方产它
const TECH := "tech"     # 新档：这张配方要科技
const LOOP := "loop"     # 往下追回到了自己（只靠自身循环）
const MISSING := "missing"     # 这张配方缺料（sub 是缺的那件的原因）

## 追原因的最深层数（防真数据里很长的链刷屏）
const MAX_DEPTH := 8


## 照 MaterialSupplyAudit.reachable 的同一顺序做闭包，并记下每件是怎么来的：
## id → {"round", "how": "ext" | "smith" | "merge", "sources"（外部）| "recipe", "uses": [{"slot", "id", "need"}]}
static func trace(items: ItemDatabase, recipes: Array, merges: Array, ext: Dictionary, open: bool) -> Dictionary:
	var got := {}
	for id in ext:
		var d := items.get_def(StringName(String(id)))
		if d != null and (not open or d.requires_unlock == &""):
			got[String(id)] = {"round": 0, "how": "ext", "sources": ext[id]}
	var round_ := 0
	var changed := true
	while changed:
		changed = false
		round_ += 1
		for r in recipes:
			var rd := r as SmithRecipeDef
			if got.has(String(rd.output)) or (open and rd.tech != &""):
				continue
			var uses := _uses(rd, items, got, open)
			if not uses.is_empty() or (rd.inputs.is_empty() and rd.slots().is_empty()):
				got[String(rd.output)] = {"round": round_, "how": "smith", "recipe": String(rd.id), "uses": uses}
				changed = true
		for m in merges:
			var md := m as RecipeDef
			if got.has(String(md.output)):
				continue
			if md.inputs.all(func(i: StringName) -> bool: return got.has(String(i))):
				var uses: Array = []
				for i in md.inputs:
					uses.append({"slot": "id:" + String(i), "id": String(i), "need": 1})
				got[String(md.output)] = {"round": round_, "how": "merge", "recipe": String(md.id), "uses": uses}
				changed = true
	return got


## 能打就给用了哪几件（固定料 + 每格第一件顶得上的），不能打 = 空。资格判断照原 _recipe_ready
static func _uses(rd: SmithRecipeDef, items: ItemDatabase, got: Dictionary, open: bool) -> Array:
	var out: Array = []
	var fixed: Array = rd.inputs.keys()
	Ids.sort(fixed)
	for id in fixed:
		if not got.has(String(id)):
			return []
		out.append({"slot": "id:" + String(id), "id": String(id), "need": int(rd.inputs[id])})
	var slots := rd.slots()
	for i in slots.size():
		var slot := slots[i]
		var pick := ""
		for d in MaterialSupplyAudit.fitting_slot(slot, items):
			if got.has(String(d.id)) and (not open or d.requires_unlock == &""):
				pick = String(d.id)
				break
		if pick == "":
			return []
		out.append({"slot": _slot_key(rd, i, slot), "id": pick, "need": int(slot["count"])})
	return out


## 和 MaterialSupplyAudit.audit 里每格的 slot 键一样
static func _slot_key(rd: SmithRecipeDef, i: int, slot: Dictionary) -> String:
	return String(slot["material"]) if i < rd.material_inputs.size() else "%s@%d" % [slot["material"], i]


## 第一条可达链：按依赖先后排的步骤 [{"id", "how", "round", "recipe"?, "uses"?, "kinds"?}]；拿不到 = 空
static func chain(id: String, trc: Dictionary) -> Array:
	var out: Array = []
	if trc.has(id):
		_visit(id, trc, {}, out)
	return out


static func _visit(id: String, trc: Dictionary, seen: Dictionary, out: Array) -> void:
	if seen.has(id) or not trc.has(id):
		return
	seen[id] = true
	var e: Dictionary = trc[id]
	if e["how"] == "ext":
		var kinds := {}
		for s in e["sources"]:
			kinds["%s@%s" % [s["kind"], s["where"]]] = true
		var k: Array = kinds.keys()
		k.sort()
		out.append({"id": id, "how": "ext", "round": 0, "kinds": k})
		return
	for u in e["uses"]:
		_visit(String(u["id"]), trc, seen, out)
	out.append({"id": id, "how": e["how"], "round": e["round"], "recipe": e["recipe"], "uses": e["uses"]})


## 拿不到的原因（拿得到 = {}）：{"code", "id", "gate"?, "producers": [每张产它的配方 {"recipe", "code", "need"?, "tech"?, "sub"?}], "cycle"?}
static func why_not(id: String, items: ItemDatabase, recipes: Array, merges: Array, ext: Dictionary, trc: Dictionary, open: bool,
		stack: Array = []) -> Dictionary:
	if trc.has(id):
		return {}
	var d := items.get_def(StringName(id))
	if d == null:
		return {"code": NO_DEF, "id": id}
	if stack.has(id):
		return {"code": LOOP, "id": id, "cycle": stack.slice(stack.find(id)) + [id]}
	var locked := open and ext.has(id) and d.requires_unlock != &""
	var prods: Array = []
	if stack.size() < MAX_DEPTH:
		var down: Array = stack + [id]
		for r in recipes:
			var rd := r as SmithRecipeDef
			if String(rd.output) == id:
				prods.append(_why_recipe(rd, items, recipes, merges, ext, trc, open, down))
		for m in merges:
			var md := m as RecipeDef
			if String(md.output) != id:
				continue
			for i in md.inputs:
				if not trc.has(String(i)):
					prods.append({"recipe": "merge:" + String(md.id), "code": MISSING, "need": "id:" + String(i),
						"sub": why_not(String(i), items, recipes, merges, ext, trc, open, down)})
					break
	var out := {"code": NO_SOURCE, "id": id, "producers": prods}
	if locked:
		out["code"] = LOCKED
		out["gate"] = String(d.requires_unlock)
	elif not prods.is_empty():
		out["code"] = LOOP if prods.all(func(p: Dictionary) -> bool: return _loops(p)) else String(prods[0]["code"])
		if out["code"] == LOOP:
			out["cycle"] = _cycle_of(prods[0])
	return out


static func _why_recipe(rd: SmithRecipeDef, items: ItemDatabase, recipes: Array, merges: Array, ext: Dictionary, trc: Dictionary, open: bool,
		down: Array) -> Dictionary:
	var rid := "smith:" + String(rd.id)
	if open and rd.tech != &"":
		return {"recipe": rid, "code": TECH, "tech": String(rd.tech)}
	var fixed: Array = rd.inputs.keys()
	Ids.sort(fixed)
	for i in fixed:
		if not trc.has(String(i)):
			return {"recipe": rid, "code": MISSING, "need": "id:" + String(i), "sub": why_not(String(i), items, recipes, merges, ext, trc, open, down)}
	var slots := rd.slots()
	for k in slots.size():
		var slot := slots[k]
		var fits := MaterialSupplyAudit.fitting_slot(slot, items)
		if fits.is_empty():
			return {"recipe": rid, "code": MISSING, "need": _slot_key(rd, k, slot), "sub": {"code": NO_ITEM}}
		var ok := fits.any(func(fd: ItemDef) -> bool: return trc.has(String(fd.id)) and (not open or fd.requires_unlock == &""))
		if not ok:
			return {"recipe": rid, "code": MISSING, "need": _slot_key(rd, k, slot), "sub": why_not(String(fits[0].id), items, recipes, merges, ext, trc, open, down)}
	return {"recipe": rid, "code": MISSING, "need": ""}


static func _loops(p: Dictionary) -> bool:
	var sub: Dictionary = p.get("sub", {})
	return not sub.is_empty() and sub.get("code", "") == LOOP


static func _cycle_of(p: Dictionary) -> Array:
	var sub: Dictionary = p.get("sub", {})
	return sub.get("cycle", [])


## 原因压成一行给表看：「missing smith:up → id:t_sword → no_source」
static func why_line(w: Dictionary) -> String:
	if w.is_empty():
		return ""
	var parts: Array[String] = [String(w["code"])]
	if w.has("gate"):
		parts[0] += "(%s)" % w["gate"]
	if w.has("cycle"):
		parts[0] += "[%s]" % " > ".join(w["cycle"])
	var prods: Array = w.get("producers", [])
	if not prods.is_empty() and w["code"] != LOOP:
		var p: Dictionary = prods[0]
		parts.append(String(p["recipe"]) + ((" " + String(p["tech"])) if p.has("tech") else ""))
		if p.has("need") and String(p["need"]) != "":
			parts.append(String(p["need"]))
		var sub: Dictionary = p.get("sub", {})
		if not sub.is_empty():
			parts.append(why_line(sub) if sub.has("id") else String(sub["code"]))
	return " → ".join(parts)


## 一份完整的说明：原审计 + 两种口径的追踪；每格 {"recipe", "slot", "need", "status"（原结论）, "kinds",
## "new" / "full": {"ok", "id"（第一件拿得到的）, "chain", "why"（拿不到时第一件候选的原因）}}；"same" = 追踪集合与原 reachable 一样
static func explain(items: ItemDatabase, enemies: EnemyDatabase, recipes: Array = [], merges: Array = [], ext: Dictionary = {}) -> Dictionary:
	if recipes.is_empty():
		recipes = SmithRecipeDef.load_all()
	if merges.is_empty():
		merges = RecipeDef.load_all()
	if ext.is_empty():
		ext = MaterialSupplyAudit.external_sources(items, enemies)
	var res := MaterialSupplyAudit.audit(items, enemies, recipes, merges, ext)
	var trc := {NEW: trace(items, recipes, merges, ext, true), FULL: trace(items, recipes, merges, ext, false)}
	var same := _keys(trc[NEW]) == _keys(res["open"]) and _keys(trc[FULL]) == _keys(res["full"])
	var rows: Array = []
	for row in res["slots"]:
		var out := {"recipe": row["recipe"], "slot": row["slot"], "need": row["need"], "status": row["status"], "kinds": row["kinds"]}
		for mode in [NEW, FULL]:
			out[mode] = _slot_view(row, items, recipes, merges, ext, trc[mode], mode == NEW)
		rows.append(out)
	return {"rows": rows, "trace": trc, "same": same, "audit": res}


static func _slot_view(row: Dictionary, items: ItemDatabase, recipes: Array, merges: Array, ext: Dictionary, trc: Dictionary, open: bool) -> Dictionary:
	var its: Array = row["items"]
	if its.is_empty():
		return {"ok": false, "id": "", "chain": [], "why": {"code": NO_ITEM}}
	for it in its:
		var id := String(it["id"])
		var d := items.get_def(StringName(id))
		if trc.has(id) and (not open or d == null or d.requires_unlock == &"" or String(row["slot"]).begins_with("id:")):
			return {"ok": true, "id": id, "chain": chain(id, trc), "why": {}}
	var first := String(its[0]["id"])
	var w := why_not(first, items, recipes, merges, ext, trc, open)
	if w.is_empty():     # 拿得到，但新档不认锁着的件顶材料格
		w = {"code": LOCKED, "id": first, "gate": String(items.get_def(StringName(first)).requires_unlock)}
	return {"ok": false, "id": "", "chain": [], "why": w}


static func _keys(d: Dictionary) -> Array:
	var k: Array = d.keys().map(func(x) -> String: return String(x))
	k.sort()
	return k


## 一张配方整件能不能做（所有格都拿得到、新档不要科技）+ 产物的第一条链
static func recipe_view(rd: SmithRecipeDef, trc: Dictionary, open: bool) -> Dictionary:
	var out := String(rd.output)
	var e: Dictionary = trc.get(out, {})
	return {"recipe": String(rd.id), "output": out, "made_here": not e.is_empty() and e.get("recipe", "") == String(rd.id),
		"reachable": not e.is_empty(), "tech_blocked": open and rd.tech != &"", "chain": chain(out, trc)}


## 件数凑没凑够：have = 道具 id → 件数（现有的）。固定料要那个 id 够数；材料格一件顶一格，门槛高的格先挑、挑够格的最低档。
## {"ok", "short": [{"slot", "need", "got"}], "used": {id: n}}。和「拿得到」是两回事：来源存在不等于这份件数够
static func fill(rd: SmithRecipeDef, have: Dictionary, items: ItemDatabase) -> Dictionary:
	var left := {}
	for id in have:
		left[String(id)] = int(have[id])
	var used := {}
	var short: Array = []
	var fixed: Array = rd.inputs.keys()
	Ids.sort(fixed)
	for id in fixed:
		var need := int(rd.inputs[id])
		var n := mini(need, int(left.get(String(id), 0)))
		left[String(id)] = int(left.get(String(id), 0)) - n
		used[String(id)] = int(used.get(String(id), 0)) + n
		if n < need:
			short.append({"slot": "id:" + String(id), "need": need, "got": n})
	var slots := rd.slots()
	var order: Array = range(slots.size())
	order.sort_custom(func(a: int, b: int) -> bool: return int(slots[a]["min"]) > int(slots[b]["min"]) if int(slots[a]["min"]) != int(slots[b]["min"]) else a < b)
	for k in order:
		var slot: Dictionary = slots[k]
		var need := int(slot["count"])
		var got := 0
		for d in MaterialSupplyAudit.fitting_slot(slot, items):
			var id := String(d.id)
			while got < need and int(left.get(id, 0)) > 0:
				left[id] = int(left[id]) - 1
				used[id] = int(used.get(id, 0)) + 1
				got += 1
		if got < need:
			short.append({"slot": _slot_key(rd, k, slot), "need": need, "got": got})
	return {"ok": short.is_empty(), "short": short, "used": used}
