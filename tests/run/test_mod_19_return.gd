## MOD-19 拾荒返程五个开关（[Mod19Config] [Mod19Return] [Mod19Carry] [Mod19Run]），全部在 L2-08 原演练（真服务）上跑：
## 默认全开与直接调原演练逐字一致；发现关 = 照常走、不掷骰、不扣时、不造批次、到访照记、不补抽；预备关不收一步、旧意图收起；
## 再试关不困住行走；发现关时已生成的待选可保留一次、不新开交换；减重、返程盾各自只去这一来源；存读两轮、拿放按原编号不复制。
extends RefCounted

const T := preload("res://tests/run/test_p07_scavenger_return.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")


static func _walk(p: P, ids: Array, cfg: Mod19Config, opts: Dictionary = {}) -> Array:
	var out: Array = []
	for id in ids:
		out.append(Mod19Return.step_to(p, int(id), cfg, opts))
	return out


static func _judges(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return String(r["judge"]))


## 把 [param at] 地上本批找到的东西全捡进包
static func _pick_all(p: P, at: int) -> int:
	var n := 0
	for inst in p.ground_of(at).items():
		if Mod19Carry.pick(p, (inst as ItemInstance).uid) == P.X_OK:
			n += 1
	return n


static func run_config(t: TestCase) -> void:
	t.begin("MOD-19 · 配置：未设置 = 原版全开；写 false 关；坏值只停本项（原版开、记 invalid）；服务不在 = absent；资格还要持牌，开着不补牌")
	t.check(Mod19Keys.present(), "L2-08：回头捡演练在")
	var c := Mod19Config.from({})
	t.eq(Mod19Keys.ORDER.map(func(k: StringName) -> bool: return c.on(k)), [true, true, true, true, true], "默认全开")
	c = Mod19Config.from({"return.pocket": false, "return.again": 3, "zz": 1})
	t.eq([c.on(Mod19Keys.POCKET), c.reasons[Mod19Keys.POCKET], c.on(Mod19Keys.AGAIN), c.sources[Mod19Keys.AGAIN], c.unknown], [false, "disabled", true, "invalid", {"zz": 1}], "关预备；再试坏值仍开；未知键留")
	t.eq([Mod19Config.from({}, false).on(Mod19Keys.JUDGE), Mod19Config.from({}, false).reasons[Mod19Keys.JUDGE]], [false, "absent"], "服务不在：全关 absent")
	var p := P.open(M.LOOP, [K.S4], {"seed": 1})
	var on := Mod19Config.from({})
	t.eq([on.allowed(p, Mod19Keys.POCKET), on.allowed(p, Mod19Keys.AGAIN), on.allowed(p, Mod19Keys.JUDGE)],
		[{"enabled": true, "reason": ""}, {"enabled": false, "reason": "not_held"}, {"enabled": true, "reason": ""}], "持 07S4：预备可用；没 07S2：再试 not_held（开着不补牌）；发现不看牌")
	var back := Mod19Config.from_dict(JSON.parse_string(JSON.stringify(Mod19Config.without([Mod19Keys.LIGHT]).to_dict())))
	t.eq([back.on(Mod19Keys.LIGHT), back.on(Mod19Keys.SHIELD)], [false, true], "JSON 来回原样")


static func run_default_parity(t: TestCase) -> void:
	t.begin("MOD-19 · 默认全开：经开关层走的每一步、连走、再试、遭遇，与直接调原演练逐字一致")
	var s := T.seed_where({4: false, 1: true}, func(x: int) -> bool: return T.again_roll(x, 4) < R.AGAIN_CHANCE)
	var cards := [K.S2, K.S4, K.P2, K.P3, K.P4]
	var a := P.open(M.LOOP, cards, {"seed": s})
	var b := P.open(M.LOOP, cards, {"seed": s})
	var cfg := Mod19Config.from({})
	T.walk(a, [1, 4, 0])
	_walk(b, [1, 4, 0], cfg)
	a.step_to(4, {"pocket": true})
	Mod19Return.step_to(b, 4, cfg, {"pocket": true})
	if String(a.pending().get("kind", "")) == "again":
		a.again()
		Mod19Return.again(b, cfg)
	a.walk_to(8)
	Mod19Return.walk_to(b, 8, cfg)
	a.walk_on()
	Mod19Return.walk_on(b, cfg)
	t.eq(JSON.stringify(b.to_dict()), JSON.stringify(a.to_dict()), "逐字一致（种子 %d）" % s)
	t.eq([Mod19Carry.move_weight(b, cfg), Mod19Carry.shield(b, cfg)], [a.move_weight(), a.shield_now()], "负重、开场盾 = 原演练")


