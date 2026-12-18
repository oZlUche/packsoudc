## MOD-311 事件交物的预告与实际失去的实例（[Mod311Config] [Mod311Loss] [Mod311Run]）：真实一局（free_mode，出生点旁的事件点，开局皮包 + 短剑 + 小刀）、
## 真实祭坛（献上棋盘上最值钱的一件 / 用小刀撬石缝）与临时交物选项，原 LoseItem.preview / _choose / apply、EventContext.takeable、ItemPick、NodeEvents.option_params / choose。
## 对照同名不同 UID、同价、锁定、独一、含包开关（非空的包被拒）、两处混选、数量不足；随机不预告具体物品，确定项核首件；
## 逐件核去向、items_lost、下一随机值，读回不再扣物。
extends RefCounted

const Pools := preload("res://tests/run/test_event_reward_pools.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules"])


static func _lose(pick: LoseItem.Pick, where: LoseItem.Where, count: int = 1, item: StringName = &"", bags := false) -> LoseItem:
	var l := LoseItem.new()
	l.pick = pick
	l.where = where
	l.count = count
	l.item = item
	l.include_bags = bags
	return l


static func _def(id: StringName, outcomes: Array, label: String = "交") -> EventDef:
	var def := EventDef.new()
	def.id = id
	def.title = String(id)
	var a := EventOption.new()
	a.label = label
	var arr: Array[EventOutcome] = []
	for o in outcomes:
		arr.append(o)
	a.outcomes = arr
	def.options = [a] as Array[EventOption]
	return def


## 站上事件点之后再往地上放（地上一移动就清）
static func _at(c: TestSupport.Content, def: EventDef, ground: Array = [], seed_from: int = 1) -> Dictionary:
	var f := Pools._run_with(c, def, seed_from)
	if f.is_empty():
		return {}
	var s: RunState = f["run"]
	s.step_to(int(f["next"]))
	var put: Array = []
	for id in ground:
		var inst := ItemInstance.create(c.items.get_def(StringName(id)), 0)
		s.storage.admit(inst)
		put.append(inst)
	return {"run": s, "node": s.map.get_node(int(f["next"])), "ground": put}


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：选上、无差（%s）" % [what, str(r.get("diff", r.get("why")))])


static func _row(lk: Dictionary, uid: int) -> Dictionary:
	for r in lk["losses"][0]["rows"]:
		if int(r["uid"]) == uid:
			return r
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-311 · 开关：缺省开，关 / 非布尔只停明细（直接原 choose），存读")
	t.eq(Mod311Config.from({}).why(), "", "缺省开")
	t.eq(Mod311Config.from({"event.loss_detail": false}).why(), "off", "关")
	t.eq(Mod311Config.from({"event.loss_detail": []}).why(), "invalid", "非布尔")
	t.eq(Mod311Run.restore(Mod311Run.save(Mod311Config.from({"event.loss_detail": false}))).why(), "off", "存读")
	var c := _content()
	var def := _def(&"t311_most", [_lose(LoseItem.Pick.MOST_VALUABLE, LoseItem.Where.BOARD)])
	var a := _at(c, def)
	var b := _at(c, def)
	if a.is_empty() or b.is_empty():
		t.check(false, "开局")
		return
	var sa: RunState = a["run"]
	var sb: RunState = b["run"]
	var n0 := sa.board.item_count()
	t.eq(String(Mod311Loss.choose(sa.events, 0, "", Mod311Config.from({"event.loss_detail": false}))["why"]), "off", "关：原 choose")
	Mod311Loss.choose(sb.events, 0, "", Mod311Config.from({"event.loss_detail": 2}))
	t.eq([sa.board.item_count(), sb.board.item_count()], [n0 - 1, n0 - 1], "关与非布尔照原拿走一件")


