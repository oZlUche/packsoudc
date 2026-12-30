## 收藏家在一局里的专属部分（报告 478）：巡展在 [code]collector_exhibit.gd[/code]，图录、随行商人、持金流、布展各有各的文件，
## 这里只管什么时候叫它们。战斗里的那一半是 [CollectorBattle]
class_name CollectorRun
extends RoleRun

const Exhibit = preload("res://core/run/roles/collector_exhibit.gd")
const Catalog = preload("res://core/run/roles/collector_catalog.gd")
const Curation = preload("res://core/run/roles/collector_curation.gd")
const Wealth = preload("res://core/run/roles/collector_wealth.gd")
const Shop = preload("res://core/run/roles/private_shop.gd")
## 解锁：实际带出过几种普通物品
const COMMON_KINDS := 2


func card_art() -> String:
	return "level/card_next_search"


func kit_skill() -> Dictionary:
	return {"active": false,
		"name": {"zh":"巡展 · 闭展", "en":"Tour · Closing Sale"},
		"text": {"zh":"展品无法使用。每到一处，按展品总价获得 4% 金币和 0.4% 经验，凑齐展览组合可得更多。成功撤离时，收藏家分走一半随身金币。展品可入藏，或按总价的一半拍卖换取营地金币。", "en":"Items in the display case can't be used. Each stop pays 4% of their total value in coins and 0.4% in experience, more with a full show. On extraction the Collector takes half your purse. Donate the exhibits or auction them for half their value in camp coins."}}


## 图鉴开放（教程走完）且实际带出过两种普通物品（docs/plans/2026-12-19-collector.md 开局表）。读图鉴计数，旧记录直接追认
func unlocked(flow: GameFlow) -> bool:
	if flow.meta == null or flow.items == null or not flow.tutorials_done():
		return false
	var kinds := 0
	for key in flow.meta.codex:
		var def := flow.items.get_def(StringName(String(key)))
		if def != null and def.rarity == 0 and not def.is_bag and int(flow.meta.codex[key]) > 0:
			kinds += 1
			if kinds >= COMMON_KINDS:
				return true
	return false


## 随行商人的棋盘跟着存档
func restoring(d: Dictionary) -> void:
	Shop.reserve_uids(d.get("exhibit", {}) if d.get("exhibit", {}) is Dictionary else {})


## 借来的通行证落地
func card_taken(run: RunState, card_id: StringName) -> void:
	if card_id == &"card_collector_pass":
		Curation.grant_pass(run)


func card_note(run: RunState, card_id: StringName) -> String:
	if card_id == &"card_collector_catalog":
		return Catalog.next_text(LevelModule.of(run).count_of(card_id))
	var now := Wealth.now_text(run, card_id)
	return " " + now if now != "" else ""


## 展柜组合，雇来的护卫和射手，持金流
func compile(run: RunState, spec: CombatantSpec) -> void:
	Catalog.compile(run, spec)
	Shop.compile(run, spec)
	Wealth.compile(run, spec)


## 【一掷千金】开场伤害已写入战斗，清空本次累计。
func fight_started(run: RunState, _me: CombatantSpec, _type: StringName) -> void:
	Wealth.consume(run)


## 护卫只管一战
func fight_finished(run: RunState, _result: BattleResult, _won: bool) -> void:
	Shop.after_battle(run)


## 【轻装布展】
func weight_relief(run: RunState, rules: Array) -> int:
	return Curation.weight_relief(run, rules) if run.board != null else 0


## 发起移动时锁定柜内清单；挂起后挪物不改这一趟
func set_out(run: RunState) -> void:
	Exhibit.lock(run)


func arrived(run: RunState, intent: MoveIntent, _fresh: bool, _first_visit: bool) -> void:
	Exhibit.arrive(run, intent)


## 巡展能挣多少
func step_forecast(run: RunState, intents: Array[MoveIntent], out: Dictionary) -> void:
	var shown: Array[int] = []
	for intent in intents:
		shown.append_array(Exhibit.stops_of(intent))
	var got := Exhibit.forecast(run, shown, Exhibit.appraise(run.board, Exhibit.show_bonus(run), run))
	out[ActionPreview.SHOW_GOLD] = int(got["gold"]) + int(got["dividend"])
	out[ActionPreview.SHOW_XP] = int(got["xp"])


## 消费账本
func money_moved(run: RunState, delta: int, reason: StringName) -> void:
	Wealth.record(run, delta, reason)


## 闭展：柜里的交给收藏家，不进带回棋盘、仓库、托付；钱包对分
func closing(run: RunState, r: RunResult) -> void:
	var close := Exhibit.close_out(run.board, r.balance)
	r.exhibit_delivered = close.delivered
	r.exhibit_total = int(close.total)
	r.exhibit_auction = int(close.auction)
	r.collector_cut = int(close.collector)
	r.balance = int(close.player)
	for uid in r.exhibit_delivered:
		if r.destinations.has(uid):
			r.destinations[uid]["target"] = "delivered"


## 见 [method RoleRun.talked_about]
func talked_about(_extracted: bool) -> String:
	return "collector_run"


## 见 [method RoleRun.fell_token]
func fell_token() -> StringName:
	return &"cracked_bell"
