## MOD-227：实物顶替摆放与被顶出物品归还，对照 [method GridInventory.place_displacing]（挤出挡路的普通物品交还调用方）
## 与 [method GridInventory._put_back]（放不成时摆回原位）。
## - [method plan]：只读。绑定真实目标格、朝向、会被顶出的实物与各自原位；在棋盘副本上跑一遍原版看成不成
## - [method commit]：核凭据（棋盘布局与摆放顺序、这件的号与名、它此刻不在任何容器）后在真棋盘上跑原版一次；
##   原版拒了核棋盘原样；成功后被顶出的按顺序交给调用方给的容器，交不下任何一件就整笔复原（这件拿下、顶出的回原位、顺序不变）
## 只做普通实物：包、合成、试摆草稿、整包替换不接。随身之物原版不拦（[method GridInventory.any_locked] 不看钉住），这里拒。
class_name Mod227Displace
extends RefCounted


static func _copy(g: GridInventory, db: ItemDatabase) -> GridInventory:
	var out := GridInventory.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())), db, g.size)
	out.id = g.id
	out.requires_bag = g.requires_bag
	out.loose_cells = g.loose_cells
	out.only_tags = g.only_tags.duplicate()
	out.reject_tags = g.reject_tags.duplicate()
	out.accept_filter = g.accept_filter
	out.growth_locks = g.growth_locks
	out.lock_all = g.lock_all
	return out


## 布局：按 uid 排 [uid, x, y, rot, placed_seq]
static func layout(g: GridInventory) -> Array:
	var out: Array = []
	for it in g.items():
		var i := it as ItemInstance
		out.append([i.uid, i.origin.x, i.origin.y, i.rotation, i.placed_seq])
	out.sort()
	return out


static func stamp(g: GridInventory, inst: ItemInstance, origin: Vector2i, rot: int) -> String:
	return JSON.stringify([g.id, layout(g), g.place_seq, inst.uid if inst != null else 0,
		String(inst.def.id) if inst != null and inst.def != null else "", origin.x, origin.y, rot]).md5_text()


## {ok, why, victims: [{uid, id, origin, rot}], target: {origin, rot}, stamp, detail}
static func plan(g: GridInventory, inst: ItemInstance, origin: Vector2i, rot: int, db: ItemDatabase, cfg: Variant = null) -> Dictionary:
	var key := Mod227Keys.resolve(cfg)
	var out := {"ok": false, "why": "", "victims": [], "target": {"origin": [origin.x, origin.y], "rot": rot},
		"stamp": "", "assist": bool(key["on"]), "assist_why": String(key["why"]), "detail": []}
	if g == null or inst == null or inst.def == null:
		out["why"] = "no_item"
		return out
	if g.acts_as_bag(inst.def):
		out["why"] = "bag"
		return out
	if g.has_item(inst.uid):
		out["why"] = "same_uid"
		return out
	if inst.container_id != 0:
		out["why"] = "not_free"
		return out
	if not g.terrain_allows(inst.def, origin, rot):
		out["why"] = "terrain"
		return out
	var hit := g.displaced_by(inst.def, origin, rot, inst.uid)
	for uid in hit:
		var v := g.get_item(uid)
		if g.acts_as_bag(v.def):
			out["why"] = "bag_in_way"
			return out
		if g.is_locked(uid):
			out["why"] = "locked"
			return out
		if v.is_pinned():
			out["why"] = "pinned"
			return out
		out["victims"].append({"uid": uid, "id": String(v.def.id), "origin": [v.origin.x, v.origin.y], "rot": v.rotation})
	var c := _copy(g, db)
	var ghost := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(inst.to_dict())), db)
	ghost.uid = inst.uid
	ghost.container_id = 0
	if c.place_displacing(ghost, origin, rot) == null:
		out["why"] = "refused"
		return out
	out["ok"] = true
	out["stamp"] = stamp(g, inst, origin, rot)
	if bool(key["on"]):
		out["detail"] = (out["victims"] as Array).duplicate(true)
	return out


## {ok, why, returned: [{uid, id, from: [x, y], rot}], notices: {grid, to}}
static func commit(g: GridInventory, inst: ItemInstance, p: Dictionary, to: ItemContainer = null) -> Dictionary:
	var out := {"ok": false, "why": "", "returned": [], "notices": {"grid": 0, "to": 0}}
	if not bool(p.get("ok", false)):
		out["why"] = String(p.get("why", "refused"))
		return out
	var o: Array = p["target"]["origin"]
	var at := Vector2i(int(o[0]), int(o[1]))
	var rot := int(p["target"]["rot"])
	if inst == null or inst.container_id != 0 or stamp(g, inst, at, rot) != String(p["stamp"]):
		out["why"] = "changed"
		return out
	var before := layout(g)
	var seq0 := g.place_seq
	var cnt := {"grid": 0, "to": 0}
	var on_g := func() -> void: cnt["grid"] += 1
	var on_t := func() -> void: cnt["to"] += 1
	g.changed.connect(on_g)
	if to != null:
		to.changed.connect(on_t)
	g.begin_batch()
	var got: Variant = g.place_displacing(inst, at, rot)
	if got == null:
		g.end_batch()
		out["why"] = "refused_live" if layout(g) == before else "residue"
	else:
		var victims: Array = got
		var homes: Array = []
		for v in victims:
			homes.append([(v as ItemInstance).uid, String((v as ItemInstance).def.id), _origin_of(p, (v as ItemInstance).uid), _rot_of(p, (v as ItemInstance).uid)])
		var placed: Array = []
		var fail := false
		if to != null:
			to.begin_batch()
			for v in victims:
				if to.admit(v):
					placed.append(v)
				else:
					fail = true
					break
		if fail:
			for v in placed:
				to.remove((v as ItemInstance).uid)
			g.remove(inst.uid)
			inst.container_id = 0
			for i in victims.size():
				var vi := victims[i] as ItemInstance
				vi.container_id = g.id     # 原样放回，不算重新置入（同原版 _put_back）
				g.place(vi, homes[i][2], homes[i][3])
			g.place_seq = seq0
			out["why"] = "return_failed" if layout(g) == before else "residue"
		else:
			out["ok"] = true
			out["why"] = "placed"
			for h in homes:
				out["returned"].append({"uid": h[0], "id": h[1], "from": [h[2].x, h[2].y], "rot": h[3]})
		if to != null:
			to.end_batch()
		g.end_batch()
	g.changed.disconnect(on_g)
	if to != null:
		to.changed.disconnect(on_t)
	out["notices"] = cnt
	return out


static func _origin_of(p: Dictionary, uid: int) -> Vector2i:
	for v in p["victims"]:
		if int(v["uid"]) == uid:
			return Vector2i(int(v["origin"][0]), int(v["origin"][1]))
	return Vector2i.ZERO


static func _rot_of(p: Dictionary, uid: int) -> int:
	for v in p["victims"]:
		if int(v["uid"]) == uid:
			return int(v["rot"])
	return 0