static func run_altar(t: TestCase) -> void:
	t.begin("MOD-311 · 真实祭坛：献上棋盘上最值钱的一件 —— 预告首件 = 实拿，{lose_name} 写它；用小刀撬：指定品取第一件（棋盘在地上前）")
	var c := _content()
	var altar: EventDef = c.events.get(&"event_altar", null)
	t.check(altar != null, "装回祭坛")
	if altar == null:
		return
	var at := _at(c, altar)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var lk := Mod311Loss.look(s.events, 0)
	var p: Dictionary = lk["losses"][0]
	t.eq([String(p["pick"]), String(p["where"])], ["most", "board"], "最值钱、棋盘")
	t.check(bool(lk["preview_match"]) and int(lk["first_uid"]) >= 0, "预告首件 = 实拿首件（%d）" % int(lk["first_uid"]))
	t.eq(String(lk["hint"]), "item", "确定挑法：明细说具体那件")
	var first: Dictionary = p["rounds"][0]
	t.eq(String(lk["lose_name"]), TextTemplate.render("{item:%s}" % String(first["id"]), {"_items": c.items}), "{lose_name} 写的就是它")
	var best := -1
	for row in p["rows"]:
		if String(row["why"]) == "":
			best = maxi(best, int(row["value"]))
		elif String(row["why"]) == "bag":
			t.check(c.items.get_def(StringName(String(row["id"]))).is_bag, "不含包：包被刷掉")
	t.eq(int(first["value"]), best, "拿的是候选里最值钱的")
	var r := Mod311Loss.choose(s.events, 0, String(lk["stamp"]))
	_ok(t, r, "献上")
	t.eq(r["gone"], [int(lk["first_uid"])], "实际只少了那一件")
	t.eq(r["items_lost"], p["names"], "items_lost 记了名字")
	# 小刀：地上再放一把，棋盘那把先拿
	var at2 := _at(c, altar, ["knife"])
	if at2.is_empty():
		return
	var s2: RunState = at2["run"]
	var lk2 := Mod311Loss.look(s2.events, 1)
	var k1: Dictionary = lk2["losses"][0]["rounds"][0]
	t.eq([String(k1["id"]), String(k1["where"])], ["knife", "board"], "两把小刀：棋盘那把先拿")
	t.check(int(k1["uid"]) != (at2["ground"][0] as ItemInstance).uid, "同名不同 UID：不是地上那把")
	var r2 := Mod311Loss.choose(s2.events, 1, String(lk2["stamp"]))
	t.eq([bool(r2["ok"]), r2["gone"]], [true, [int(k1["uid"])]], "只少了棋盘那把")
	t.check(s2.storage.items().has(at2["ground"][0]), "地上那把还在")


static func run_ties_locks(t: TestCase) -> void:
	t.begin("MOD-311 · 同价并列取先列的；锁定、独一不拿；锁上后预告换人、指纹变、旧指纹拒")
	var c := _content()
	var def := _def(&"t311_tie", [_lose(LoseItem.Pick.MOST_VALUABLE, LoseItem.Where.STORAGE)], "交{lose_name}")
	var at := _at(c, def, ["salve", "salve", "bengshan"])
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var g: Array = at["ground"]
	var lk := Mod311Loss.look(s.events, 0)
	t.eq(String(_row(lk, (g[2] as ItemInstance).uid).get("why", "")), "unique", "独一：unique")
	t.eq(int(lk["first_uid"]), (g[0] as ItemInstance).uid, "两瓶同价：先列的那瓶")
	(g[0] as ItemInstance).set_locked(true)
	var lk2 := Mod311Loss.look(s.events, 0)
	t.eq(String(_row(lk2, (g[0] as ItemInstance).uid).get("why", "")), "locked", "锁了：locked")
	t.eq([int(lk2["first_uid"]), int(lk2["preview_uid"])], [(g[1] as ItemInstance).uid, (g[1] as ItemInstance).uid], "预告换成另一瓶")
	t.check(String(lk2["stamp"]) != String(lk["stamp"]), "指纹变了")
	t.eq(String(Mod311Loss.choose(s.events, 0, String(lk["stamp"]))["why"]), "stale", "旧指纹拒")
	var r := Mod311Loss.choose(s.events, 0, String(lk2["stamp"]))
	_ok(t, r, "交另一瓶")
	t.eq(r["gone"], [(g[1] as ItemInstance).uid], "拿走另一瓶，锁着的与独一的都在")


