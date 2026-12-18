## MOD-186：真实路线复测（沿 QA #2075 的 multi 探针，只走宿主写点，不另记候选账）。
## free_mode 进阶三，种子 5，出生点 2，走 12→13→4→5→6→16→26→34（34 号先猎手后精英）。
## 参数：route | repeat | smite（第一项）；on | off（战斗追踪）；write | read（read = 续玩读档后报数再存）
##   godot --headless --path . -s res://tools/mod_186_route.gd -- route off write
extends SceneTree

const S := preload("res://tests/run/flow_support.gd")
const GF := preload("res://tests/run/test_game_flow.gd")

var f: GameFlow
var heard: Array = []


func report(label: String) -> void:
	var r := f.run
	var stats: Array = DamageStatsLog.read(DamageStatsLog.path_of(f.slots.root + "/1", r.run_id)).get("battles", [])
	var seq := r.battle_order.seq if r.battle_order != null else 0
	print("%s step=%d pos=%d W/L=%d/%d coins=%d items=%d replay/stats=%d/%d seq=%d" % [label, r.travel.history.size(), r.travel.current_id,
		int(r.tally.get("battles_won", 0)), int(r.tally.get("battles_lost", 0)), r.wallet.balance, r.board.item_count() + r.storage.item_count(),
		RunReplays.count(f.replays_dir()), stats.size(), seq])


func event(node: MapNode, result: BattleResult, won: bool) -> void:
	heard.append([node, result, won])
	print("event node=%d type=%s seq=%d" % [node.id, String(f.run.events.last_battle.get("type", "")), int(f.run.battle_seq(node, result, won)["seq"])])


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var keep := args.has("read")
	var c := TestSupport.load_content("free_mode", ["hunter_defs", "loadouts"])
	var diff: DifficultyDef = load("res://data/difficulties/ascension_3.tres")
	f = S.flow(c, "m186", 10000.0, null, keep)
	f.slots = SaveSlots.new("user://m186")
	f.slot = 1
	f.settings.battle_trace = args.has("on")
	f.difficulties = [diff] as Array[DifficultyDef]
	f.faith_defs = FaithDef.load_all()
	if keep:
		if not f.continue_run():
			print("load failed")
			quit(2)
			return
	else:
		f.meta.grant_unlock(diff.requires_unlock)
		f.begin(c.chapter, GF._loadout(c, &"standard"), 5, [] as Array[int], null, [], diff)
		f.pick_spawn(2)
	f.apply_battle_trace()
	if keep:
		report("read")
	else:
		f.run.events.battle_finished.connect(event)
		if args.has("smite"):
			S.follow(f.run, &"brute")
			LevelModule.of(f.run).taken["god_brute_smite"] = 1
			f.step_to(12)
			print("smite=", f.smite(SmitePerk.USES))
			S.settle(f)
			report("smite")
		else:
			for id in [12, 13, 4, 5, 6, 16, 26, 34]:
				f.step_to(id)
				S.settle(f)
				report("at %d" % id)
				if id == 13 and args.has("repeat"):
					var h: Array = heard.back()
					f.run.events.battle_finished.emit(h[0], h[1], h[2])
					report("repeat")
					break
	print("save=", f.save())
	f.run.dispose()
	quit()
