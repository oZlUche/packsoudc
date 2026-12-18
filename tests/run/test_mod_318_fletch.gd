## MOD-318 休息点削箭：逐捆补充与次数（[Mod318Config] [Mod318Fletch] [Mod318Run]）：真实一局（free_mode，出生点旁的休息点、
## 真实 rest_default 削箭一项）与直接调原 RefillAmmo.apply。对照两捆不同余量、只缺 1 支、满捆、非箭、地上没满的箭；
## 全满正式禁选 vs 直接调用、上下限写反、没棋盘、下一随机值、存读后余量与 used_fletch 不再补。
extends RefCounted

const EC := preload("res://tests/run/test_event_constructs.gd")


static func _content() -> TestSupport.Content:
	return EC._content()


static func _idx(def: EventDef) -> int:
	for i in def.options.size():
		for o in (def.options[i] as EventOption).outcomes:
			if o is RefillAmmo:
				return i
	return -1


static func _bundle(c: ItemContainer, items: ItemDatabase, id: StringName, left: int) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(id), 0)
	if left >= 0:
		inst.state[WearProfile.CHARGES_KEY] = left
	if c is GridInventory:
		(c as GridInventory).try_add(inst, true)
	else:
		c.admit(inst)
	return inst


## 到出生点旁的休息点：{run, node, idx}
static func _at_rest(c: TestSupport.Content) -> Dictionary:
	var rest: EventDef = c.events.get(&"rest_default", null)
	if rest == null:
		return {}
	var fr := EC._run_with(c, {}, &"rest_default", &"rest")
	if fr.is_empty():
		return {}
	var s: RunState = fr["run"]
	s.step_to(int(fr["next"]))
	return {"run": s, "node": s.map.get_node(int(fr["next"])), "idx": _idx(rest)}


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：无差（%s）" % [what, str(r.get("diff", r.get("why")))])


static func run_config(t: TestCase) -> void:
	t.begin("MOD-318 · 开关：缺省开，关 / 非布尔只停明细，存读，未知键原样")
	t.eq(Mod318Config.from({}).why(), "", "缺省开")
	t.eq(Mod318Config.from({"rest.fletch_detail": false}).why(), "off", "关")
	t.eq(Mod318Config.from({"rest.fletch_detail": "yes"}).why(), "invalid", "非布尔只停明细")
	t.eq(Mod318Config.from(null).why(), "", "不是字典当缺省")
	var cfg := Mod318Config.from({"rest.fletch_detail": false, "x.y": 3})
	t.eq(cfg.unknown, {"x.y": 3}, "未知键原样留")
	var back := Mod318Run.restore(JSON.parse_string(JSON.stringify(Mod318Run.save(cfg))))
	t.eq(back.why(), "off", "存读后仍关")
	t.eq(Mod318Run.restore({}).why(), "", "旧档没这键 = 缺省开")
	t.check(Mod318Run.HOST_POINTS.size() >= 4, "列了宿主接点")


