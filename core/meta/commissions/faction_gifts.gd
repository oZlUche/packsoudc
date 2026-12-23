## GIFT-01：八个阵营各有自己味道的回礼（docs/plans/2026-12-15-faction-rewards.md 第二节）。
##
## 一方的表是 [member FactionDef.gift_rows]，每份回礼抽一行；第 1 份、第 2～3 份、第 4 份起各用一列权重。
## - **攒到那一刻就定好**：抽中的行和东西记进 [member CommissionBook.gifts_drawn]，按顺序领；早领晚领、读档、之后又带出了什么都不改结果。
## - **连着两份同一行，第三份不抽它**（只剩它能发时照发）。发不出的行（没带出过的晶核、还没开的作物）先去掉，剩下的按比例重算。
## - **换表前欠的照旧表补**：[member CommissionBook.gifts_old] 记着换表时每方的声望，那之前攒下的份数仍按 [member FactionDef.gift_pool] 抽，声望倾斜也锁在那时。
##   万神院以前没有回礼，按现有声望一次补齐新表的。
class_name FactionGifts
extends RefCounted

## 各列权重从第几份开始用
const BAND_FROM: Array[int] = [1, 2, 4]


## 换新表的一方
static func has_rows(f: FactionDef) -> bool:
	return f != null and not f.gift_rows.is_empty()


## 换表前攒下的份数（领过的也算在内）
static func old_count(meta: MetaState, f: FactionDef) -> int:
	var every := Commissions.gift_every(f)
	if every <= 0 or f.gift_pool.is_empty():
		return 0
	return floori(float(int(meta.commissions.gifts_old.get(String(f.id), 0))) / float(every))


## 下一份要领的还是旧表的
static func next_is_old(meta: MetaState, f: FactionDef) -> bool:
	return not has_rows(f) or _claimed(meta, f) < old_count(meta, f)


## 旧表那几份按多少声望抽
static func old_rep(meta: MetaState, f: FactionDef) -> int:
	return int(meta.commissions.gifts_old.get(String(f.id), 0)) if has_rows(f) else meta.commissions.rep_of(f.id)


## 下一份要领的是第几份（从 1 数）
static func next_no(meta: MetaState, f: FactionDef) -> int:
	return _claimed(meta, f) + 1


static func _claimed(meta: MetaState, f: FactionDef) -> int:
	return int(meta.commissions.gifts_claimed.get(String(f.id), 0))


static func _drawn(meta: MetaState, f: FactionDef) -> Array:
	var all := meta.commissions.gifts_drawn
	if not all.has(String(f.id)):
		all[String(f.id)] = []
	return all[String(f.id)]


## 第 [param no] 份用哪一列权重
static func band(no: int) -> int:
	var out := 0
	for i in BAND_FROM.size():
		if no >= BAND_FROM[i]:
			out = i
	return out


## 各方攒够、还没定下来的份数都定好。声望涨了、读进存档时调。返回有没有新定下来的
static func sync(meta: MetaState, items: ItemDatabase, rng: RandomNumberGenerator = null) -> bool:
	var any := false
	if meta == null or items == null:
		return any
	for f in Commissions.factions():
		if f.listed and sync_one(meta, f, items, rng):
			any = true
	return any


static func sync_one(meta: MetaState, f: FactionDef, items: ItemDatabase, rng: RandomNumberGenerator = null) -> bool:
	var every := Commissions.gift_every(f)
	if not has_rows(f) or every <= 0:
		return false
	var old := old_count(meta, f)
	var need := floori(float(meta.commissions.rep_of(f.id)) / float(every)) - old
	if need <= 0:
		return false
	var plan := _drawn(meta, f)
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	var had := plan.size()
	while plan.size() < need:
		var got := _draw(meta, f, old + plan.size() + 1, items, r)
		if got.is_empty():     # 一行都发不出：先留着份数，以后再定
			break
		plan.append(got)
	return plan.size() > had


## 领下一份（新表）：{"row", "funds", "got": {道具 id: 件数}}；定不下来 = 空
static func take(meta: MetaState, f: FactionDef, items: ItemDatabase, rng: RandomNumberGenerator = null) -> Dictionary:
	sync_one(meta, f, items, rng)
	var plan := _drawn(meta, f)
	var at := _claimed(meta, f) - old_count(meta, f)
	if at < 0 or at >= plan.size():
		return {}
	var g: Dictionary = plan[at]
	if not (g["got"] as Dictionary).keys().all(func(id: String) -> bool: return items.get_def(StringName(id)) != null):
		g = _replace(f, g, items)     # 定好的东西在新版本里撤下了：在当时能发的那几行里换一行，每次换出来都一样
		if g.is_empty():
			return {}
		plan[at] = g
	return g


## 现在抽第 [param no] 份，各行的机会（0..1，和 [member FactionDef.gift_rows] 对齐；发不出的 = 0）
static func odds(meta: MetaState, f: FactionDef, no: int, items: ItemDatabase) -> Array[float]:
	var out: Array[float] = []
	var total := 0.0
	for row in f.gift_rows:
		var ws: Array = row.get("weights", [])
		var w := float(ws[band(no)]) if ws.size() > band(no) and row_open(meta, row, items) else 0.0
		out.append(w)
		total += w
	if total > 0.0:
		for i in out.size():
			out[i] /= total
	return out


