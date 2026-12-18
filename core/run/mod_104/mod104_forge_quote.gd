## MOD-104：锻造用料与粉尘的报价凭据与实付核对。站在 [Mod05CampHost] 外面，按原 forge 的配方、picks 与 dust 出只读预览：
## 不给 picks = 按原【填满】（[method Smithy.fill_picks]）自动选材，给了 = 玩家手选，必须整单合格（[method Smithy.picks_ok]）。
## 凭据绑定选中的每件（UID、种类、品质）、各行件数、粉尘分配、工钱、尘价、产物与开关/设施状态。
## 确认时重查开关、设施、每件还在且与凭据一致、原 can_forge（尘、钱、仓位），先在存档副本上调一次原 Smithy.forge
## 得出应有结果，再调一次真实 GameFlow.forge（同一份 picks，不自动换料），核对去掉的件、扣的钱与尘、产物 UID 和副本一致。
## 拒绝不动存档；同一请求号成交后重发只回原结果、不再造一件；写盘失败时成交照记，重发只重试写盘。
class_name Mod104ForgeQuote
extends RefCounted

const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

const PREFIX := "mod104:"
const X_RECIPE := PREFIX + "recipe"    # 没有这张配方
const X_PICKS := PREFIX + "picks"      # 手选不成单（件数不对、不合格、一件顶两行）
const X_GONE := PREFIX + "gone"        # 凭据上的某件不在仓库了
const X_STALE := PREFIX + "stale"      # 选中的件、粉尘分配、工钱、尘价或开关与报价时不同
const X_REQ := PREFIX + "req"          # 同一请求号配了另一张凭据
const X_COPY := PREFIX + "copy"        # 副本上原锻造没成（不该出现）
const X_DIFF := PREFIX + "diff"        # 真实结果与副本对不上（不该出现；出现就照实回报）

const FIELDS := ["recipe", "output", "picks", "items", "dust", "fee", "dust_cost", "smithy", "smithy_open"]

var host: Mod05CampHost = null
var receipts: Dictionary = {}     # 请求号 → {"ticket", "res"}


func _init(p_host: Mod05CampHost) -> void:
	host = p_host


func _ready_flow() -> bool:
	return host != null and host.flow != null and host.flow.meta != null


func _recipe(id: StringName) -> SmithRecipeDef:
	return SmithRecipeDef.find(host.flow.smith_recipes, id)


## 只读预览：回 {"ok", "why", "ticket", "auto"}；why 是本卡拒因或原服务那句话（缺料 / 尘不够 / 钱不够 / 仓库放不下）
func preview(id: StringName, dust: Dictionary = {}, picks: Dictionary = {}) -> Dictionary:
	if not _ready_flow():
		return _bad(H.PREFIX + H.WHY_NO_SERVICE)
	var r := host.ask("smithy.forge")
	if not bool(r["ok"]):
		return _bad(H.refused(r))
	var recipe := _recipe(id)
	if recipe == null:
		return _bad(X_RECIPE)
	var d := _dust(dust)
	var meta := host.flow.meta
	var why := Smithy.can_forge(meta, recipe, host.flow.items, d)
	if why != "":
		return _bad(why)
	var auto := picks.is_empty()
	var full := Smithy.fill_picks(meta, recipe, {}, d) if auto else _picks(picks)
	if not Smithy.picks_ok(meta, recipe, full, d):
		return _bad(X_PICKS)
	var out := _bad("")
	out["ok"] = true
	out["auto"] = auto
	out["ticket"] = _ticket(recipe, d, _picks(full))
	return out


