## 423 (author 2026-11-30): hunters and bosses say short lines when the player gets to them; hunters remember the last fight.
## Presentation only: the lines are planned from the finished log.
extends RefCounted


static func _ev(n: StringName, sec: float, side: int, payload: Dictionary = {}) -> BattleEvent:
	return BattleEvent.make(n, StatMath.from_float(sec), side, payload)


static func _hp(sec: float, side: int, cur: int, mx: int = 100) -> BattleEvent:
	return _ev(BattleEvent.RESOURCE_CHANGED, sec, side, {"key": "hp", "delta": -1, "reason": "damage", "current": cur, "max": mx})


static func _stack(sec: float, buff: String, side: int = 1, delta: int = 1) -> BattleEvent:
	return _ev(BattleEvent.STATUS_STACKED, sec, side, {"buff": buff, "delta": delta, "stacks": delta})


static func _line(key: String, text: String, when: StringName = &"") -> BarkLine:
	var l := BarkLine.new()
	l.key = StringName(key)
	l.when = when
	l.text = text
	return l


static func _def(lines: Array) -> BarkDef:
	var d := BarkDef.new()
	d.id = &"t"
	d.lines.assign(lines)
	return d


static func _debuffs() -> Dictionary:
	var out := {}
	for id in ["poison", "bleed"]:
		var b := BuffDef.new()
		b.id = StringName(id)
		b.is_debuff = true
		out[b.id] = b
	var good := BuffDef.new()
	good.id = &"haste"
	out[good.id] = good
	return out


static func _keys(plan: Array[Dictionary]) -> Array:
	return plan.map(func(p: Dictionary) -> String: return String(p["key"]))


static func _texts(plan: Array[Dictionary]) -> Array:
	return plan.map(func(p: Dictionary) -> String: return (p["line"] as BarkLine).text)


static func run_plan(t: TestCase) -> void:
	t.begin("423 · plan: opening, first debuff (narrowed, by hp state), once per key, the gap, endings")
	var def := _def([_line("open", "hi"), _line("status", "trick"), _line("status:poison", "dirty", BarkLine.STRONG),
		_line("status:poison", "fast", BarkLine.WEAK), _line("hp_half", "ow"), _line("hp_low", "no"), _line("armor_break", "plate"),
		_line("foe_low", "ha"), _line("win", "mine"), _line("lose", "next"), _line("reaction", "boom")])
	var events_: Array[BattleEvent] = [
		_ev(BattleEvent.BATTLE_START, 0.0, -1),
		_stack(1.0, "haste"),                       # a buff, not a debuff: silent
		_stack(1.5, "poison", 0),                   # on the player: silent
		_stack(5.0, "poison"),
		_stack(6.0, "bleed"),                       # inside the gap: dropped
		_stack(10.0, "poison"),                     # already said
		_stack(11.0, "bleed"),                      # the general status line is still free
		_hp(16.0, 1, 45),
		_ev(BattleEvent.RESOURCE_CHANGED, 21.0, 1, {"key": "armor", "delta": -5, "current": 0, "max": 30}),
		_hp(26.0, 1, 20),
		_hp(27.0, 0, 20),                           # the cap of five mid lines is reached
		_ev(BattleEvent.DIED, 27.5, 1),
	]
	var plan := BarkScript.plan(events_, def, _debuffs())
	t.eq(_keys(plan), ["open", "status:poison", "status", "hp_half", "armor_break", "hp_low", "lose"], "what is said, in order")
	t.eq(_texts(plan)[1], "dirty", "above half hp: the strong line")
	t.eq(float(plan[1]["time"]), 5.0, "at the moment it happened")
	t.eq(plan.filter(func(p): return String(p["key"]) == "foe_low").size(), 0, "sixth mid line is not said")
	t.eq(_keys(BarkScript.plan(events_, def, _debuffs(), {}, 0, 2)), ["open", "status:poison", "status", "lose"], "425: an ordinary enemy says two mid lines, the ending still comes")
	t.eq(BarkScript.plan(events_, null, _debuffs()).size(), 0, "no lines for this opponent: nothing")
	var weak: Array[BattleEvent] = [_ev(BattleEvent.BATTLE_START, 0.0, -1), _hp(1.0, 1, 40), _stack(6.0, "poison"), _ev(BattleEvent.DIED, 6.5, 0)]
	var p2 := BarkScript.plan(weak, def, _debuffs())
	t.eq(_texts(p2), ["hi", "fast", "mine"], "at half hp or below: the weak line; a line inside the gap is dropped; the ending ignores the gap")
	t.eq(_texts(BarkScript.plan(weak, def, _debuffs(), {}, 7)), _texts(BarkScript.plan(weak, def, _debuffs(), {}, 7)), "same seed, same lines")
	var react: Array[BattleEvent] = [_ev(BattleEvent.EFFECT_RESOLVED, 3.0, 1, {"effect": ReactionResolver.EFFECT, "reaction": "fire_poison"}),
		_ev(BattleEvent.EFFECT_RESOLVED, 9.0, 1, {"effect": ReactionResolver.EFFECT, "reaction": "fire_ice"})]
	t.eq(_keys(BarkScript.plan(react, def)), ["reaction"], "a reaction on it: the general line, once")