## 这一行现在发得出吗
static func row_open(meta: MetaState, row: Dictionary, items: ItemDatabase) -> bool:
	for id in row.get("items", {}):
		if not _giveable(StringName(String(id)), items):
			return false
	for crop in row.get("crops", []):     # 种得了才送：苗圃开了，种苗也认
		if not meta.commissions.grants.has("nursery") or Nursery.why_not_seed(meta, items.get_def(StringName(String(crop)))) != "":
			return false
	return choices(meta, row, items).size() >= int(row.get("pick", 0))


## 这一行「抽」的那几种里，现在能给的
static func choices(meta: MetaState, row: Dictionary, items: ItemDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	for x in row.get("from", []):
		var id := StringName(String(x))
		if _giveable(id, items) and (not bool(row.get("extracted", false)) or meta.extracted_defs.has(String(id))):
			out.append(id)
	return out


static func _giveable(id: StringName, items: ItemDatabase) -> bool:
	return items.get_def(id) != null and not items.is_locked(id)


static func _draw(meta: MetaState, f: FactionDef, no: int, items: ItemDatabase, rng: RandomNumberGenerator) -> Dictionary:
	var w := odds(meta, f, no, items)
	var open: Array[String] = []
	for i in w.size():
		if w[i] > 0.0:
			open.append(String(f.gift_rows[i]["id"]))
	if open.is_empty():
		return {}
	var plan := _drawn(meta, f)
	var n := plan.size()
	if n >= 2 and plan[n - 1]["row"] == plan[n - 2]["row"] and open.size() > 1:
		for i in w.size():
			if String(f.gift_rows[i]["id"]) == String(plan[n - 1]["row"]):
				w[i] = 0.0
	var total := 0.0
	for x in w:
		total += x
	var roll := rng.randf() * total
	var at := -1
	for i in w.size():
		if w[i] <= 0.0:
			continue
		at = i
		roll -= w[i]
		if roll < 0.0:
			break
	var row := f.gift_rows[at]
	var got := {}
	for id in row.get("items", {}):
		got[String(id)] = int(row["items"][id])
	var left := choices(meta, row, items)
	for _i in int(row.get("pick", 0)):
		var k := rng.randi_range(0, left.size() - 1)
		got[String(left[k])] = int(got.get(String(left[k]), 0)) + maxi(1, int(row.get("each", 1)))
		left.remove_at(k)
	return {"row": String(row["id"]), "funds": maxi(0, int(row.get("funds", 0))), "got": got, "open": open}


static func _replace(f: FactionDef, g: Dictionary, items: ItemDatabase) -> Dictionary:
	for row in f.gift_rows:
		if not (g.get("open", []) as Array).has(String(row["id"])) or bool(row.get("extracted", false)):
			continue
		var got := {}
		for id in row.get("items", {}):
			got[String(id)] = int(row["items"][id])
		for x in (row.get("from", []) as Array).slice(0, int(row.get("pick", 0))):
			got[String(x)] = int(got.get(String(x), 0)) + maxi(1, int(row.get("each", 1)))
		if got.keys().all(func(id: String) -> bool: return items.get_def(StringName(id)) != null):
			return {"row": String(row["id"]), "funds": maxi(0, int(row.get("funds", 0))), "got": got, "open": g["open"]}
	return {}


## 礼名
static func row_name(row: Dictionary) -> String:
	return Names.pick(row.get("names", {}) if row.get("names", null) is Dictionary else {}, String(row.get("name", "")))


## 里面是什么：「风干木料 ×2、铁钉桶」；抽一种的写「钢锭 / 银锭」（只列现在给得出的）
static func row_text(meta: MetaState, row: Dictionary, items: ItemDatabase) -> String:
	var bits: PackedStringArray = []
	if int(row.get("funds", 0)) > 0:
		bits.append(UiText.t("gift.funds") % int(row["funds"]))
	for id in row.get("items", {}):
		bits.append(_piece(StringName(String(id)), int(row["items"][id]), items))
	var pick := int(row.get("pick", 0))
	if pick > 0:
		var names: PackedStringArray = []
		for id in choices(meta, row, items):
			names.append(Names.of(items.get_def(id)))
		var each := maxi(1, int(row.get("each", 1)))
		if pick == 1:
			bits.insert(0, UiText.t("gift.or").join(names) if each == 1 else UiText.t("gift.item") % [UiText.t("gift.or").join(names), each])
		else:
			bits.insert(0, UiText.t("gift.pick_each") % [UiText.t("gift.and").join(names), pick, each])
	return UiText.t("gift.and").join(bits)


## 领到了什么
static func got_text(got: Dictionary, items: ItemDatabase) -> String:
	var bits: PackedStringArray = []
	if int(got.get("funds", 0)) > 0:
		bits.append(UiText.t("gift.funds") % int(got["funds"]))
	for id in got.get("got", {}):
		bits.append(_piece(StringName(String(id)), int(got["got"][id]), items))
	return UiText.t("gift.and").join(bits)


static func _piece(id: StringName, n: int, items: ItemDatabase) -> String:
	var d := items.get_def(id) if items != null else null
	var nm := Names.of(d) if d != null else String(id)
	return nm if n == 1 else UiText.t("gift.item") % [nm, n]


## 万神院回礼的落款：上一局改信过 / 没有信仰 / 别的（还没出征过也算）
static func signature(meta: MetaState) -> String:
	var last: Dictionary = meta.history[0] if not meta.history.is_empty() else {}
	if bool(last.get("converted", false)):
		return UiText.t("gift.sign_convert")
	return UiText.t("gift.sign_none" if not last.is_empty() and (not last.get("faith", null) is Dictionary or (last["faith"] as Dictionary).is_empty()) else "gift.sign_road")
