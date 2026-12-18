## MOD-294：掉落 / 搜索物品清单的赐福替换逐位解释（只读）。
## 照 Blessings.substitute 的判断和取随机顺序逐位说明：能不能赐福（不能的原因）、候选来自已奉的神还是未奉时的有变体诸神、
## 掷出的值、中没中、挑到哪位神、结果是什么。只读现有变体，不派生新物品，不碰合成和包内转化。
## preview 用随机流的副本，不动传入的流；explain 照原样吃传入的流（和原函数吃的一样多），可以直接代替原调用拿结果。
class_name Mod294BlessExplain
extends RefCounted

const KEY := &"loot.bless_explain"

## 不能赐福的原因，顺序照 Blessings.eligible 的判断
const WHY_ORDER := [&"bag", &"faith_item", &"sealed", &"keepsake", &"blessed", &"signature", &"unique", &"lesser", &"ticket", &"commission"]


## 一件不能赐福的第一个原因；能赐福 &""；没这件 &"not_found"
static func ineligible_why(def: ItemDef) -> StringName:
	if def == null:
		return &"not_found"
	if def.is_bag:
		return &"bag"
	if def.has_faith():
		return &"faith_item"
	if def.is_sealed():
		return &"sealed"
	if def.is_keepsake():
		return &"keepsake"
	if def.is_blessed():
		return &"blessed"
	if def.is_signature():
		return &"signature"
	if def.is_unique():
		return &"unique"
	if def.is_lesser():
		return &"lesser"
	if def.is_ticket():
		return &"ticket"
	if def.is_commission():
		return &"commission"
	return &""


## 随机流副本（种子和当前位置都一样）
static func copy_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng == null:
		return null
	var c := RandomNumberGenerator.new()
	c.seed = rng.seed
	c.state = rng.state
	return c


## 逐位解释并吃掉传入的流（和 Blessings.substitute 吃的一样）。返回 {out, rows, draws}
static func explain(ids: Array[StringName], db: ItemDatabase, active_faith: StringName, faith_ids: Array,
		chance_idle: float, chance_active: float, rng: RandomNumberGenerator) -> Dictionary:
	var out: Array[StringName] = []
	var rows: Array = []
	var draws := 0
	for at in ids.size():
		var id: StringName = ids[at]
		var def := db.get_def(id) if db != null else null
		var row := {"at": at, "id": id, "why": &"", "source": &"none", "cands": [], "chance": 0.0,
			"roll": -1.0, "hit": false, "pick": -1, "faith": &"", "out": id, "changed": false}
		var why := ineligible_why(def)
		if why == &"" and rng == null:
			why = &"no_rng"
		row["why"] = why
		if why == &"":
			if active_faith != &"":
				row["source"] = &"active"
				row["chance"] = chance_active
				if Blessings.variant_of(db, id, active_faith) != null:
					row["cands"] = [active_faith]
					var r := rng.randf()
					draws += 1
					row["roll"] = r
					if r < chance_active:
						row["hit"] = true
						row["faith"] = active_faith
				else:
					row["why"] = &"no_variant"
			else:
				row["source"] = &"idle"
				row["chance"] = chance_idle
				var cands := Blessings.faiths_with_variant(db, id, faith_ids)
				row["cands"] = Array(cands)
				if cands.is_empty():
					row["why"] = &"no_variant"
				else:
					var r := rng.randf()
					draws += 1
					row["roll"] = r
					if r < chance_idle:
						var k := rng.randi_range(0, cands.size() - 1)
						draws += 1
						row["hit"] = true
						row["pick"] = k
						row["faith"] = cands[k]
		if bool(row["hit"]):
			row["out"] = Blessings.variant_id(id, row["faith"])
			row["changed"] = true
		out.append(row["out"])
		rows.append(row)
	return {"out": out, "rows": rows, "draws": draws}


## 只看：用流的副本解释，传入的流原样不动
static func preview(ids: Array[StringName], db: ItemDatabase, active_faith: StringName, faith_ids: Array,
		chance_idle: float, chance_active: float, rng: RandomNumberGenerator) -> Dictionary:
	return explain(ids, db, active_faith, faith_ids, chance_idle, chance_active, copy_rng(rng))


## 照神坛模块的入口解释一局：模块暂停 / 这局没开信仰时原样返回、不取随机（why = module_paused / faith_off）
static func for_run(run: RunState, ids: Array[StringName], chance_idle: float, chance_active: float,
		rng: RandomNumberGenerator, eat := false) -> Dictionary:
	var altar := AltarModule.of(run) if run != null else null
	var gate := &""
	if altar != null and altar.paused:
		gate = &"module_paused"
	elif run == null or not run.faith_enabled:
		gate = &"faith_off"
	if gate != &"":
		var rows: Array = []
		for at in ids.size():
			rows.append({"at": at, "id": ids[at], "why": gate, "source": &"none", "cands": [], "chance": 0.0,
				"roll": -1.0, "hit": false, "pick": -1, "faith": &"", "out": ids[at], "changed": false})
		return {"out": ids.duplicate(), "rows": rows, "draws": 0}
	var use := rng if eat else copy_rng(rng)
	return explain(ids, run.items, run.active_faith_id(), run.faith_defs.keys(), chance_idle, chance_active, use)


## 对照原函数：同一位置的两份流分别跑解释和 Blessings.substitute，比结果、件数、顺序和之后的下一个随机值
static func check(ids: Array[StringName], db: ItemDatabase, active_faith: StringName, faith_ids: Array,
		chance_idle: float, chance_active: float, rng: RandomNumberGenerator) -> Dictionary:
	var a := copy_rng(rng)
	var b := copy_rng(rng)
	var e := explain(ids, db, active_faith, faith_ids, chance_idle, chance_active, a)
	var want := Blessings.substitute(ids, db, active_faith, faith_ids, chance_idle, chance_active, b)
	var same_out: bool = e["out"] == want
	var na := a.randf() if a != null else -1.0
	var nb := b.randf() if b != null else -1.0
	return {"ok": same_out and na == nb, "same_out": same_out, "same_next": na == nb, "want": want, "got": e["out"],
		"next": na, "draws": e["draws"]}