## 确认：回 {"ok", "why", "made", "removed", "spent", "dust_spent", "saved", "replay"}
func confirm(ticket: Dictionary, req: String) -> Dictionary:
	if receipts.has(req):
		var old: Dictionary = receipts[req]
		if not _same(old["ticket"], ticket):
			return _no(X_REQ)
		var back: Dictionary = (old["res"] as Dictionary).duplicate(true)
		if not bool(back["saved"]) and _ready_flow():
			back["saved"] = host.flow.save_meta()     # 只重试写盘，不再造
			(old["res"] as Dictionary)["saved"] = back["saved"]
		back["replay"] = true
		return back
	if not _ready_flow():
		return _no(H.PREFIX + H.WHY_NO_SERVICE)
	var r := host.ask("smithy.forge")
	if not bool(r["ok"]):
		return _no(H.refused(r))
	var recipe := _recipe(StringName(String(ticket.get("recipe", ""))))
	if recipe == null:
		return _no(X_RECIPE)
	var meta := host.flow.meta
	var picks := _picks(ticket.get("picks", {}))
	var d := _dust(ticket.get("dust", {}))
	for u in _uids(picks):
		if meta.warehouse.get_item(u) == null:
			return _no(X_GONE)
	if not Smithy.picks_ok(meta, recipe, picks, d) or not _same(_ticket(recipe, d, picks), ticket):
		return _no(X_STALE)
	var why := Smithy.can_forge(meta, recipe, host.flow.items, d)
	if why != "":
		return _no(why)
	# 副本：原锻造跑一遍，得出应有的去件、扣款、扣尘和产物
	var copy := MetaState.from_dict(meta.to_dict(), host.flow.items, host.flow.meta_rules, host.flow.tech_defs)
	var saved_uid := ItemInstance._next_uid
	var made2: ItemInstance = Smithy.forge(copy, recipe, host.flow.items, d, picks) if copy != null else null
	ItemInstance._next_uid = saved_uid
	if made2 == null:
		return _no(X_COPY)
	var want := {"removed": _gone(meta, copy), "spent": meta.funds - copy.funds, "dust_spent": meta.dust - copy.dust,
		"made": made2.uid, "def": String(made2.def.id)}
	var before := _held(meta)
	var funds0 := meta.funds
	var dust0 := meta.dust
	var why2 := host.forge(recipe.id, d, picks)
	if why2 != "":
		return _no(why2)
	var made := meta.warehouse.get_item(int(want["made"]))
	var got := {"removed": _missing(before, meta), "spent": funds0 - meta.funds, "dust_spent": dust0 - meta.dust,
		"made": made.uid if made != null else -1, "def": String(made.def.id) if made != null else ""}
	var ok: bool = got == want and got["removed"] == _uids(picks)
	var res := {"ok": ok, "why": "" if ok else X_DIFF, "made": int(got["made"]), "removed": got["removed"],
		"spent": int(got["spent"]), "dust_spent": int(got["dust_spent"]), "saved": host.flow.save_meta(), "replay": false}
	receipts[req] = {"ticket": _plain(ticket), "res": res.duplicate(true)}
	return res


func _ticket(recipe: SmithRecipeDef, d: Dictionary, picks: Dictionary) -> Dictionary:
	var meta := host.flow.meta
	var items := {}
	for u in _uids(picks):
		var inst := meta.warehouse.get_item(u)
		items[str(u)] = [String(inst.def.id), inst.quality()] if inst != null else []
	return {"recipe": String(recipe.id), "output": String(recipe.output), "picks": picks, "items": items, "dust": d,
		"fee": recipe.funds, "dust_cost": Alchemy.dust_cost(recipe, host.flow.items, d),
		"smithy": K.on(host.snap, K.SMITHY), "smithy_open": host.facility_open(Smithy.ID)}


## 主仓库在 a 里有、在 b 里没有的 UID（升序）
static func _gone(a: MetaState, b: MetaState) -> Array:
	var out: Array = []
	for raw in a.warehouse.items():
		var u := (raw as ItemInstance).uid
		if b.warehouse.get_item(u) == null:
			out.append(u)
	out.sort()
	return out


static func _held(m: MetaState) -> Array:
	var out: Array = []
	for raw in m.warehouse.items():
		out.append((raw as ItemInstance).uid)
	return out


static func _missing(uids: Array, m: MetaState) -> Array:
	var out: Array = []
	for u in uids:
		if m.warehouse.get_item(int(u)) == null:
			out.append(int(u))
	out.sort()
	return out


## picks 归一：键 → 升序整数 UID
static func _picks(p: Variant) -> Dictionary:
	var out := {}
	if not p is Dictionary:
		return out
	for k in p:
		var arr: Array = []
		for u in (p[k] as Array):
			arr.append(int(u))
		arr.sort()
		out[String(k)] = arr
	return out


## 粉尘分配归一：键 → 正整数，0 去掉
static func _dust(d: Variant) -> Dictionary:
	var out := {}
	if not d is Dictionary:
		return out
	for k in d:
		if int(d[k]) > 0:
			out[String(k)] = int(d[k])
	return out


static func _uids(picks: Dictionary) -> Array:
	var out: Array = []
	for k in picks:
		for u in picks[k]:
			out.append(int(u))
	out.sort()
	return out


static func _bad(why: String) -> Dictionary:
	return {"ok": false, "why": why, "ticket": {}, "auto": false}


static func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "made": -1, "removed": [], "spent": 0, "dust_spent": 0, "saved": false, "replay": false}


## 两张凭据各项一致（存读后数字可能变成浮点：统一整数化再比）
static func _same(a: Dictionary, b: Dictionary) -> bool:
	for f in FIELDS:
		if not a.has(f) or not b.has(f):
			return false
		if _norm(a[f]) != _norm(b[f]):
			return false
	return true


static func _norm(v: Variant) -> Variant:
	if v is float:
		return int(v)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_norm(x))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[String(k)] = _norm(v[k])
		return out
	return v


static func _plain(t: Dictionary) -> Dictionary:
	var out := {}
	for f in FIELDS:
		out[f] = _norm(t.get(f))
	return out


func to_dict() -> Dictionary:
	return {"receipts": receipts.duplicate(true)}


func from_dict(d: Dictionary) -> void:
	receipts = {}
	var src: Dictionary = d.get("receipts", {})
	for req in src:
		var row: Dictionary = src[req]
		receipts[String(req)] = {"ticket": _norm(row.get("ticket", {})), "res": _norm(row.get("res", {}))}