static func run_bags(t: TestCase) -> void:
	t.begin("MOD-311 · 含包开关：不含包时包不进候选；含包时棋盘上非空的包会被 remove 拒 —— 这一轮白过、什么也没失去，明细先说 refused")
	var c := _content()
	var def := _def(&"t311_bag", [_lose(LoseItem.Pick.BY_ID, LoseItem.Where.BOARD, 1, &"bag_leather", true)])
	var at := _at(c, def)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var lk := Mod311Loss.look(s.events, 0)
	var r0: Dictionary = lk["losses"][0]["rounds"][0]
	var bag_uid := int(r0["uid"])
	var full := not s.board.contents_of(bag_uid).is_empty()
	t.check(full, "开局的皮包里有东西")
	t.eq(String(r0["why"]), "refused" if full else "", "明细：非空的包 refused")
	var n0 := s.board.item_count()
	var r := Mod311Loss.choose(s.events, 0, String(lk["stamp"]))
	_ok(t, r, "交包")
	t.eq([r["gone"], r["items_lost"], s.board.item_count()], [[], [], n0], "原 remove 拒：什么也没失去、没记")
	var def2 := _def(&"t311_nobag", [_lose(LoseItem.Pick.BY_ID, LoseItem.Where.BOARD, 1, &"bag_leather", false)])
	var at2 := _at(c, def2)
	if not at2.is_empty():
		var lk2 := Mod311Loss.look((at2["run"] as RunState).events, 0)
		t.eq(String(lk2["losses"][0]["rounds"][0]["why"]), "none", "不含包：指定的包也不进候选")
		t.eq(String(lk2["hint"]), "none", "挑不到：明细说 none")
		t.check(not (lk2["losses"][0]["rows"] as Array).filter(func(x: Dictionary) -> bool: return String(x["id"]) == "bag_leather" and String(x["why"]) == "bag").is_empty(), "逐件：bag")


static func run_mixed_short(t: TestCase) -> void:
	t.begin("MOD-311 · 两处混选（最不值钱 ×3，棋盘 + 地上）：每轮重新挑、从各自的容器移除；数量不足：拿完就停，余量 = 差几件")
	var c := _content()
	var def := _def(&"t311_mix", [_lose(LoseItem.Pick.LEAST_VALUABLE, LoseItem.Where.BOTH, 3)])
	var at := _at(c, def, ["salve", "dried_herbs"])
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	var lk := Mod311Loss.look(s.events, 0)
	var rounds: Array = lk["losses"][0]["rounds"]
	t.eq(rounds.size(), 3, "三轮")
	var last := -1
	for rd in rounds:
		t.check(int(rd["value"]) >= last, "每轮挑剩下最便宜的（%d）" % int(rd["value"]))
		last = int(rd["value"])
	var wheres := {}
	for rd in rounds:
		wheres[String(rd["where"])] = true
	var r := Mod311Loss.choose(s.events, 0, String(lk["stamp"]))
	_ok(t, r, "混选")
	t.eq((r["gone"] as Array).size(), 3, "少了三件")
	t.check(wheres.size() >= 1, "去向：%s" % str(wheres.keys()))
	var def2 := _def(&"t311_short", [_lose(LoseItem.Pick.BY_ID, LoseItem.Where.STORAGE, 5, &"salve")])
	var at2 := _at(c, def2, ["salve", "salve"])
	if not at2.is_empty():
		var s2: RunState = at2["run"]
		var lk2 := Mod311Loss.look(s2.events, 0)
		t.eq([(lk2["losses"][0]["lost"] as Array).size(), int(lk2["losses"][0]["short"])], [2, 3], "要 5 有 2：拿 2、差 3")
		var r2 := Mod311Loss.choose(s2.events, 0, String(lk2["stamp"]))
		_ok(t, r2, "数量不足")
		t.eq([s2.storage.item_count(), (r2["items_lost"] as Array).size()], [0, 2], "地上没了、记两件")