static func run_judge_off(t: TestCase) -> void:
	t.begin("MOD-19 A1 · 发现关：照常走路，过中间点不掷骰、不额外扣时、不造批次；到访、战斗、回访照记；已完成的判定不补抽")
	var s := T.seed_where({4: true, 1: false})
	var off := Mod19Config.without([Mod19Keys.JUDGE])
	var on := Mod19Config.from({})
	var p := P.open(M.LOOP, [K.P4, K.S4], {"seed": s})
	var raw := P.open(M.LOOP, [K.P4, K.S4], {"seed": s})
	t.eq(String(Mod19Return.look(p, 1, off)["judge"]), R.J_FIRST, "首访照原规则：first")
	_walk(p, [1, 4, 0], off)
	T.walk(raw, [1, 4, 0])
	t.eq(String(Mod19Return.look(p, 4, off)["judge"]), Mod19Return.OFF, "回 4 号本要判：写 off")
	var t0 := p.clock()
	var r := Mod19Return.step_to(p, 4, off, {"pocket": true})
	t.eq([String(r["judge"]), p.clock() - t0, p.hits(), p.judged_of(4), (p.record["batches"] as Array).size()], [Mod19Return.OFF, 1, 0, {}, 0],
		"发现关回 4 号（原本必中）：一步一时间（备着的口袋不付），没判、没成功、没批次")
	t.eq(bool(p.record["pocket"]), true, "口袋按原规则先备着（没碰上判定）")
	t.check(p.travel().arrivals.has(4) and (p.record["p4"]["1"] as Array).has(4), "到访照记；07P4 回访点照记")
	var last: Dictionary = (p.record["log"] as Array).filter(func(l: Dictionary) -> bool: return String(l.get("act", "")) == "pass").back()
	t.eq([int(last["id"]), String(last["why"])], [4, Mod19Return.OFF], "记录里那一行写 off（不写满额）")
	t.eq(p.record["hits"], {}, "临时记满的成功次数原样放回（本来没有这一章的键）")
	_walk(p, [5, 9, 8, 4, 1], off)
	t.eq([p.hits(), (p.record["batches"] as Array).size(), (p.record["trace"] as Dictionary).size()], [0, 0, 0], "一路关着：一件没造")
	T.walk(raw, [1, 4])
	var j := P.open(M.LOOP, [], {"seed": T.seed_where({4: false})})
	_walk(j, [4, 0, 4], on)
	t.eq(String(j.judged_of(4)["result"]), "miss", "开着判过 4 号（落空）")
	_walk(j, [0], off)
	_walk(j, [4], on)
	t.eq([String(j.judged_of(4)["result"]), j.record["judged"].size()], ["miss", 1], "关了再开回 4 号：已判，不补抽")
	var full := P.open(M.LOOP, [K.S4], {"seed": T.seed_where({4: true, 1: true, 5: true})})
	_walk(full, [1, 4, 5, 4, 1, 0, 4, 5], Mod19Config.without([Mod19Keys.POCKET]))
	t.eq([full.hits(), full.arm_pocket(true)], [3, P.X_FULL], "只关预备：基础判定与每章三次上限照旧")


static func run_pocket_off(t: TestCase) -> void:
	t.begin("MOD-19 A1 · 预备关：不收额外一步，按 35% 判；带着旧意图先收起；预备键拒绝")
	var s := T.seed_where({4: false}, func(x: int) -> bool: return T.first(x, 4) < R.POCKET_CHANCE)
	var off := Mod19Config.without([Mod19Keys.POCKET])
	var p := P.open(M.LOOP, [K.S4], {"seed": s})
	_walk(p, [4, 0], off)
	var t0 := p.clock()
	var r := Mod19Return.step_to(p, 4, off, {"pocket": true})
	t.eq([String(r["judge"]), p.clock() - t0, String(p.judged_of(4)["result"]), bool(p.judged_of(4)["pocket"]), String(r["pocket_why"])], [R.J_OK, 1, "miss", false, "disabled"],
		"同种子开着会 50% 命中；关着一步一时间、按 35%% 落空")
	var q := P.open(M.LOOP, [K.S4], {"seed": s})
	T.walk(q, [4, 0])
	q.arm_pocket(true)     # 构造：关之前已经备好口袋（旧意图）
	var t1 := q.clock()
	var r2 := Mod19Return.step_to(q, 4, off)
	t.eq([q.clock() - t1, bool(q.judged_of(4)["pocket"]), String(r2["before_pocket"])], [1, false, "disarmed"], "旧意图：先收起，不收时间")
	t.eq(Mod19Return.arm_pocket(q, true, off), Mod19Return.X_DISABLED, "预备键：拒绝")


