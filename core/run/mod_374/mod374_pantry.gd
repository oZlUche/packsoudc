## MOD-374：食材仓批量烤制与满仓退回。照原 Roast.roast_pantry 在营地副本（MetaState.from_dict 读回的一份）上烤，
## 前后快照食材仓与普通仓库，按 UID 重建每件原料的去向（已转化 / 满仓放回 / 后面没烤 / 缺成品跳过 / 不是生肉），
## 核成品实收、编号消耗与放回的位置；另按同样顺序独立推算该有的结果作对照。与 MOD-132 的局内篝火分开
class_name Mod374Pantry
extends RefCounted

const R := preload("res://core/run/roast.gd")


## 营地副本：存档往返一份（原件不动）
static func copy(meta: MetaState, items: ItemDatabase) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), items, meta.rules)


## 食材仓里每件：uid → {id, rarity, raw, origin, rot}
static func pantry_rows(meta: MetaState) -> Dictionary:
	var out := {}
	if meta == null or meta.canteen == null or meta.canteen.store == null:
		return out
	for it in meta.canteen.store.items():
		var inst := it as ItemInstance
		out[inst.uid] = {"id": String(inst.def.id), "rarity": inst.def.rarity, "raw": R.is_raw_meat(inst.def), "organ": OrganTraits.is_organ(inst.def),
			"origin": [inst.origin.x, inst.origin.y], "rot": inst.rotation}
	return out


## 普通仓库里每件：uid → id
static func warehouse_rows(meta: MetaState) -> Dictionary:
	var out := {}
	for it in meta.warehouse.items():
		out[(it as ItemInstance).uid] = String((it as ItemInstance).def.id)
	return out


static func next_uid(meta: MetaState) -> int:
	var probe := meta.allocate_uid()
	meta._next_uid = probe     # 只看不占：把刚取的号退回去
	return probe


## 独立推算：按食材仓 items() 的顺序，逐件看是不是生肉、成品在不在、仓库放不放得下（在仓库副本上试放 1 格成品）。
## [{uid, id, want: converted | stopped_full | after_stop | no_product | not_raw, product}]
static func predict(meta: MetaState, items: ItemDatabase) -> Array:
	var sim := copy(meta, items)
	var out: Array = []
	var stopped := false
	for it in meta.canteen.store.items():
		var inst := it as ItemInstance
		var row := {"uid": inst.uid, "id": String(inst.def.id), "product": ""}
		if not R.is_raw_meat(inst.def):
			row["want"] = "not_raw"
		elif stopped:
			row["want"] = "after_stop"
		else:
			var tier: StringName = R.TIERS[clampi(inst.def.rarity, 0, R.TIERS.size() - 1)]
			var def := items.get_def(tier)
			if def == null:
				row["want"] = "no_product"
			else:
				row["product"] = String(tier)
				var trial := ItemInstance.create(def)
				if sim.warehouse.try_add(trial, true):
					row["want"] = "converted"
				else:
					row["want"] = "stopped_full"
					stopped = true
		out.append(row)
	return out


## 照原入口烤一次（就在 [param meta] 上）：{got, fate: [{uid, id, fate, moved}], new_in_wh: {uid: id}, uids_used, products,
## wasted_uids, gone}
static func roast(meta: MetaState, items: ItemDatabase) -> Dictionary:
	var before := pantry_rows(meta)
	var wh0 := warehouse_rows(meta)
	var n0 := next_uid(meta)
	var got := R.roast_pantry(meta, items)
	var after := pantry_rows(meta)
	var wh1 := warehouse_rows(meta)
	var n1 := next_uid(meta)
	var fresh := {}
	for u in wh1:
		if not wh0.has(u):
			fresh[u] = wh1[u]
	var fate: Array = []
	for u in before:
		var b: Dictionary = before[u]
		var row := {"uid": u, "id": b["id"]}
		if after.has(u):
			var a: Dictionary = after[u]
			row["fate"] = "kept"
			row["moved"] = a["origin"] != b["origin"] or int(a["rot"]) != int(b["rot"])
		else:
			row["fate"] = "converted"
			row["moved"] = false
		fate.append(row)
	var products := 0
	for id in got:
		products += int(got[id])
	return {"got": got, "fate": fate, "new_in_wh": fresh, "uids_used": n1 - n0, "products": products,
		"wasted_uids": (n1 - n0) - fresh.size(), "gone": fate.filter(func(r: Dictionary) -> bool: return r["fate"] == "converted").size()}


## 原入口与独立推算逐件对上：{ok, rows: [{uid, id, want, fate, moved}], first_diff}
static func compare(pred: Array, done: Dictionary) -> Dictionary:
	var by := {}
	for r in done["fate"]:
		by[int(r["uid"])] = r
	var rows: Array = []
	var first := {}
	for p in pred:
		var f: Dictionary = by.get(int(p["uid"]), {})
		var want := String(p["want"])
		var fate := String(f.get("fate", "?"))
		var ok := (want == "converted") == (fate == "converted")
		rows.append({"uid": p["uid"], "id": p["id"], "want": want, "fate": fate, "moved": f.get("moved", false), "ok": ok})
		if not ok and first.is_empty():
			first = rows[-1]
	return {"ok": first.is_empty(), "rows": rows, "first_diff": first}


## 一次看全：在营地副本上推算、烤、对照；原件不动。关 / 非布尔只照原入口在副本上烤
static func look(meta: MetaState, items: ItemDatabase, cfg: Variant = {}) -> Dictionary:
	var c := Mod374Config.from(cfg)
	var src := JSON.stringify(meta.to_dict())
	var cp := copy(meta, items)
	if c.why() != "":
		return {"why": c.why(), "got": R.roast_pantry(cp, items), "source_same": JSON.stringify(meta.to_dict()) == src}
	var pred := predict(cp, items)
	var done := roast(cp, items)
	var cmp := compare(pred, done)
	return {"why": "", "pred": pred, "done": done, "cmp": cmp, "copy": cp, "source_same": JSON.stringify(meta.to_dict()) == src}