static func run_memory(t: TestCase) -> void:
	t.begin("423 · memory: the opening changes with the last fight; what beat it is remembered")
	var def := _def([_line("open", "hi"), _line("open_won", "again"), _line("open_lost", "careful"), _line("open_lost:poison", "that poison")])
	var start: Array[BattleEvent] = [_ev(BattleEvent.BATTLE_START, 0.0, -1)]
	t.eq(_texts(BarkScript.plan(start, def)), ["hi"], "first meeting")
	t.eq(_texts(BarkScript.plan(start, def, {}, {"won": true, "by": ""})), ["again"], "it won last time")
	t.eq(_texts(BarkScript.plan(start, def, {}, {"won": false, "by": "poison"})), ["that poison"], "it lost to poison")
	t.eq(_texts(BarkScript.plan(start, def, {}, {"won": false, "by": "fire"})), ["careful"], "lost to something with no line of its own")
	t.eq(_texts(BarkScript.plan(start, _def([_line("open", "hi")]), {}, {"won": true})), ["hi"], "no grudge lines written: the plain opening")
	var events_: Array[BattleEvent] = [_stack(1.0, "poison", 1, 3), _stack(2.0, "bleed", 1, 5),
		_ev(BattleEvent.DAMAGE, 3.0, 1, {"type": "fire", "amount": -40}), _ev(BattleEvent.DAMAGE, 3.0, 0, {"type": "ice", "amount": -90})]
	t.eq(BarkScript.remember(events_, true, _debuffs()), {"won": false, "by": "bleed"}, "player won: the debuff stacked most")
	var with_reaction := events_.duplicate()
	with_reaction.append(_ev(BattleEvent.EFFECT_RESOLVED, 4.0, 1, {"effect": ReactionResolver.EFFECT, "reaction": "fire_poison"}))
	t.eq(BarkScript.remember(with_reaction, true, _debuffs())["by"], "fire_poison", "a reaction comes first")
	var plain: Array[BattleEvent] = [_ev(BattleEvent.DAMAGE, 3.0, 1, {"type": "fire", "amount": -40}), _ev(BattleEvent.DAMAGE, 4.0, 1, {"type": "physical", "amount": -10})]
	t.eq(BarkScript.remember(plain, true)["by"], "fire", "else the damage type that hurt most")
	t.eq(BarkScript.remember(plain, false), {"won": true, "by": ""}, "it won: nothing to hold against the player")
	var m := MetaState.new()
	m.note_bark(&"", {"won": true})
	t.eq(m.bark_memory.size(), 0, "no speaker: nothing kept")
	m.note_bark(&"hunter_1", {"won": false, "by": "poison"})
	t.eq(m.to_dict()["bark_memory"], {"hunter_1": {"won": false, "by": "poison"}}, "goes into the save")


