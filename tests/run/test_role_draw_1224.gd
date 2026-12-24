## 作者 12-24：角色专属牌和神的牌一样随机抽。开局那次的质变牌全摆出来任选；之后每次一共三张，专属牌至少一张、奉神时神的牌至少一张；后面的质变位随机三张
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const TIMES := 60


static func _start(who: StringName, god: StringName) -> RunState:
	var c := TestSupport.load_content("free_mode")
	var chars := GameFlow.load_characters().filter(func(d: CharacterDef) -> bool: return d.id == who)
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], RunBuffs.load_all(), [] as Array[StringName], chars[0])
	run.faith_defs = FaithDef.load_all()
	run.selected_faith = god
	run.pick_spawn(run.map.entry_ids[0])
	return run


static func run_draw(t: TestCase) -> void:
	t.begin("专属牌随机三选一：每次一共三张，专属、信仰各保底一张，专属牌轮着出；换一张也照这个来")
	for who: StringName in [&"marcus", &"brutus", &"gardener", &"collector"]:
		for god: StringName in [&"", &"sun"]:
			var run := _start(who, god)
			var lv := LevelModule.of(run)
			var r := lv.rules()
			S.skip_opening_pick(null, run)
			lv.gain(r.cost_at(1) + 0.1, &"test")
			var mine := func(c: Variant) -> bool: return r.card(StringName(c)).has("character")
			var godly := func(c: Variant) -> bool: return r.god_of(StringName(c)) != &""
			var bad := 0
			var seen := {}
			var others := 0
			for i in TIMES:
				lv.draws = i
				lv.offer_ids.clear()
				var ids := lv.offer()
				if ids.size() != r.choices or not ids.any(mine) or god != &"" and not ids.any(godly):
					bad += 1
				for cid in ids:
					if mine.call(cid):
						seen[cid] = true
					elif not godly.call(cid):
						others += 1
			var tag := "%s / %s" % [who, god if god != &"" else &"无信者"]
			t.eq(bad, 0, "%s：%d 次都是三张，保底都在" % [tag, TIMES])
			t.check(seen.size() >= 3 and others > 0, "%s：出过 %d 种专属牌，通用牌也照出（%d 张）" % [tag, seen.size(), others])
			run.dispose()


static func run_quals(t: TestCase) -> void:
	t.begin("角色质变牌：开局全摆，6 级起随机三张")
	var run := _start(&"marcus", &"")
	var lv := LevelModule.of(run)
	var r := lv.rules()
	var all := r.card_ids().filter(func(c: StringName) -> bool: return r.is_qual(c) and lv.eligible(c))
	t.eq([lv.offer().size(), lv.offer().size() > r.choices], [all.size(), true], "开局：能出的全在")
	t.check(lv.opening_spread(), "开局那一次")
	lv.pick(0)
	lv.gain(float(r.total_for(6)), &"test")
	while lv.pending() > 0 and not bool(lv.current_pick()["qual"]):
		lv.offer()
		lv.pick(0)
	var kinds := {}
	for i in 20:
		lv.draws = 1000 + i
		lv.offer_ids.clear()
		var ids := lv.offer()
		if ids.size() != r.choices or not ids.all(func(c: StringName) -> bool: return r.is_qual(c)):
			t.check(false, "6 级：三张质变牌 %s" % [ids])
		for cid in ids:
			kinds[cid] = true
	t.check(not lv.opening_spread() and kinds.size() > r.choices, "6 级：每次随机三张（20 次出过 %d 种）" % kinds.size())
	run.dispose()
