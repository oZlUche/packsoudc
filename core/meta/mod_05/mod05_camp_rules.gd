## MOD-05：营地各服务的动作规则（纯函数，入参不改）。
##
## 每个动作只属于一个阶段：eligible（看得见、能不能做）/ preview（只出报价，不扣不抽）/
## consume（玩家提交，扣资源）/ settle（一局结算后宿主自动跑）。
## 键关时：consume 拒绝并给原因；settle 跳过（不抽、不扣、不写新进度）；只读估价与已有凭据收尾不受影响。
## 设施授权不归开关管：关委托不抹 grants，未授权的设施也不因关委托而跳级打开。
class_name Mod05CampRules
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

const ELIGIBLE := "eligible"
const PREVIEW := "preview"
const CONSUME := "consume"
const SETTLE := "settle"

## 键关时的处理
const OFF_REFUSE := "refuse"   # 拒绝，原因给宿主
const OFF_SKIP := "skip"       # 结算步骤：静默跳过
const OFF_KEEP := "keep"       # 不受键影响（只读估价、旧凭据收尾、已学查看）

const WHY_FACILITY := "facility_closed"
const WHY_NOT_TAKEN := "not_taken"     # 关委托时只认已经接下的那份
const WHY_UNKNOWN := "unknown_action"

