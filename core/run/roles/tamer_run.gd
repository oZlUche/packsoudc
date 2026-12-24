## 驯兽师在一局里的专属部分（报告 478 的写法）：TAMER-03 的六张普通牌（docs/plans/2026-12-24-merchant-tamer-cards-2.md 第二节）。
##
## 【护主】每只宠物开战给护甲；【磨牙】【换岗】在战斗里（[TamerBattle]）；【认路】每张图头几步不花倒计时；
## 【分食】休息后的下一场每只宠物给护甲（战斗之间生命本来就是满的，所以不写回血）；【撒欢】打赢后的下一场宠物出手提前。
## TAMER-02 的八张还在 [TamerCards]
class_name TamerRun
extends RoleRun

## 护主：每只宠物每张牌几点。设计稿写 10；五只宠物选八次要 400，超过史诗甲（骑士板甲 265、石板披甲 320），改成 6
const GUARD_ARMOR := 6
const SHARE_ARMOR := 8
const ROMP_SEC := 0.5
const TRAIL_STEPS := 2
const TRAIL_PETS := 2
## 各张牌的上限（护主不限）
const MOST := {"gnaw": 3, "trail": 2, "share": 3, "romp": 2, "swap": 3}

## 记在 [member LevelModule.god_state]：只管下一场的两样
const SHARE_DUE := "tamer_share_due"
const ROMP_DUE := "tamer_romp_due"
## 记在 [member GameMap.layout_meta]：这张图认路免了几步、一共拨回几点
const TRAIL_KEY := "tamer_trail"


static func rank(run: RunState, key: String) -> int:
	var n := TamerCards.rank(run, key)
	return mini(n, int(MOST[key])) if MOST.has(key) else n


static func _due(run: RunState, key: String) -> bool:
	var lv := LevelModule.of(run)
	return lv != null and bool(lv.god_state.get(key, false))


#region 开战
func compile(run: RunState, spec: CombatantSpec) -> void:
	var ids := TamerCards.pets(run, spec)
	if ids.is_empty():
		return
	var armor := GUARD_ARMOR * rank(run, "guard")
	if _due(run, SHARE_DUE):
		armor += SHARE_ARMOR * rank(run, "share")
	if armor > 0:
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += armor * ids.size() * StatMath.ONE
	var romp := rank(run, "romp")
	if romp > 0 and _due(run, ROMP_DUE):
		for uid in ids:
			spec.pet_early[uid] = int(spec.pet_early.get(uid, 0)) + StatMath.from_float(ROMP_SEC * romp)
	var gnaw := rank(run, "gnaw")
	var swap := rank(run, "swap")
	if gnaw > 0 or swap > 0:
		var me := TamerBattle.new()
		me.pets = TamerCards.by_place(run.board, ids)
		me.gnaw = gnaw
		me.swap = swap
		spec.role = me


func fight_started(run: RunState, _me: CombatantSpec) -> void:
	var lv := LevelModule.of(run)
	if lv != null:
		lv.god_state.erase(SHARE_DUE)
		lv.god_state.erase(ROMP_DUE)


func fight_settled(run: RunState, result: BattleResult) -> void:
	if result.winner == 0 and rank(run, "romp") > 0:
		LevelModule.of(run).god_state[ROMP_DUE] = true


func rested(run: RunState) -> void:
	if rank(run, "share") > 0:
		LevelModule.of(run).god_state[SHARE_DUE] = true


## 改信清掉的是神的累积，这两样是宠物的
func kept_on_convert(god_state: Dictionary) -> Dictionary:
	var out := {}
	for key: String in [SHARE_DUE, ROMP_DUE]:
		if god_state.has(key):
			out[key] = god_state[key]
	return out
#endregion


#region 走路：认路
func step_quote(run: RunState, clock: CountdownModule, intent: MoveIntent, _fresh: bool, start: int, end: int, state: Dictionary) -> Dictionary:
	var cost := clock.spent_delta(start, end)
	var used := int(state.get("steps", 0))
	if cost <= 0 or intent == null or intent.kind != MoveIntent.STEP or used >= TRAIL_STEPS * rank(run, "trail") or TamerCards.pets(run).size() < TRAIL_PETS:
		return {}
	return {"used": used, "refund": cost}


func step_state(run: RunState) -> Dictionary:
	return (run.map.layout_meta.get(TRAIL_KEY, {}) as Dictionary).duplicate() if run.map != null else {}


func step_commit(state: Dictionary, ticket: Dictionary) -> int:
	if int(ticket.get("used", -1)) != int(state.get("steps", 0)):
		return -1
	state["steps"] = int(ticket["used"]) + 1
	state["refunded"] = int(state.get("refunded", 0)) + int(ticket["refund"])
	return int(ticket["refund"])


func step_taken(run: RunState, ticket: Dictionary) -> void:
	var state := step_state(run)
	if step_commit(state, ticket) >= 0:
		run.map.layout_meta[TRAIL_KEY] = state


func steps_refunded(run: RunState) -> int:
	return int(step_state(run).get("refunded", 0))
#endregion


## 选牌页：这张牌现在的收益，还没拿的按拿一张算（空 = 不是这六张）
func card_note(run: RunState, card_id: StringName) -> String:
	var line := _now(run, card_id)
	return " " + line if line != "" else ""


static func _now(run: RunState, card_id: StringName) -> String:
	var key := String(card_id).trim_prefix("card_tamer_")
	if not key in ["guard", "gnaw", "trail", "share", "romp", "swap"]:
		return ""
	var ids := TamerCards.pets(run)
	if ids.is_empty():
		return UiText.t("tamer.now_no_pet")
	match key:
		"guard":
			return UiText.t("tamer.now_guard") % [ids.size(), GUARD_ARMOR * maxi(1, rank(run, key)) * ids.size()]
		"share":
			return UiText.t("tamer.now_share") % [ids.size(), SHARE_ARMOR * maxi(1, rank(run, key)) * ids.size()]
		"trail":
			var left := maxi(0, TRAIL_STEPS * maxi(1, rank(run, key)) - int(run.map.layout_meta.get(TRAIL_KEY, {}).get("steps", 0))) if run.map != null else 0
			return UiText.t("tamer.now_trail") % left if ids.size() >= TRAIL_PETS else UiText.t("tamer.now_trail_off")
	var fighters := ids.filter(func(uid: int) -> bool: return _strikes(run.board.get_item(uid).def))
	return UiText.t("tamer.now_strikers") % fighters.size()


## 自己会出手的宠物（雏鹫、幼蟹只跟着伙伴动）
static func _strikes(def: ItemDef) -> bool:
	return def.combat != null and def.combat.rules.any(func(r: AbilityRule) -> bool: return r.trigger.is_self_driven())
