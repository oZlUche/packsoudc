## QA-Entrust-Coverage#qa-2050 · MOD-160：GameFlow 正式开局关 items.sets（或没有套装追踪器）时，compile_player 照常编译：
## 试算与实编译都不为空、只少套装修饰与规则、增益条不列套装、计件照旧；两件档分无规则 / 带刀的第一条规则；
## 开局与两轮续玩各编译一次，最后真打一场有胜负。非套装效果（战包等）开关前后逐件一致。
extends RefCounted

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const A := preload("res://tests/run/test_mod_08_items_a2.gd")
const PREFIX := "qa_mod10_sets"


## 一趟：{rounds: [{preview, real, notes, count, rules, digest, set_uids}], fought, won_lost}
static func _trip(mode: String, rule: bool) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var kit: LoadoutDef = GF._loadout(c, &"standard").duplicate()
	c.sets = A._sets()
	if rule:
		c.sets.get_def(&"mod08_set").tiers[0].rules.append(c.items.get_def(&"knife").combat.rules[0])
	for id in ["qa_a", "qa_b"]:
		c.items.register(A._set_item(id))
	# 换成新数组：duplicate() 浅拷贝和缓存里的标准装具共用 items，原地 assign 会改到后面的套件
	var kit_items: Array[StringName] = [&"war_pack", &"qa_a", &"qa_b"]
	kit.items = kit_items
	var a: Dictionary = GF._seed_with(c, &"battle", kit.items)
	var tag := PREFIX + mode + str(rule)
	var f := S.flow(c, tag)
	f.module_switches = {"items.sets": mode != "off"}
	f.save_settings()
	var r := f.begin(c.chapter, kit, int(a["seed"]))
	f.pick_spawn(a["entry"])
	var rounds: Array = []
	for n in 3:
		if n > 0:
			f.save()
			f = S.flow(c, tag, 10000.0, null, true)
			f.settings = GameSettings.load_from(f.settings_path)
			f.continue_run()
			r = f.run
		var keep := r.tracker
		if mode == "missing":
			r.tracker = null
		var notes: Array = []
		for note in BattlePassives.of(r):
			if String(note.id).begins_with("set:"):
				notes.append(String(note.id))
		var p := r.compile_player(true)
		var b := r.compile_player()
		var set_uids: Array = []
		for inst in r.board.items():
			if String((inst as ItemInstance).def.set_id) == "mod08_set":
				set_uids.append((inst as ItemInstance).uid)
		rounds.append({"preview": p != null and not p.items.is_empty(), "real": b != null and not b.items.is_empty(),
			"notes": notes, "count": keep.count_of(&"mod08_set"), "rules": b.set_rules.size() if b != null else -1,
			"digest": A._digest(b) if b != null else [], "set_uids": set_uids})
		r.tracker = keep
	var stepped := f.step_to(a["next"])
	var fought := f.start_battle()
	var out := {"rounds": rounds, "stepped": stepped, "fought": fought,
		"decided": int(r.tally["battles_won"]) + int(r.tally["battles_lost"])}
	r.dispose()
	S.cleanup(tag)
	return out


static func _dmg(row: Array) -> float:
	return float((row[1] as Dictionary).get("damage", 0.0))


static func _check(t: TestCase, rule: bool) -> void:
	var on := _trip("on", rule)
	var tag := "rule" if rule else "plain"
	var digests := {}
	for mode in ["off", "missing"]:
		var got := _trip(mode, rule)
		digests[mode] = (got["rounds"] as Array).map(func(x): return x["digest"])
		for n in 3:
			var g: Dictionary = got["rounds"][n]
			var o: Dictionary = on["rounds"][n]
			var at := "%s/%s round %d" % [tag, mode, n]
			t.eq([g["preview"], g["real"]], [true, true], at + ": preview and real compile")
			t.eq([g["notes"], g["rules"]], [[], 0], at + ": no set buff note, no set rules")
			t.eq(g["count"], 2, at + ": pieces still counted")
			var dg: Array = g["digest"]
			var dn: Array = o["digest"]
			t.eq(dg.size(), dn.size(), at + ": same items compiled")
			for i in mini(dg.size(), dn.size()):
				var uid := int(dg[i][0])
				if (g["set_uids"] as Array).has(uid):
					t.check(_dmg(dg[i]) < _dmg(dn[i]) and _dmg(dg[i]) > 0.0, at + ": set piece %d loses the set bonus, keeps its own damage" % uid)
				else:
					t.eq(dg[i], dn[i], at + ": non-set item %d unchanged" % uid)
		t.eq([got["stepped"], got["fought"], got["decided"]], [true, true, 1], "%s/%s: real fight decided" % [tag, mode])
	t.eq(digests["off"], digests["missing"], tag + ": key off and no tracker compile the same")
	for n in 3:
		var o: Dictionary = on["rounds"][n]
		t.eq([o["preview"], o["real"], o["notes"], o["rules"], o["count"]], [true, true, ["set:mod08_set"], 1 if rule else 0, 2],
			"%s/on round %d: set effects and note as before" % [tag, n])
	t.eq([on["fought"], on["decided"]], [true, 1], tag + "/on: real fight decided")


static func run_plain(t: TestCase) -> void:
	_check(t, false)


static func run_rule(t: TestCase) -> void:
	_check(t, true)
