## MOD-260 地面物品落点恢复与腾位：按 UID 给出地上每件的朝向、落点、斜角与占地，预览「再放几件 / 拾走再放」各落哪，
## 读回存档前先看每件落哪（存了落点的照用，旧档缺 spots 的按原顺序重铺，中间一行缺定义时后面的按自己的下标取落点、不串位）。
## 全在影子 [ItemStash] 上照原 next_free_spot / insert / read_spot / read_tilt 跑（同一套顺序与满地回退）；替身件用 ItemInstance.new()
## 手填 UID，不走 create / from_dict，所以不耗也不抬 UID 计数；原件一件不动。核心层允许重叠：这里只标出压着谁，不改画面碰撞。
class_name Mod260Ground
extends RefCounted


## 地上现在的样子：[{uid, id, rot, spot, tilt_deg, rect, overlaps: [uid…], in_avoid}]，按地上原顺序
static func layout(stash: ItemStash) -> Array:
	return _rows(stash, stash.items())


## 预览：再往地上放 [param incoming]（[{def, rot}] 或 ItemInstance），各落哪。不动原件、不耗 UID。
## 返回 {rows（新放的那几件，uid 为负的替身号）, fallback: [替身号…]（找不到空处、叠回左下角的）, cfg_why}
static func preview(stash: ItemStash, incoming: Array, cfg: Mod260Config = null) -> Dictionary:
	if cfg != null and cfg.why() != "":
		return {"rows": [], "fallback": [], "cfg_why": cfg.why()}
	var shadow := _shadow(stash)
	var added: Array = []
	for i in incoming.size():
		var x: Variant = incoming[i]
		var def: ItemDef = (x as ItemInstance).def if x is ItemInstance else (x as Dictionary).get("def", null)
		var rot := (x as ItemInstance).rotation if x is ItemInstance else int((x as Dictionary).get("rot", 0))
		var stand := _stand(def, rot, -(i + 1))
		if not shadow.insert(stand, -1):
			continue
		added.append(stand)
	var rows := _rows(shadow, added)
	return {"rows": rows, "fallback": rows.filter(func(r: Dictionary) -> bool: return bool(r["fallback"])).map(func(r: Dictionary) -> int: return int(r["uid"])),
		"cfg_why": ""}


## 拾走再放：把 [param uid] 从影子里拿起（落点、斜度随之丢掉，照原 remove），再自动放回，落哪。原件不动
static func repick(stash: ItemStash, uid: int, cfg: Mod260Config = null) -> Dictionary:
	if cfg != null and cfg.why() != "":
		return {"cfg_why": cfg.why()}
	var shadow := _shadow(stash)
	var stand := shadow.remove(uid)
	if stand == null:
		return {"cfg_why": "", "why": "not_here"}
	var before := stash.spot_of(uid)
	shadow.insert(stand, -1)
	var row: Dictionary = _rows(shadow, [stand])[0]
	return {"cfg_why": "", "why": "", "before": before, "before_tilt": rad_to_deg(stash.tilt_of(uid)), "after": row["spot"], "row": row}


## 读回预览：一份 ItemStash.to_dict 存档，读回去每件落哪 —— 照原 from_dict 的顺序：第 i 件取 spots[i]，没有就按当时已落下的重铺。
## 定义查不到的那一行照原样丢掉（列在 missing），不占后面的下标。[{index, uid, id, from: saved / rebuilt, spot, tilt_deg, rot}]
static func read(d: Dictionary, db: ItemDatabase, cell_norm: Vector2 = Vector2.ZERO, avoid: Array[Rect2] = [] as Array[Rect2]) -> Dictionary:
	var shadow := ItemStash.new(int(d.get("id", 0)), int(d.get("capacity", 0)))
	if cell_norm != Vector2.ZERO:
		shadow.cell_norm = cell_norm
	shadow.avoid = avoid.duplicate()
	var where: Array = d.get("spots", []) as Array
	var raws: Array = d.get("items", []) as Array
	var rows: Array = []
	var missing: Array = []
	for i in raws.size():
		var raw := raws[i] as Dictionary
		var def_id := StringName(String(raw.get("def", "")))
		var def: ItemDef = db.get_def(def_id) if db != null and def_id != &"" else null
		var spot_raw: Variant = where[i] if i < where.size() else null
		if def == null:
			missing.append({"index": i, "uid": int(raw.get("uid", -1)), "id": String(def_id), "spot_raw": spot_raw})
			continue
		var stand := _stand(def, int(raw.get("rot", 0)), int(raw.get("uid", -1)))
		var saved := ItemStash.read_spot(spot_raw)
		shadow.insert(stand, -1, saved)
		if not is_zero_approx(ItemStash.read_tilt(spot_raw)):
			shadow.tilts[stand.uid] = ItemStash.read_tilt(spot_raw)
		rows.append({"index": i, "uid": stand.uid, "id": String(def_id), "rot": stand.rotation, "from": "saved" if ItemStash.has_spot_value(saved) else "rebuilt",
			"spot": shadow.spot_of(stand.uid), "tilt_deg": rad_to_deg(shadow.tilt_of(stand.uid))})
	return {"rows": rows, "missing": missing}


