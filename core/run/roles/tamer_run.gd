## 驯兽师在一局里的专属部分（报告 478）：驯服在 [TamerTame]，八张牌在 [TamerCards]，这里只管什么时候叫它们。战斗里的那一半是 [TamerBattle]
class_name TamerRun
extends RoleRun


func card_art() -> String:
	return "level/card_weapon_haste"


func kit_skill() -> Dictionary:
	return {"active": false,
		"name": {"zh":"驯服 · 兽栏", "en":"Tame · Kennel"},
		"text": {"zh":"打赢普通或精英野兽后，可以放弃这一场的战利品，带走它的幼崽。兽栏只放宠物，栏里的宠物不计重。", "en":"After beating a normal or elite beast, give up that fight's spoils to take its cub. The kennel holds pets only, and pets inside weigh nothing."}}


## 累计打赢三种不同的野兽（旧存档按图鉴补算）
func unlocked(flow: GameFlow) -> bool:
	return TamerTame.unlocked(flow.meta, flow.enemies)


## 【轻笼】：兽栏外的宠物计重减半
func modify(run: RunState, ctx: RunContext) -> void:
	var cage := TamerCards.weight_rule(run)
	if not cage.is_empty():
		ctx.weight_pct.append(cage)


func card_note(run: RunState, card_id: StringName) -> String:
	var now := TamerCards.now_text(run, card_id)
	return " " + now if now != "" else ""


func compile(run: RunState, spec: CombatantSpec) -> void:
	TamerCards.compile(run, spec)


## 打赢普通 / 精英野兽，战利品屏多「带走幼崽」；什么都没掉也要有一屏让驯兽师选
func loot_ready(run: RunState, corpse: GridInventory) -> bool:
	TamerTame.offer(run, corpse)
	return not TamerTame.record(run).is_empty()


## 【两手都要】：换了容器也盯着
func loot_moved(run: RunState) -> void:
	TamerTame.watch(run)


## 【两手都要】：全拿也只拿一件（第一件）
func loot_take_all(run: RunState) -> int:
	if not TamerTame.both_open(run):
		return -1
	var left := TamerTame.both_left(run)
	var one := not left.is_empty() and InventoryService.transfer_auto(run.pending_loot, left[0], run.storage)
	run.discard_loot()
	return 1 if one else 0


## 这一场的「带走幼崽」跟着作废
func loot_closed(run: RunState) -> void:
	TamerTame.forget(run)