static func run_speaker(t: TestCase) -> void:
	t.begin("423 · who talks: the hunter on a hunter fight, the enemy on a core fight, nobody else; keys")
	t.eq(BarkDef.speaker_of(&"hunter", &"hunter_1", &"raider"), &"hunter_1", "hunter fight")
	t.eq(BarkDef.speaker_of(&"core", &"hunter_1", &"core_guardian"), &"core_guardian", "core fight")
	t.eq(BarkDef.speaker_of(&"battle", &"hunter_1", &"raider"), &"raider", "425: ordinary fight, the enemy")
	t.eq(BarkDef.speaker_of(&"elite", &"", &"raider"), &"raider", "425: elite fight, the enemy")
	t.check(BarkDef.remembers(&"hunter") and BarkDef.remembers(&"core"), "hunters and bosses carry a grudge")
	t.check(not BarkDef.remembers(&"battle") and not BarkDef.remembers(&"elite"), "425: ordinary and elite enemies do not")
	t.eq([BarkDef.mid_lines(&"core"), BarkDef.mid_lines(&"elite"), BarkDef.mid_lines(&"battle")], [5, 3, 2], "425: smaller fights talk less")
	t.check(BarkScript.valid_key(&"status:poison") and BarkScript.valid_key(&"open_lost:fire") and BarkScript.valid_key(&"win"), "keys and narrowed keys")
	t.check(not BarkScript.valid_key(&"win:fast") and not BarkScript.valid_key(&"shout"), "unknown or wrongly narrowed keys are refused")


static func run_content(t: TestCase) -> void:
	t.begin("423 · content: both hunters and three bosses have lines, each with an opening and both endings, in both languages")
	for id in [&"hunter_1", &"hunter_2", &"core_guardian", &"grand_magus", &"great_clock"]:
		var def := BarkDef.get_def(id)
		t.check(def != null, "%s has lines" % id)
		if def == null:
			continue
		for key in [BarkScript.OPEN, BarkScript.WIN, BarkScript.LOSE]:
			t.check(not def.lines_for(key, BarkLine.STRONG).is_empty(), "%s: %s" % [id, key])
		for l in def.lines:
			t.check(BarkScript.valid_key(l.key), "%s: key %s" % [id, l.key])
			t.check(l.text != "" and String(l.texts.get("en", "")) != "", "%s / %s: written in both languages" % [id, l.key])
			t.check(l.text.length() <= 26, "%s / %s: short (%d)" % [id, l.key, l.text.length()])
	t.begin("425 · every human enemy has lines; beasts and constructs have none (the great clock keeps its chimes)")
	for res in ContentPaths.load_resources(ContentPaths.ENEMIES):
		var en := res as EnemyDef
		if en == null:
			continue
		var d := BarkDef.get_def(en.id)
		if en.species == &"human":
			t.check(d != null, "%s speaks" % en.id)
			if d == null:
				continue
			for key in [BarkScript.OPEN, BarkScript.WIN, BarkScript.LOSE]:
				t.check(not d.lines_for(key, BarkLine.STRONG).is_empty(), "%s: %s" % [en.id, key])
			for l in d.lines:
				t.check(BarkScript.valid_key(l.key), "%s: key %s" % [en.id, l.key])
				t.check(l.text != "" and String(l.texts.get("en", "")) != "", "%s / %s: written in both languages" % [en.id, l.key])
				t.check(l.text.length() <= 26, "%s / %s: short (%d)" % [en.id, l.key, l.text.length()])
		else:
			t.check(d == null or en.id == &"great_clock", "%s stays silent" % en.id)
	var ctx := ContentImporter.Context.new()
	var report := ImportReport.new()
	ContentImporter.import_bark({"id": "x", "lines": [{"key": "shout", "text": "a"}, {"key": "win", "when": "tired", "text": "a"}]}, ctx, report)
	t.eq(report.errors.size(), 2, "the importer refuses an unknown key and an unknown hp state")