static func run_real_rest(t: TestCase) -> void:
	t.begin("MOD-318 · 真实休息点削箭：逐捆明细 = 实增，补满去键，满捆 / 非箭 / 地上不动，一次通知，used_fletch，再来不补")
	var c := _content()
	var st := _at_rest(c)
	t.check(not st.is_empty() and int(st["idx"]) >= 0, "找得到出生点旁的休息点和削箭一项")
	if st.is_empty() or int(st["idx"]) < 0:
		return
	var s: RunState = st["run"]
	var node: MapNode = st["node"]
	var idx := int(st["idx"])
	var lk0 := Mod318Fletch.look(s.events, idx)
	t.check(bool(lk0["ok"]), "查得到削箭明细")
	t.check(String(lk0["locked"]) != "", "包里没箭：正式禁选（%s）" % String(lk0["locked"]))
	t.eq(String(lk0["plan"]["why"]), "nothing_short", "明细：没有没满的箭")
	var wood := _bundle(s.board, s.items, &"arrows", 2)
	var other := _bundle(s.board, s.items, &"arrows", 20)
	var pierce := _bundle(s.board, s.items, &"piercing_arrows", 14)
	var full := _bundle(s.board, s.items, &"fire_arrows", -1)
	var ground := _bundle(s.storage, s.items, &"arrows", 3)
	var lk := Mod318Fletch.look(s.events, idx)
	t.eq(String(lk["locked"]), "", "有没满的箭：能选")
	t.check(bool(lk["exact"]), "削箭前没别的随机后果：明细是准的")
	var planned := {}
	for p in lk["plan"]["rows"]:
		planned[int(p["uid"])] = p
	t.eq(planned.size(), 3, "明细列三捆（两捆木箭、破甲箭），满捆与地上的不列")
	t.check(planned.has(wood.uid) and planned.has(other.uid) and planned.has(pierce.uid), "列的是棋盘上没满的三捆")
	t.check(not planned.has(ground.uid), "地上的箭捆不补")
	if planned.has(pierce.uid):
		t.eq(int(planned[pierce.uid]["add"]), 1, "破甲箭只缺 1：加 1")
		t.eq(bool(planned[pierce.uid]["key_after"]), false, "破甲箭补满：余量键去掉")
	var rows_ok := true
	for p in lk["plan"]["rows"]:
		var pct := float(p["pct"])
		rows_ok = rows_ok and pct >= 25.0 and pct <= 50.0 and int(p["add"]) >= 1 and int(p["add"]) <= int(p["short"])
	t.check(rows_ok, "每捆掷数在 25～50%，加数在 1～缺口之间")
	t.eq(Mod318Fletch.look(s.events, idx)["stamp"], lk["stamp"], "查询不动本局（再查同凭据）")
	var r := Mod318Fletch.choose(s.events, idx, String(lk["stamp"]))
	_ok(t, r, "正式削箭")
	t.eq(int(r["notes"]), 1, "棋盘通知一次")
	t.eq(int(r["log_lines"]), 3, "日志三行（每补一捆一行）")
	if planned.has(wood.uid):
		t.eq(wood.charges(), int(planned[wood.uid]["after"]), "木箭 A 补到明细的数")
	if planned.has(other.uid):
		t.eq(other.charges(), int(planned[other.uid]["after"]), "木箭 B 补到明细的数")
	t.eq(pierce.charges(), pierce.def.wear.max_charges, "破甲箭补满")
	t.check(not pierce.state.has(WearProfile.CHARGES_KEY), "破甲箭余量键去掉")
	t.eq(full.charges(), full.def.wear.max_charges, "满的火箭不动")
	t.eq(ground.charges(), 3, "地上的箭不动")
	t.check(NodeEvents.rest_part_used(node, &"fletch"), "这座休息点的削箭用掉了")
	# 再削：同一座休息点不行
	wood.state[WearProfile.CHARGES_KEY] = 1
	if s.events.pending_node() != node:
		for nb in s.map.neighbors(node.id):
			if s.step_to(nb):
				if s.events.pending_event() != null:
					s.events.pending = {}
				s.step_to(node.id)
				break
	if s.events.pending_event() != null and s.events.pending_node() == node:
		var lk2 := Mod318Fletch.look(s.events, idx)
		t.check(String(lk2["locked"]) != "", "同一座休息点再削：禁选（%s）" % String(lk2["locked"]))
		var r2 := Mod318Fletch.choose(s.events, idx)
		t.eq(String(r2["why"]), "locked", "正式选：禁选")
		t.check(not bool(r2["ok"]) and (r2["diff"] as Array).is_empty(), "禁选没补、没写（%s）" % str(r2["diff"]))
		t.eq(wood.charges(), 1, "禁选后余量原样")
	else:
		t.skip("削完不再挂休息事件")
	# 存读：余量与 used_fletch 跟档
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读回")
	if back == null:
		return
	var bn := back.map.get_node(node.id)
	t.check(NodeEvents.rest_part_used(bn, &"fletch"), "读回：削箭仍算用掉")
	var seen := {}
	for raw in back.board.items():
		var inst := raw as ItemInstance
		seen[inst.uid] = inst.charges()
	t.eq(int(seen.get(pierce.uid, -1)), pierce.def.wear.max_charges, "读回：破甲箭仍满")
	t.eq(int(seen.get(wood.uid, -1)), 1, "读回：木箭余量跟档")