static func run_again_off(t: TestCase) -> void:
	t.begin("MOD-19 A1 · 再试关：失手不留等待、照常走；再试键拒绝、放弃可用；旧档等着再试的走前放弃；遭遇后轮到再试也当场放弃")
	var s := T.seed_where({4: false}, func(x: int) -> bool: return T.again_roll(x, 4) < R.AGAIN_CHANCE)
	var off := Mod19Config.without([Mod19Keys.AGAIN])
	var p := P.open(M.LOOP, [K.S2], {"seed": s})
	_walk(p, [4, 0], off)
	var r := Mod19Return.step_to(p, 4, off)
	t.eq([bool(r["pending"]), String(r["again"]), String(p.judged_of(4)["result"]), String(Mod19Return.step_to(p, 0, off)["why"])], [false, "passed", "miss", ""],
		"失手：当场放弃（不付时间）、记落空，接着能走")
	var old := P.open(M.LOOP, [K.S2], {"seed": s})
	T.walk(old, [4, 0, 4])
	t.eq(String(old.pending().get("kind", "")), "again", "开着时失手，正等再试（旧档）")
	t.eq(String(Mod19Return.again(old, off)["why"]), Mod19Return.X_DISABLED, "关了：再试键拒绝")
	var o2 := P.restore(JSON.parse_string(JSON.stringify(old.to_dict())))
	var w := Mod19Return.step_to(o2, 0, off)
	t.eq([String(w["why"]), String(w["before_again"]), o2.here(), o2.hits()], ["", "passed", 0, 0], "读回后关着走：先放弃再走，不困住，也不补判")
	t.eq(String(Mod19Return.pass_again(old)["why"]), "", "放弃键照常")
	var e := P.open(M.LOOP, [K.S2], {"seed": s})
	_walk(e, [4, 0], off)
	e.set_encounter(4)
	Mod19Return.step_to(e, 4, off)
	var end := Mod19Return.end_encounter(e, off)
	t.eq([String(end["why"]), e.pending(), String(e.judged_of(4)["result"])], ["", {}, "miss"], "遭遇中失手：遭遇结束轮到再试，当场放弃")


static func run_batch_keep(t: TestCase) -> void:
	t.begin("MOD-19 A1 · 发现关时已生成的待选：按原批保留一次可以；不能新开交换 / 拆件；之后不再造批")
	var s := T.seed_where({4: true}, func(x: int) -> bool:
		var q := P.open(M.LOOP, [K.S1], {"seed": x})
		T.walk(q, [4, 0, 4])
		return String(q.pending().get("kind", "")) == "batch")
	var p := P.open(M.LOOP, [K.S1], {"seed": s})
	T.walk(p, [4, 0, 4])
	t.eq(String(p.pending().get("kind", "")), "batch", "开着命中：等选（种子 %d）" % s)
	var off := Mod19Config.without([Mod19Keys.JUDGE])
	var uids: Array = (p.batch(0)["uids"] as Array).duplicate()
	t.eq(String(Mod19Return.swap_batch(p, off)["why"]), Mod19Return.X_DISABLED, "关了：不能新开交换")
	t.eq(String(Mod19Return.split_item(p, int(uids[0]), off)["why"]), Mod19Return.X_DISABLED, "关了：不能拆件")
	var k := Mod19Return.keep_batch(p)
	var on_ground: Array = p.ground_of(4).items().map(func(i: ItemInstance) -> int: return i.uid)
	t.eq([String(k["why"]), on_ground, String(p.batch(0)["choice"])], ["", uids, "kept"], "保留原批：同一批同编号落地")
	t.eq(String(Mod19Return.keep_batch(p)["why"]), P.X_NO_PENDING, "保留只一次")