static func run_random(t: TestCase) -> void:
	t.begin("MOD-311 · 随机 ×2：不预告具体物品（preview 空，{lose_name} 写「没有能拿走的」—— 记为发现）；副本随机数复演 = 实拿，下一随机值同；重看不动随机数")
	var c := _content()
	var def := _def(&"t311_rand", [_lose(LoseItem.Pick.RANDOM, LoseItem.Where.BOTH, 2)], "随手拿走{lose_name}")
	var hits := 0
	for seed_from in range(1, 30, 4):
		var at := _at(c, def, ["salve", "dried_herbs", "salve"], seed_from)
		if at.is_empty():
			continue
		var s: RunState = at["run"]
		var lk := Mod311Loss.look(s.events, 0)
		var lk2 := Mod311Loss.look(s.events, 0)
		t.eq([lk["losses"][0]["lost"], int(lk["next_rand"])], [lk2["losses"][0]["lost"], int(lk2["next_rand"])], "重看同")
		t.eq(int(lk["preview_uid"]), -1, "随机不预告")
		t.check(bool(lk["says_none"]), "{lose_name} 写了「没有能拿走的」，其实有候选")
		t.eq(String(lk["hint"]), "random", "明细说随机（不从无预告推断无可交物）")
		var r := Mod311Loss.choose(s.events, 0, String(lk["stamp"]))
		_ok(t, r, "随机")
		hits += 1
	t.check(hits >= 5, "样本 %d 局" % hits)
	# 同一局看过与没看过：拿走的一样
	var p := _at(c, def, ["salve", "dried_herbs", "salve"], 5)
	var q := _at(c, def, ["salve", "dried_herbs", "salve"], 5)
	if not p.is_empty() and not q.is_empty():
		Mod311Loss.look((p["run"] as RunState).events, 0)
		var bp := Mod311Loss._uids((p["run"] as RunState).events)
		var bq := Mod311Loss._uids((q["run"] as RunState).events)
		(p["run"] as RunState).events.choose(0)
		(q["run"] as RunState).events.choose(0)
		var gp := bp.keys().filter(func(u: Variant) -> bool: return not Mod311Loss._uids((p["run"] as RunState).events).has(u)).size()
		var gq := bq.keys().filter(func(u: Variant) -> bool: return not Mod311Loss._uids((q["run"] as RunState).events).has(u)).size()
		t.eq(gp, gq, "看过再选 = 不看直接选（件数）")


static func run_locked_reload(t: TestCase) -> void:
	t.begin("MOD-311 · 禁选（要可交的小刀、小刀锁了）：拒、一件不少；交完存读：拿走的不回来、事件不再挂、不能再扣")
	var c := _content()
	var altar: EventDef = c.events.get(&"event_altar", null)
	if altar == null:
		return
	var at := _at(c, altar)
	if at.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = at["run"]
	for inst in s.board.items():
		if (inst as ItemInstance).def.id == &"knife":
			(inst as ItemInstance).set_locked(true)
	var lk := Mod311Loss.look(s.events, 1)
	t.check(String(lk["locked"]) != "", "小刀锁了：选项灰（%s）" % String(lk["locked"]))
	var n0 := s.board.item_count()
	var r := Mod311Loss.choose(s.events, 1)
	t.eq([bool(r["ok"]), String(r["why"]), r["gone"], s.board.item_count()], [false, "locked", [], n0], "禁选：拒、一件不少")
	var r2 := Mod311Loss.choose(s.events, 0)
	_ok(t, r2, "献上最值钱的")
	var lost: int = r2["gone"][0]
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	t.check(not Mod311Loss._uids(back.events).has(lost), "读回：拿走的那件不在")
	t.check(back.events.pending.is_empty(), "读回：事件不再挂起")
	t.eq(back.events.choose(0), false, "读回：不能再选、不再扣")
	t.eq(back.board.item_count(), s.board.item_count(), "读回：棋盘件数同")