static func run_stale_and_off(t: TestCase) -> void:
	t.begin("MOD-318 · 旧凭据拒、关了直走原 choose（补的一样）")
	var c := _content()
	var st := _at_rest(c)
	if st.is_empty() or int(st["idx"]) < 0:
		t.skip("没有休息点")
		return
	var s: RunState = st["run"]
	var idx := int(st["idx"])
	var a := _bundle(s.board, s.items, &"arrows", 5)
	var lk := Mod318Fletch.look(s.events, idx)
	a.state[WearProfile.CHARGES_KEY] = 4
	var r := Mod318Fletch.choose(s.events, idx, String(lk["stamp"]))
	t.eq(String(r["why"]), "stale", "余量变了：旧凭据拒")
	t.eq(a.charges(), 4, "拒了不补")
	var lk2 := Mod318Fletch.look(s.events, idx)
	var r2 := Mod318Fletch.choose(s.events, idx, "", Mod318Config.from({"rest.fletch_detail": false}))
	t.check(bool(r2["ok"]) and String(r2["why"]) == "off", "关：原 choose 直走")
	t.eq(a.charges(), int(lk2["plan"]["rows"][0]["after"]), "关了补的数与明细一样")


static func _ctx(seed_: int, board: ItemContainer) -> EventContext:
	var ctx := EventContext.new()
	ctx.node = MapNode.new()
	ctx.rng = RandomNumberGenerator.new()
	ctx.rng.seed = seed_
	ctx.board = board
	return ctx


static func run_direct(t: TestCase) -> void:
	t.begin("MOD-318 · 直接调原 apply：全满（正式禁选）仍写 used_fletch 不补、上下限写反、没棋盘、下一随机值、跨种子明细 = 实增")
	var db := ItemDatabase.new()
	db.load_dir()
	# 全满
	var b0 := GridInventory.new(Vector2i(6, 6), 1, false)
	_bundle(b0, db, &"arrows", -1)
	var d0 := Mod318Fletch.direct(RefillAmmo.new(), _ctx(5, b0))
	t.eq(String(d0["plan"]["why"]), "nothing_short", "全满：明细没有要补的")
	t.check(not bool(d0["used_before"]) and bool(d0["used_after"]), "全满直接调：仍写 used_fletch")
	t.eq(int(d0["log_added"]), 0, "全满：不记日志")
	t.check((d0["diff"] as Array).is_empty(), "全满：无差（%s）" % str(d0["diff"]))
	# 上下限写反
	var b1 := GridInventory.new(Vector2i(6, 6), 1, false)
	var a1 := _bundle(b1, db, &"arrows", 0)
	var o1 := RefillAmmo.new()
	o1.min_percent = 60
	o1.max_percent = 10
	var d1 := Mod318Fletch.direct(o1, _ctx(9, b1))
	t.eq([int(d1["plan"]["lo"]), int(d1["plan"]["hi"])], [10, 60], "上下限写反：按 10～60 掷")
	t.check(a1.charges() >= 3 and a1.charges() <= 18, "写反照补 %d（30 的 10～60%%）" % a1.charges())
	t.check((d1["diff"] as Array).is_empty(), "写反：无差（%s）" % str(d1["diff"]))
	# 没棋盘
	var d2 := Mod318Fletch.direct(RefillAmmo.new(), _ctx(3, null))
	t.eq(String(d2["plan"]["why"]), "no_board", "没棋盘：明细 no_board")
	t.check(bool(d2["used_after"]), "没棋盘：照样写 used_fletch")
	t.check((d2["diff"] as Array).is_empty(), "没棋盘：下一随机值不动（%s）" % str(d2["diff"]))
	# 跨种子
	var bad := 0
	for seed_ in range(1, 41):
		var b := GridInventory.new(Vector2i(6, 6), 1, false)
		_bundle(b, db, &"arrows", seed_ % 29)
		_bundle(b, db, &"piercing_arrows", 1)
		_bundle(b, db, &"fire_arrows", -1)
		var d := Mod318Fletch.direct(RefillAmmo.new(), _ctx(seed_, b))
		if not (d["diff"] as Array).is_empty() or int(d["log_added"]) != (d["plan"]["rows"] as Array).size():
			bad += 1
	t.eq(bad, 0, "40 个种子：每捆明细 = 实增、日志行 = 补的捆数、下一随机值一致")


static func run_layering(t: TestCase) -> void:
	t.begin("MOD-318 · 只加新文件：不改宿主")
	for f in ["res://core/run/mod_318/mod318_config.gd", "res://core/run/mod_318/mod318_fletch.gd", "res://core/run/mod_318/mod318_run.gd"]:
		t.check(FileAccess.file_exists(f), "有 %s" % f)
