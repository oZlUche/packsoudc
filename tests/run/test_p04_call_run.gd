## P04-4 A7 弹药（Codex b9d231d9f）：装载的晶石被调用几次，经过**真实的一场战斗和战后耐久结算**（[WearModule]）也只扣一次；
## 和不配驱动、法杖自己出手的对照组差值相同。核对前后差值，不靠 fed_uids 长度推断
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const Crystal := preload("res://tests/run/test_crystal_148.gd")
const Call := preload("res://tests/battle/test_p04_call.gd")


## 一局、一块法杖棋盘（左边火晶石；[param driver] 真 = 法杖右边再放一个调用驱动），在第一个战斗点上真打一场。
## 返回 {before, after, calls, staff_fire_hits, won}
static func _fight(driver: bool) -> Dictionary:
	var c := CS._content()
	var s := CS._start(c, null)
	if s == null:
		return {}
	var b := Crystal._staff_board(c.items, &"fire_crystal", &"")
	if driver:
		var d := ItemInstance.create(Call._driver())
		(b["board"] as GridInventory).place(d, Vector2i(3, 0), 0)
	s.board = b["board"]
	s.player_baseline = CombatantBaseline.with_hp(5000.0)     # 撑久一点：法杖要被调用好几下
	var crystal := b["left"] as ItemInstance
	var staff := b["staff"] as ItemInstance
	var node := CS._battle_node(s)
	if node == null:
		s.dispose()
		return {}
	var before := crystal.charges()
	var got := {}
	s.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, _w: bool): got["result"] = res)
	var won := s.events.fight_content(node, &"battle", node.content)
	var spec := s.events.last_battle.get("player", null) as CombatantSpec
	var it: CompiledItem = spec.item_of(staff.uid) if spec != null else null
	var hits := 0
	var r := got.get("result", null) as BattleResult
	if r != null:
		for e in r.log:
			if e.name == BattleEvent.DAMAGE and e.get_int(&"uid") == staff.uid:
				hits += 1
	var result := {"before": before, "after": crystal.charges(), "won": won, "hits": hits,
		"fed": spec.fed_uids.duplicate() if spec != null else [], "stopped": it != null and it.stopped}
	s.dispose()
	return result


static func run_loaded_wear_settle(t: TestCase) -> void:
	t.begin("P04-4 A7 弹药 · 真实一场 + 战后耐久结算：法杖被调用多次，晶石只扣 1；和法杖自己出手的对照组差值相同")
	var solo := _fight(false)
	var duo := _fight(true)
	t.check(not solo.is_empty() and not duo.is_empty(), "两局都打成了")
	if solo.is_empty() or duo.is_empty():
		return
	t.check(bool(duo["stopped"]), "配了驱动：法杖停掉自主，只被调用")
	t.check(int(duo["hits"]) >= 2, "这一场法杖被调用出手不止一次（%d 下）" % int(duo["hits"]))
	t.eq(int(solo["before"]) - int(solo["after"]), 1, "对照组（自己出手）：一场扣 1（%d → %d）" % [solo["before"], solo["after"]])
	t.eq(int(duo["before"]) - int(duo["after"]), 1, "被调用组：一场也只扣 1（%d → %d）" % [duo["before"], duo["after"]])
	t.eq(int(duo["before"]) - int(duo["after"]), int(solo["before"]) - int(solo["after"]), "两组差值相同")
	print("[p04-call-run] 自己出手 %s；被调用 %s" % [solo, duo])