static func run_combos(t: TestCase) -> void:
	t.begin("MOD-19 A1/A2 · 同种子四种关法：路径、时间、成功、物品去向、负重、开场盾前后表；关的只是那一个来源")
	var s := T.seed_where({4: true, 1: true})
	var cards := [K.P3, K.P4]
	var rows := {}
	for row in [["all", []], ["judge", [Mod19Keys.JUDGE]], ["light", [Mod19Keys.LIGHT]], ["shield", [Mod19Keys.SHIELD]],
			["none", [Mod19Keys.JUDGE, Mod19Keys.POCKET, Mod19Keys.AGAIN, Mod19Keys.LIGHT, Mod19Keys.SHIELD]]]:
		var cfg := Mod19Config.without(row[1])
		var p := P.open(M.LOOP, cards, {"seed": s})
		_walk(p, [1, 4, 0, 4], cfg)
		var got := _pick_all(p, 4)
		_walk(p, [1], cfg)
		got += _pick_all(p, 1)
		_walk(p, [2], cfg)
		rows[row[0]] = {"at": p.here(), "time": p.clock(), "hits": p.hits(), "carried": got, "weight": Mod19Carry.move_weight(p, cfg),
			"raw": Mod19Carry.move_weight(p, Mod19Config.without([Mod19Keys.LIGHT])), "shield": Mod19Carry.shield(p, cfg), "points": Mod19Carry.points(p),
			"fight": int((p.record["battles"] as Array).back()["shield"]) if not (p.record["battles"] as Array).is_empty() else -1}
	var a: Dictionary = rows["all"]
	t.check(int(a["hits"]) == 2 and int(a["carried"]) > 0, "全开：4、1 号两次成功，捡了 %d 件（种子 %d）" % [int(a["carried"]), s])
	t.eq([a["weight"], a["shield"], a["points"]], [int(a["raw"]) - mini(int(a["carried"]), 4), 4, 2], "全开：自找物减重、两点回访盾 4")
	for k in ["judge", "light", "shield", "none"]:
		t.eq([rows[k]["at"], rows[k]["time"], rows[k]["points"]], [a["at"], a["time"], a["points"]], "%s 关：路径、时间、回访点数与全开一样" % k)
	t.eq([rows.judge.hits, rows.judge.carried, rows.judge.shield], [0, 0, 4], "只关发现：没找东西；回访盾照旧 4")
	t.eq([rows.light.hits, rows.light.weight, rows.light.shield], [2, rows.light.raw, 4], "只关减重：负重 = 原重量；其余照旧")
	t.eq([rows.shield.hits, rows.shield.weight, rows.shield.shield], [2, a.weight, 0], "只关盾：开场盾 0；减重照旧")
	t.eq([rows.none.hits, rows.none.carried, rows.none.shield], [0, 0, 0], "全关：不找、盾 0（走路照常）")


static func run_save_pick(t: TestCase) -> void:
	t.begin("MOD-19 A2 · 存读两轮：开关快照与演练一起；地上 / 包里按原编号拿放，拿起放回、遭遇后再走、跨章都不复制；旧档没有快照 = 原版")
	var s := T.seed_where({4: true})
	var off := Mod19Config.without([Mod19Keys.LIGHT, Mod19Keys.SHIELD])
	var p := P.open(M.LOOP, [K.P3, K.P4], {"seed": s})
	_walk(p, [4, 0, 4], Mod19Config.from({}))
	var uids: Array = p.ground_of(4).items().map(func(i: ItemInstance) -> int: return i.uid)
	t.check(not uids.is_empty(), "4 号地上有本批 %d 件" % uids.size())
	var cur := p
	var cfg := off
	for i in 2:
		var got := Mod19Run.restore(JSON.parse_string(JSON.stringify(Mod19Run.save(cur, cfg))))
		cur = got[0]
		cfg = got[1]
		t.eq([cfg.on(Mod19Keys.LIGHT), cfg.on(Mod19Keys.SHIELD), cfg.on(Mod19Keys.JUDGE)], [false, false, true], "第 %d 轮：开关快照原样" % (i + 1))
	var u := int(uids[0])
	t.eq([Mod19Carry.pick(cur, u), Mod19Carry.put(cur, u), Mod19Carry.pick(cur, u)], ["", "", ""], "按原编号拿起、放回、再拿起")
	t.eq([cur.bag.item_count(), cur.ground_of(4).item_count() + cur.bag.item_count(), (cur.record["trace"] as Dictionary).size()], [1, uids.size(), uids.size()], "包里一件，总数不变，没有新编号")
	t.eq([Mod19Carry.move_weight(cur, cfg), Mod19Carry.shield(cur, cfg)], [ItemWeight.of(cur.bag.get_item(u).def), 0], "关着读回：负重原值、盾 0")
	cur.set_encounter(0)
	Mod19Return.step_to(cur, 0, cfg)
	Mod19Return.end_encounter(cur, cfg)
	Mod19Return.step_to(cur, 4, cfg)
	t.eq((cur.record["trace"] as Dictionary).size(), uids.size(), "遭遇后再走：不复制")
	cur.next_chapter()
	t.eq([cur.bag.has_item(u), (cur.record["trace"] as Dictionary).size(), Mod19Carry.shield(cur, Mod19Config.from({}))], [true, uids.size(), 0], "跨章：包里那件跟着走，不复制；新章盾从 0 算")
	var legacy := p.to_dict()
	var lg := Mod19Run.restore(JSON.parse_string(JSON.stringify(legacy)))
	t.eq([(lg[1] as Mod19Config).on(Mod19Keys.LIGHT), (lg[1] as Mod19Config).sources[Mod19Keys.LIGHT]], [true, "missing"], "旧档没有快照：原版开、missing")
