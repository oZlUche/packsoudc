## MOD-11：加工各入口的资格（纯函数，入参不改）。真正的报价、扣费、抽取与结清仍由原有服务做；
## 本层只回答「关了以后这一下还能不能发起」，与原服务的拦截同向（只会多拦，不会放开原服务拦下的）。
class_name Mod11WorkshopRules
extends RefCounted

const S := preload("res://core/meta/mod_11/mod11_workshop_switches.gd")

const WHY_PENDING := "pending"           # 已付待选未结：不发起新加工
const WHY_SLOT := "slot_change"          # 已锁件不能换位
const WHY_NO_PENDING := "no_pending"      # 没有可结清的待选
const WHY_SETTLED := "settled"           # 这一笔已结清过

## 入口清单（交 MOD-13）：已有 = 原服务已认规则表的拦截；缺 = 需要接线时补
const ENTRIES: Array[Dictionary] = [
	{"entry": "refresh.quote", "key": S.REFRESH, "have": "AffixRefresh.plan (process_open)", "missing": "first lock: workshop.first_lock has no check in plan/submit"},
	{"entry": "refresh.submit", "key": S.REFRESH, "have": "AffixRefresh.submit -> plan (closed / quote mismatch / foreign session)", "missing": "first lock (same as quote)"},
	{"entry": "refresh.settle", "key": "", "have": "AffixRefresh.choose (works while closed)", "missing": ""},
	{"entry": "fill.quote", "key": S.FILL, "have": "AffixFill.plan (process_open)", "missing": ""},
	{"entry": "fill.submit", "key": S.FILL, "have": "AffixFill.submit -> plan", "missing": ""},
	{"entry": "transfer.quote", "key": S.TRANSFER, "have": "AffixTransfer.plan (process_open)", "missing": ""},
	{"entry": "transfer.submit", "key": S.TRANSFER, "have": "AffixTransfer.submit -> plan", "missing": ""},
	{"entry": "craft.standard", "key": S.TIER_PREFIX + "N", "have": "StandardCraft.why_closed / plan / craft (tiers.N.on)", "missing": ""},
	{"entry": "craft.smithy", "key": "", "have": "Smithy.forge (not tiered; never closed by these keys)", "missing": ""},
	{"entry": "dev override", "key": "*", "have": "", "missing": "host reader for dev overrides (rule layer takes them as input only)"},
	{"entry": "ui: smithy refresh / fill / transfer tabs", "key": "*", "have": "process_open read by panels via plan why", "missing": "first-lock reason text in the smithy refresh box (ui)"},
]


## 单槽刷新能否发起。f：{slot, lock_slot（-1 = 无锁位）, pending}
static func refresh(cfg: Dictionary, f: Dictionary) -> Dictionary:
	if not S.on(cfg, S.REFRESH):
		return {"ok": false, "why": S.why(cfg, S.REFRESH), "first_lock": false}
	if bool(f.get("pending", false)):
		return {"ok": false, "why": WHY_PENDING, "first_lock": false}
	var slot := int(f.get("slot", -1))
	var lock_slot := int(f.get("lock_slot", -1))
	if lock_slot >= 0:
		return {"ok": slot == lock_slot, "why": "" if slot == lock_slot else WHY_SLOT, "first_lock": false}
	if not S.on(cfg, S.FIRST_LOCK):
		return {"ok": false, "why": S.why(cfg, S.FIRST_LOCK), "first_lock": true}
	return {"ok": true, "why": "", "first_lock": true}


## 已付待选的结清：与任何开关无关，只看有没有、结过没有（结清一次）
static func settle(_cfg: Dictionary, f: Dictionary) -> Dictionary:
	if not bool(f.get("pending", false)):
		return {"ok": false, "why": WHY_NO_PENDING}
	if bool(f.get("settled", false)):
		return {"ok": false, "why": WHY_SETTLED}
	return {"ok": true, "why": ""}


static func fill(cfg: Dictionary, f: Dictionary) -> Dictionary:
	return _plain(cfg, S.FILL, f)


static func transfer(cfg: Dictionary, f: Dictionary) -> Dictionary:
	return _plain(cfg, S.TRANSFER, f)


static func _plain(cfg: Dictionary, key: String, f: Dictionary) -> Dictionary:
	if not S.on(cfg, key):
		return {"ok": false, "why": S.why(cfg, key)}
	if bool(f.get("pending", false)):
		return {"ok": false, "why": WHY_PENDING}
	return {"ok": true, "why": ""}


## 制作：standard = 标准制作（按产物稀有度那一档）；否则原铁匠铺补缺料路线，不受分档键影响
static func craft(cfg: Dictionary, f: Dictionary) -> Dictionary:
	if not bool(f.get("standard", true)):
		return {"ok": true, "why": ""}
	var key := S.tier_key(int(f.get("rarity", 0)))
	return {"ok": S.on(cfg, key), "why": S.why(cfg, key)}