## 动作表：动作 → 键、阶段、键关时、宿主检查位置（GameFlow 方法）、提交点。交 MOD-07。
## check = 宿主在哪一处先问本规则；submit = 允许后宿主真正落账的那一次调用。
const ACTIONS: Dictionary = {
	"estimate.price": {"key": "", "phase": PREVIEW, "off": OFF_KEEP, "facility": false,
		"check": "Market.price_of (read-only)", "submit": ""},
	"preset.price": {"key": "", "phase": PREVIEW, "off": OFF_KEEP, "facility": false,
		"check": "GameFlow.preset_price", "submit": ""},
	"market.view": {"key": K.MARKET, "phase": ELIGIBLE, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.facility_open(market)", "submit": ""},
	"market.buy": {"key": K.MARKET, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.buy_listed / buy_listed_n / buy_market", "submit": "Market.buy + save_meta"},
	"market.sell": {"key": K.SELL, "phase": CONSUME, "off": OFF_REFUSE, "facility": false,
		"check": "GameFlow.sell_item / sell_bag / sell_selected", "submit": "warehouse.remove + earn_funds + save_meta"},
	"barter.paid": {"key": K.BARTER, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.refresh_market", "submit": "Market.refresh + save_meta"},
	"barter.after_run": {"key": K.BARTER, "phase": SETTLE, "off": OFF_SKIP, "facility": false,
		"check": "GameFlow.after_run_market", "submit": "Market.restock"},
	"alchemy.preview": {"key": K.ALCHEMY, "phase": PREVIEW, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.alchemy_preview", "submit": ""},
	"alchemy.dissolve": {"key": K.ALCHEMY, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.dissolve_items", "submit": "Alchemy.dissolve + save_meta"},
	"smithy.forge": {"key": K.SMITHY, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.forge", "submit": "Smithy.forge + save_meta"},
	"fletch.quote": {"key": K.FLETCHING, "phase": PREVIEW, "off": OFF_REFUSE, "facility": true,
		"check": "Fletching.cost_of / total_cost", "submit": ""},
	"fletch.refill": {"key": K.FLETCHING, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.refill_arrows / refill_all_arrows", "submit": "Fletching.refill + save_meta"},
	"tech.view": {"key": "", "phase": ELIGIBLE, "off": OFF_KEEP, "facility": true,
		"check": "TechService.level (read-only)", "submit": ""},
	"tech.submit": {"key": K.TECH_RESEARCH, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.submit_tech", "submit": "TechService.submit + save_meta"},
	"tech.upgrade": {"key": K.TECH_RESEARCH, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.upgrade_tech", "submit": "TechService.upgrade + derive + save_meta"},
	"tech.derive": {"key": K.TECH_EFFECTS, "phase": SETTLE, "off": OFF_SKIP, "facility": false,
		"check": "TechService.derive caller", "submit": "TechDef.effect.derive(levels_for_effects)"},
	"nursery.sow": {"key": K.NURSERY, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.sow_crop / plant_dropped", "submit": "Nursery.sow + save_meta"},
	"nursery.harvest": {"key": K.NURSERY, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.harvest_crop", "submit": "Nursery.harvest + save_meta"},
	"nursery.advance": {"key": K.NURSERY, "phase": SETTLE, "off": OFF_SKIP, "facility": true,
		"check": "GameFlow._settle_run (facility_open nursery)", "submit": "Nursery.advance(meta, run_id)"},
	"canteen.edit": {"key": K.CANTEEN_COOK, "phase": CONSUME, "off": OFF_REFUSE, "facility": true,
		"check": "GameFlow.canteen_* (pot / menus)", "submit": "Canteen.* + save_meta"},
	"canteen.eat": {"key": K.CANTEEN_EAT, "phase": CONSUME, "off": OFF_SKIP, "facility": true,
		"check": "GameFlow.begin (meal block)", "submit": "depart_meal ops"},
	"commission.take": {"key": K.COMMISSIONS, "phase": CONSUME, "off": OFF_REFUSE, "facility": false,
		"check": "GameFlow.take_commission", "submit": "Commissions.take + save_meta"},
	"commission.sync": {"key": K.COMMISSIONS, "phase": SETTLE, "off": OFF_SKIP, "facility": false,
		"check": "GameFlow.sync_commissions", "submit": "auto_take + NoticeBoard.first_fill"},
	"commission.board": {"key": K.COMMISSIONS, "phase": SETTLE, "off": OFF_SKIP, "facility": false,
		"check": "GameFlow._settle_run", "submit": "NoticeBoard.refresh"},
	# 到来是剧情事实，归 MOD-10 必需表（Mod10Settle.COMMISSION_ARRIVE）：不挂委托键，只看宿主原前提（正式局）。
	# 关委托时到来照记、起始声望照给；它带来的信等委托开了再同步（commission.sync）。QA-Entrust-Coverage#mod10-a2
	"commission.arrive": {"key": "", "phase": SETTLE, "off": OFF_KEEP, "facility": false,
		"check": "GameFlow._settle_run", "submit": "Commissions.arrive"},
	"commission.merge": {"key": K.COMMISSIONS, "phase": SETTLE, "off": OFF_SKIP, "facility": false,
		"check": "GameFlow._settle_run", "submit": "_merge_commissions"},
	"commission.report": {"key": K.COMMISSIONS, "phase": CONSUME, "off": OFF_KEEP, "facility": false,
		"check": "GameFlow.report_commission", "submit": "Commissions.report + save_meta"},
	"commission.claim": {"key": K.COMMISSIONS, "phase": CONSUME, "off": OFF_KEEP, "facility": false,
		"check": "GameFlow.claim_commission", "submit": "Commissions.claim + save_meta"},
	"commission.pause": {"key": K.COMMISSIONS, "phase": CONSUME, "off": OFF_KEEP, "facility": false,
		"check": "GameFlow.pause_commission", "submit": "Commissions.pause + save_meta"},
	"commission.abandon": {"key": K.COMMISSIONS, "phase": CONSUME, "off": OFF_KEEP, "facility": false,
		"check": "GameFlow.abandon_commission", "submit": "Commissions.abandon + save_meta"},
}

## 提交时原入口顺带写的别家账（MOD-07 接线时按对应键单独判断，不跟着本动作一起放行）
const SIDE: Dictionary = {
	"smithy.forge": "_credit_forge -> Commissions.credit (camp.commissions)",
	"nursery.sow": "_credit_nursery -> Commissions.credit + sync_commissions (camp.commissions)",
	"nursery.harvest": "_credit_nursery -> Commissions.credit + sync_commissions (camp.commissions)",
	"commission.report": "sync_commissions -> auto_take + NoticeBoard.first_fill (skip when camp.commissions off)",
	"commission.claim": "sync_commissions -> auto_take + NoticeBoard.first_fill (skip when camp.commissions off)",
	"commission.sync": "sync_canteen + sync_nursery (facility fit, not letters)",
	"tech.upgrade": "_facility_changed (facility levels)",
	"canteen.eat": "MealModule into run (MOD-07 in-run meal)",
	"barter.after_run": "Market.restock draws market_seed",
}

## 键关就把设施页关上的键（其余键只停自己的动作：补箭、换货、吃饭、研究关了页面照开，已学照看）
## MOD-07：苗圃停用后已解锁的仍可只读查看（MOD-05 A2 第 2 条），不关页；锻造关了补箭开着仍进铁匠铺只看补箭（第 5 条，宿主判）
const CLOSES: Array[String] = [K.MARKET, K.ALCHEMY, K.SMITHY, K.CANTEEN_COOK]

## 一局结算里营地相关步骤的原顺序（GameFlow._settle_run），交 MOD-10 复用同一判断
const AFTER_RUN: Array[String] = ["commission.merge", "commission.arrive", "nursery.advance", "commission.board", "barter.after_run"]


## 能不能做这个动作。facts：facility_open（宿主按原资格算好的设施开没开）、taken（委托是否已接）。
## 返回 {ok, why, key, phase, effect}；effect = run / skip / refuse。
static func allow(snap: Dictionary, action: String, facts: Dictionary = {}) -> Dictionary:
	if not ACTIONS.has(action):
		return {"ok": false, "why": WHY_UNKNOWN, "key": "", "phase": "", "effect": OFF_REFUSE}
	var a: Dictionary = ACTIONS[action]
	var key: String = a["key"]
	var out := {"ok": true, "why": "", "key": key, "phase": a["phase"], "effect": "run"}
	if key != "" and not K.on(snap, key):
		match String(a["off"]):
			OFF_REFUSE, OFF_SKIP:
				out["ok"] = false
				out["why"] = K.why(snap, key)
				out["effect"] = a["off"]
				return out
			OFF_KEEP:
				if action == "commission.report" or action == "commission.claim" or action == "commission.pause" \
						or action == "commission.abandon":
					if not bool(facts.get("taken", true)):
						return {"ok": false, "why": WHY_NOT_TAKEN, "key": key, "phase": a["phase"], "effect": OFF_REFUSE}
	if bool(a["facility"]) and not bool(facts.get("facility_open", true)):
		out["ok"] = false
		out["why"] = WHY_FACILITY
		out["effect"] = OFF_SKIP if a["phase"] == SETTLE else OFF_REFUSE
	return out


## 设施开没开 = 原资格（宿主事实）且本设施的键开。委托键不参与：关委托不抹 grants、不让未授权的跳级打开。
## facts：feature（是否委托专属设施：bias/nursery/alchemy/canteen）、granted、gated、slice、tutorials_done、visible。
static func facility(snap: Dictionary, id: String, facts: Dictionary) -> Dictionary:
	var open := false
	if bool(facts.get("feature", false)):
		open = bool(facts.get("visible", false)) and bool(facts.get("granted", false))
	else:
		open = bool(facts.get("slice", false)) or not bool(facts.get("tutorials_done", true)) \
			or not bool(facts.get("gated", false)) or bool(facts.get("granted", false))
	if not open:
		return {"open": false, "why": WHY_FACILITY}
	for row in K.KEYS:
		if row["facility"] == id and CLOSES.has(row["key"]) and not K.on(snap, row["key"]):
			return {"open": false, "why": K.why(snap, row["key"])}
	return {"open": true, "why": ""}


## 出发那一刻的吃饭：照 GameFlow.begin 原逻辑出操作单，宿主按单执行。
## facts：canteen_open、tutorial、has_meal（玩家这趟备了饭）、cells_mode（自动复用 / 应用配方）。
## 关吃饭：不带饭进局、不清锅、不抹上次记录。键开但玩家主动空腹：沿用原行为（清上次记录）。
static func depart_meal(snap: Dictionary, facts: Dictionary) -> Dictionary:
	if not K.on(snap, K.CANTEEN_EAT):
		return {"meal": false, "ops": [], "why": K.why(snap, K.CANTEEN_EAT)}
	var ate := bool(facts.get("has_meal", false))
	var ops: Array[String] = []
	if ate and bool(facts.get("cells_mode", false)):
		ops.append("load_cells")
	var fed := bool(facts.get("canteen_open", false)) and not bool(facts.get("tutorial", false))
	if fed and ate:
		ops.append("record_eaten")
	elif fed:
		ops.append("clear_last")
	if ate:
		ops.append("clear_pot")
	return {"meal": ate, "ops": ops, "why": ""}


## 一局结算后的营地步骤：按原顺序列出每步跑还是跳。facts：formal（正式出征）、visible（委托簿露着）、nursery_open。
static func after_run(snap: Dictionary, facts: Dictionary) -> Array[Dictionary]:
	var formal := bool(facts.get("formal", false))
	var visible := bool(facts.get("visible", false))
	var out: Array[Dictionary] = []
	for action in AFTER_RUN:
		var host_ok := true     # 原流程自己的前提
		match action:
			"commission.arrive":
				host_ok = formal
			"nursery.advance":
				host_ok = formal
			"commission.board":
				host_ok = visible
		var r := allow(snap, action, {"facility_open": bool(facts.get("nursery_open", false))} if action == "nursery.advance" else {})
		var run := host_ok and bool(r["ok"])
		out.append({"action": action, "run": run, "why": "" if run else ("host" if not host_ok else String(r["why"]))})
	return out


## 推导科技效果用的等级：效果总关 → 全 0；单关的那几项 → 0。原表不动（不删等级）。
static func levels_for_effects(snap: Dictionary, levels: Dictionary) -> Dictionary:
	var out := {}
	var all_off := not K.on(snap, K.TECH_EFFECTS)
	var off: Array = snap.get("tech_effects_off", [])
	for id in levels:
		out[id] = 0 if all_off or off.has(String(id)) else levels[id]
	return out


## 交 MOD-07：每个动作的键、阶段、键关处理、检查位置和提交点。
static func entry_points() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var names := ACTIONS.keys()
	names.sort()
	for n in names:
		var a: Dictionary = ACTIONS[n]
		out.append({"action": n, "key": a["key"], "phase": a["phase"], "off": a["off"], "check": a["check"], "submit": a["submit"],
			"side": SIDE.get(n, "")})
	return out
