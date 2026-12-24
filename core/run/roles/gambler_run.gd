## 赌徒在一局里的专属部分（报告 478）：赌桌的规则在 [GamblerTable]，无信者的八张牌在 [code]gambler_cards.gd[/code]，谁都能选的六张在 [code]gambler_more.gd[/code]，这里只管什么时候叫它们
class_name GamblerRun
extends RoleRun

const Table := preload("res://core/run/roles/gambler_table.gd")
const Cards := preload("res://core/run/roles/gambler_cards.gd")
const More := preload("res://core/run/roles/gambler_more.gd")


func card_art() -> String:
	return "cost_money"     # 赌徒的牌还没有自己的图：先用钱币


## 从废墟成功撤离过一次
func unlocked(flow: GameFlow) -> bool:
	return flow.meta.chapter_extractions_of(&"free_mode") > 0


func ending(run: RunState, extracted: bool) -> void:
	Table.close(run, extracted)


func card_useful(run: RunState, card_id: StringName) -> bool:
	return More.useful(run, card_id)


func card_taken(run: RunState, card_id: StringName) -> void:
	Cards.on_pick(run, card_id)


func card_note(run: RunState, card_id: StringName) -> String:
	return Cards.now_line(run, card_id) + More.now_line(run, card_id)


func compile(run: RunState, spec: CombatantSpec) -> void:
	Cards.compile(run, spec)
	More.compile(run, spec)


func fight_started(run: RunState, _me: CombatantSpec, _type: StringName) -> void:
	More.on_fight(run)


func fight_finished(run: RunState, result: BattleResult, _won: bool) -> void:
	Table.on_battle(run, result)


func battle_notes(run: RunState) -> Array[PassiveNote]:
	return Cards.notes(run) + More.notes(run)


func moved(run: RunState, intent: MoveIntent, entered: bool) -> void:
	Table.on_moved(run, intent, entered)


## 桌上这一手和赶路那一手押着的点
func held_nodes(run: RunState) -> Array[int]:
	return [int(Table.hand(run).get("target", -1)), int(Table.road(run).get("id", -1))]


func search_opened(run: RunState, session: SearchSession) -> void:
	More.on_chest(run, session)
	var ws: WeakRef = weakref(session)
	session.searched.connect(func(got: Array[StringName], met: Dictionary): Table.on_search(run, ws.get_ref() as SearchSession, got, met))


func vitality_spent(run: RunState, delta: int, reason: StringName) -> void:
	Table.on_spent(run, delta, reason)


func faith_changed(run: RunState) -> void:
	Cards.on_faith(run)


func kept_on_convert(god_state: Dictionary) -> Dictionary:
	return More.kept(god_state)


## 见 [method RoleRun.fell_token]
func fell_token() -> StringName:
	return &"bone_dice"
