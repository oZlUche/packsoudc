extends SceneTree
## v9.64（PR #1045）蛮神专属牌【竭力】：耐力不够时先用光剩下的耐力，差额用生命补（由 ex1036 改）。真走 RunState 编译（30 级附近的牌之外只加这一张），对 5 万血木桩打 30 秒
const G := preload("res://tests/run/test_god_cards_388.gd")
var bad := 0

func ok(c: bool, msg: String) -> void:
	print("EX1045 %s %s" % ["OK " if c else "BAD", msg])
	if not c: bad += 1

func _count(res: BattleResult) -> Dictionary:
	var out := {"fired": 0, "exert": 0, "exert_hp": 0, "min_hp": 1e9, "stamina_cost": 0, "rage": 0, "first": -1, "st_before": -1.0, "zero_st": 0, "last_st": -1.0}
	for raw in res.log:
		var e := raw as BattleEvent
		if e.side != 0: continue
		if e.name == BattleEvent.ITEM_FIRED: out["fired"] += 1
		elif e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("key", "")) == BruteRage.EXERT_KEY:
			out["exert"] += 1; out["exert_hp"] += int(e.payload.get("count", 0))
			if out["first"] < 0: out["first"] = int(e.payload.get("count", 0)); out["st_before"] = out["last_st"]
		elif e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("key", "")) == "faith_mechanic":
			pass
		elif e.name == BattleEvent.RESOURCE_CHANGED:
			var k := String(e.payload.get("key", ""))
			if k == "hp": out["min_hp"] = minf(out["min_hp"], StatMath.to_float(e.get_int(&"current")))
			if k == "stamina":
				out["last_st"] = StatMath.to_float(e.get_int(&"current"))
				if String(e.get_name(&"reason")) == String(BattleEvent.REASON_COST):
					out["stamina_cost"] += 1
					if e.get_int(&"current") == 0: out["zero_st"] += 1
	return out

func _fight(run: RunState, secs: float) -> Array:
	var me := run.compile_player()
	var dummy := BattleCompiler.compile_board(GridInventory.new(Vector2i(4, 4), 1, false), CombatantBaseline.with_hp(50000.0))
	var rng := RandomNumberGenerator.new(); rng.seed = 1036
	var res := BattleSim.run(me, dummy, rng, secs)
	return [res, _count(res), me]

func _init() -> void:
	var run := G._start(1036, &"brute")
	var lv := LevelModule.of(run)
	ok(run.active_faith_id() == &"brute", "开局奉蛮神")
	var row := lv.rules().card(&"god_brute_exert")
	ok(not row.is_empty() and not lv.rules().is_qual(&"god_brute_exert") and bool(row.get("once", false)), "牌表里有竭力，不再是质变牌、只拿一次：%s" % str(row))
	print("EX1045 1 级时 eligible = %s" % str(lv.eligible(&"god_brute_exert")))
	print("EX1045 牌面 zh：%s" % UiText.t("gcard.god_brute_exert"))
	for id in [&"steel_twin_axes", &"felling_axe", &"shortsword"]:
		if TestSupport.put(run.board, run.items.get_def(id)) == null: print("EX1045 放不下 ", id)
	var a := _fight(run, 30.0)
	lv.taken[&"god_brute_exert"] = 1
	var b := _fight(run, 30.0)
	var ca: Dictionary = a[1]; var cb: Dictionary = b[1]
	print("EX1045 没拿：出手 %d、付耐力 %d、竭力 %d、最低生命 %.0f" % [ca["fired"], ca["stamina_cost"], ca["exert"], ca["min_hp"]])
	print("EX1045 拿了：出手 %d、付耐力 %d、竭力 %d（共 %d 生命）、最低生命 %.0f" % [cb["fired"], cb["stamina_cost"], cb["exert"], cb["exert_hp"], cb["min_hp"]])
	ok(ca["exert"] == 0, "没拿牌：不用生命付")
	ok(cb["exert"] > 0 and cb["fired"] > ca["fired"], "拿了：耐力不够时用生命付，出手更多（%d → %d）" % [ca["fired"], cb["fired"]])
	print("EX1045 第一次竭力：此前耐力 %.1f，补了 %d 生命；付耐力后耐力正好归零 %d 次" % [cb["st_before"], cb["first"], cb["zero_st"]])
	ok(cb["zero_st"] > 0, "剩下的耐力先用光（付到 0 的次数 %d）" % cb["zero_st"])
	ok(cb["min_hp"] > 0.0, "不会把自己打死（最低 %.0f）" % cb["min_hp"])
	# 战记两种语言
	var res: BattleResult = b[0]
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var hit := ""
		for l in BattleNarrator.lines(res, ["我", "木桩"], [{}, {}], [{}, {}]):
			var p := BattleNarrator.plain(l)
			if p.contains("竭力") or p.contains("overexert"): hit = p; break
		ok(hit != "", "战记 %s：%s" % [lang, hit])
	UiText.lang = "zh"
	run.dispose()
	print("EX1045 完 BAD %d" % bad)
	quit(0)