## 对账：每件都有落点、落点在 0～1、落点表只记在场的件、斜度在 (−45°, 45°]
static func check(stash: ItemStash) -> Array:
	var bad: Array = []
	var here := {}
	for inst in stash.items():
		here[(inst as ItemInstance).uid] = true
		var s := stash.spot_of((inst as ItemInstance).uid)
		if not ItemStash.has_spot_value(s):
			bad.append("uid %d 没有落点" % (inst as ItemInstance).uid)
		elif s.x > 1.0 or s.y > 1.0:
			bad.append("uid %d 落点出界 %s" % [(inst as ItemInstance).uid, str(s)])
		var deg := rad_to_deg(stash.tilt_of((inst as ItemInstance).uid))
		if deg <= -45.0 or deg > 45.0001:
			bad.append("uid %d 斜度 %.1f° 越界" % [(inst as ItemInstance).uid, deg])
	for k in stash.spots:
		if not here.has(int(k)):
			bad.append("落点表里有不在场的 uid %d" % int(k))
	return bad


#region 影子
static func _stand(def: ItemDef, rot: int, uid: int) -> ItemInstance:
	var s := ItemInstance.new()     # 不走 create：不耗 UID
	s.def = def
	s.rotation = posmod(rot, 4)
	s.uid = uid
	return s


## 原地上的影子：同样的格子大小、避让区、上限；每件一个替身（同 UID、同朝向），落点与斜度照抄（insert 带原落点 = 原样夹到 0～1）
static func _shadow(stash: ItemStash) -> ItemStash:
	var sh := ItemStash.new(stash.id, stash.capacity)
	sh.cell_norm = stash.cell_norm
	sh.avoid = stash.avoid.duplicate()
	for inst in stash.items():
		var it := inst as ItemInstance
		var stand := _stand(it.def, it.rotation, it.uid)
		sh.insert(stand, -1, stash.spot_of(it.uid))
		if stash.tilts.has(it.uid):
			sh.tilts[it.uid] = stash.tilts[it.uid]
	return sh


static func _rows(stash: ItemStash, which: Array) -> Array:
	var out: Array = []
	var all := stash.items()
	for v in which:
		var it := v as ItemInstance
		var rect := stash.spot_rect(it)
		var over: Array = []
		for o in all:
			if (o as ItemInstance).uid != it.uid and stash.spot_rect(o as ItemInstance).intersects(rect):
				over.append((o as ItemInstance).uid)
		var in_avoid := stash.avoid.any(func(a: Rect2) -> bool: return a.intersects(rect))
		var corner := ItemStash._clamp_spot(Vector2(ItemStash.SPOT_MARGIN, 1.0 - ItemStash.SPOT_MARGIN - stash.span_of(it).y))
		out.append({"uid": it.uid, "id": String(it.def.id) if it.def != null else "", "rot": it.rotation, "spot": stash.spot_of(it.uid),
			"tilt_deg": rad_to_deg(stash.tilt_of(it.uid)), "rect": rect, "overlaps": over, "in_avoid": in_avoid,
			"fallback": stash.spot_of(it.uid).is_equal_approx(corner) and (not over.is_empty() or in_avoid)})
	return out
#endregion
