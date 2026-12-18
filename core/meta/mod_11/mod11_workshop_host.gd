## MOD-11 A2：候选宿主。先用 [Mod11WorkshopRules] 按最终开关预查，过了再原样调真实 GameFlow 入口
## （refresh_affix / choose_refresh / fill_affix / transfer_affix / standard_craft / forge），不换全局规则表。
## 开发覆盖只会关（[method Mod11WorkshopSwitches.rules_for] 同向），所以预查 + 原服务 = 关了的规则表跑原服务。
## 拦下时什么也不动，返回 "mod11:<原因>"（refresh / standard 是字符串，fill / transfer 是 {why}）。
## 已付待选的结清不看任何开关（choose 直通原服务，结清一次由原服务的操作号保证）。
class_name Mod11WorkshopHost
extends RefCounted

const S := preload("res://core/meta/mod_11/mod11_workshop_switches.gd")
const W := preload("res://core/meta/mod_11/mod11_workshop_rules.gd")
const PREFIX := "mod11:"

var flow: GameFlow
var dev: Variant = {}


func _init(f: GameFlow, overrides: Variant = {}) -> void:
	flow = f
	dev = overrides


## 每次现算：规则表变了（测试换表、重读）也跟着变
func cfg() -> Dictionary:
	return S.resolve(ItemAffixes.rules(), StandardCraft.rules(), dev)


func _pending() -> bool:
	return flow != null and flow.meta != null and not flow.meta.process_pending.is_empty()


## 同一份待选的原样重交（双击、读档重交）：交给原服务按「已经付过」处理，不算新加工
func _same_pending(uid: int, at: int, quote: String) -> bool:
	var p: Dictionary = flow.meta.process_pending
	return int(p.get("uid", -1)) == uid and int(p.get("slot", -1)) == at and quote != "" and quote == String(p.get("key", ""))


func refresh_affix(uid: int, at: int, quote: String) -> String:
	if flow == null or flow.meta == null:
		return PREFIX + "no_service"
	if _pending() and _same_pending(uid, at, quote):
		return flow.refresh_affix(uid, at, quote)
	var inst := flow.meta.warehouse.get_item(uid)
	var lock := AffixRefresh.lock_of(inst) if inst != null else -1
	var g := W.refresh(cfg(), {"slot": at, "lock_slot": lock, "pending": _pending()})
	if not bool(g["ok"]):
		return PREFIX + String(g["why"])
	return flow.refresh_affix(uid, at, quote)


func choose_refresh(op: int, take_new: bool) -> String:
	if flow == null:
		return PREFIX + "no_service"
	return flow.choose_refresh(op, take_new)


func fill_affix(uid: int, quote: String) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"why": PREFIX + "no_service"}
	var g := W.fill(cfg(), {"pending": _pending()})
	if not bool(g["ok"]):
		return {"why": PREFIX + String(g["why"])}
	return flow.fill_affix(uid, quote)


func transfer_affix(target_uid: int, t: int, source_uid: int, s: int, quote: String) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"why": PREFIX + "no_service"}
	var g := W.transfer(cfg(), {"pending": _pending()})
	if not bool(g["ok"]):
		return {"why": PREFIX + String(g["why"])}
	return flow.transfer_affix(target_uid, t, source_uid, s, quote)


func standard_craft(id: StringName, mode: String, quote: String = "") -> String:
	if flow == null or flow.meta == null:
		return PREFIX + "no_service"
	var r := SmithRecipeDef.find(flow.smith_recipes, id)
	var out := flow.items.get_def(r.output) if r != null else null
	if out != null:
		var g := W.craft(cfg(), {"standard": true, "rarity": out.rarity})
		if not bool(g["ok"]):
			return PREFIX + String(g["why"])
	return flow.standard_craft(id, mode, quote)


## 铁匠铺补缺料路线：不分档，这些键不管
func forge(id: StringName, dust: Dictionary = {}, picks: Dictionary = {}) -> String:
	if flow == null:
		return PREFIX + "no_service"
	return flow.forge(id, dust, picks)


## 各入口此刻的资格（给面板 / 工具看）
func gates(uid: int = -1, at: int = -1) -> Dictionary:
	var c := cfg()
	var lock := -1
	if flow != null and flow.meta != null and uid >= 0:
		var inst := flow.meta.warehouse.get_item(uid)
		lock = AffixRefresh.lock_of(inst) if inst != null else -1
	var p := _pending()
	var tiers := {}
	for t in S.TIERS:
		tiers[t] = W.craft(c, {"standard": true, "rarity": t})
	return {"refresh": W.refresh(c, {"slot": at, "lock_slot": lock, "pending": p}), "fill": W.fill(c, {"pending": p}),
		"transfer": W.transfer(c, {"pending": p}), "settle": W.settle(c, {"pending": p}), "tiers": tiers}
