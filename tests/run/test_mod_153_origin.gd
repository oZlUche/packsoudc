## MOD-153：编译副本与原装备的消耗归属（真实开局 + 真实战斗 / 秒杀 / 回放；同名异件、独行包、永久词条、阶段加成分别关停）。
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const A2 := preload("res://tests/run/test_mod_08_items_a2.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")

const BAG := 9100
const WAND := 9101
const CRYSTAL := 9102
const DAGGER := 9103
const PLATE := 9104
const TWIN := 9105     # 与 CRYSTAL 同名的另一件（不挨着法杖）
const DIR := "user://mod153_replays"

const CFGS := {"on": {}, "affix_off": {K.AFFIX_EFFECTS: false}, "stage_off": {K.GROWTH_EFFECTS: false}}


static func _inst(def: ItemDef, uid: int) -> ItemInstance:
	var inst := ItemInstance.create(def)
	inst.uid = uid
	return inst


## 同一块棋盘：法杖 + 供能晶石 + 同名晶石（不供能）+ 带词条短刀 + 已升阶军功牌
static func _board(db: ItemDatabase) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 6), 1, true)
	var bag_def := ItemDef.new()
	bag_def.id = &"mod153_bag"
	bag_def.shape = ItemShape.from_ascii(["11111111", "11111111", "11111111", "11111111"])
	bag_def.is_bag = true
	board.place(_inst(bag_def, BAG), Vector2i(0, 0), 0)
	board.place(_inst(db.get_def(&"quickcast_wand"), WAND), Vector2i(0, 0), 0)
	board.place(_inst(db.get_def(&"fire_crystal_low"), CRYSTAL), Vector2i(1, 0), 0)
	board.place(_inst(db.get_def(&"fire_crystal_low"), TWIN), Vector2i(3, 3), 0)
	var dagger := _inst(A2._affix_def(db), DAGGER)
	ItemAffixes.stamp(dagger, A2._affix_seed(db), "search", db)
	board.place(dagger, Vector2i(5, 1), 0)
	var plate := _inst(db.get_def(&"legion_phalera"), PLATE)
	GrowthProfile.add_honor(plate, 3)
	board.place(plate, Vector2i(5, 0), 0)
	return board


## 独行行囊里一件带词条短刀
static func _solo_board(db: ItemDatabase) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 6), 1, true)
	board.place(_inst(db.get_def(&"lone_king_pack"), BAG), Vector2i(0, 0), 0)
	var w := _inst(A2._affix_def(db), DAGGER)
	ItemAffixes.stamp(w, A2._affix_seed(db), "search", db)
	board.place(w, Vector2i(0, 0), 0)
	return board


static func _run(c: TestSupport.Content, board: GridInventory, cfg: Dictionary) -> RunState:
	var s := CS._start(c, null)
	if s == null:
		return null
	s.board = board
	s.events.board = board
	s.mod08 = K.snapshot(cfg)
	return s


static func _fight(s: RunState) -> Dictionary:
	var node := CS._battle_node(s)
	if node == null:
		return {}
	var won := s.events.fight_content(node, &"battle", node.content)
	return {"node": node, "won": won}


static func _uids(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append(int(r["uid"]))
	return out


static func run_pairs_look(t: TestCase) -> void:
	t.begin("MOD-153 · 对照与只读预览：四种开关下原件 ↔ 副本、拿掉的层、原件与随机状态不变")
	var c := CS._content()
	for name in CFGS:
		var s := _run(c, _board(c.items), CFGS[name])
		if s == null:
			t.check(false, "开局")
			return
		var aff := JSON.stringify(ItemAffixes.of(s.board.get_item(DAGGER)))
		var lk := Mod153Origin.look(s)
		t.check(bool(lk["read_only"]), "%s：预览前后原件与随机状态不变" % name)
		t.eq((lk["pairs"] as Dictionary)["unknown"], [], "%s：没有未知来源" % name)
		t.check((lk["fed"] as Array).has(CRYSTAL) and not (lk["fed"] as Array).has(TWIN), "%s：供能的是挨着法杖那颗，同名的另一颗不算" % name)
		var by := {}
		for r in (lk["pairs"] as Dictionary)["rows"]:
			by[int(r["uid"])] = r
		var copy: bool = name != "on"
		t.eq(bool((lk["pairs"] as Dictionary)["copy"]), copy, "%s：编译棋盘%s副本" % [name, "是" if copy else "不是"])
		t.eq(bool(by[DAGGER]["copy"]), copy, "%s：短刀%s副本" % [name, "是" if copy else "不是"])
		t.eq(by[DAGGER]["stripped"], ["affixes"] if name == "affix_off" else [], "%s：短刀拿掉的层" % name)
		t.eq(by[PLATE]["stripped"], ["growth_stage"] if name == "stage_off" else [], "%s：军功牌拿掉的层" % name)
		t.check(bool(by[CRYSTAL]["same_def"]) and bool(by[TWIN]["same_def"]), "%s：同名两颗各对各的原件" % name)
		t.eq(JSON.stringify(ItemAffixes.of(s.board.get_item(DAGGER))), aff, "%s：原件词条还在" % name)
		t.eq(GrowthProfile.stage_of(s.board.get_item(PLATE)), 1, "%s：原件阶段还在" % name)
		s.dispose()
	var s2 := _run(c, _solo_board(c.items), {K.SOLO_BAGS: false})
	var lk2 := Mod153Origin.look(s2)
	var bag_row: Dictionary = {}
	for r in (lk2["pairs"] as Dictionary)["rows"]:
		if int(r["uid"]) == BAG:
			bag_row = r
	t.eq(bag_row.get("stripped", []), ["solo_bags"], "独行关：行囊副本拿掉独行层")
	t.check(not s2.board.get_item(BAG).def.bag_solo.is_empty(), "原行囊的独行层还在")
	t.check(bool(lk2["read_only"]), "独行关：预览只读")
	s2.dispose()


static func run_real_battle(t: TestCase) -> void:
	t.begin("MOD-153 · 真实战斗：只有供能那颗原件 −1（来源磨损）；同名另一颗不动；副本拿掉的层只报不回写；同场次回放")
	var c := CS._content()
	for name in CFGS:
		var s := _run(c, _board(c.items), CFGS[name])
		if s == null:
			t.check(false, "开局")
			return
		var m := Mod153Run.attach(s)
		var full := s.board.get_item(CRYSTAL).charges()
		var aff := JSON.stringify(ItemAffixes.of(s.board.get_item(DAGGER)))
		t.check(bool(m.begin("b1", s.compile_player())["ok"]), "%s：开战凭据" % name)
		var f := _fight(s)
		t.check(f.has("node"), "%s：打了一场" % name)
		var res := m.finish("b1", s.events.last_battle)
		t.check(bool(res["ok"]), "%s：对账通过 %s" % [name, str(res.get("check", ""))])
		t.eq(_uids(res["real"]), [CRYSTAL], "%s：真实消耗只记供能那颗" % name)
		t.eq(int((res["real"] as Array)[0]["spent"]) if not (res["real"] as Array).is_empty() else -1, 1, "%s：扣一次" % name)
		t.eq(s.board.get_item(CRYSTAL).charges(), full - 1, "%s：原件次数 −1" % name)
		t.eq(s.board.get_item(TWIN).charges(), full, "%s：同名另一颗不动" % name)
		t.eq(JSON.stringify(ItemAffixes.of(s.board.get_item(DAGGER))), aff, "%s：原件词条不被副本覆盖" % name)
		var proxy := _uids(res["proxy"])
		t.eq(proxy, [] if name == "on" else ([DAGGER] if name == "affix_off" else [PLATE]), "%s：替身行" % name)
		for r in res["proxy"]:
			t.check(not bool(r["written_back"]), "%s：替身没有回写" % name)
		if bool(f.get("won", false)):
			t.check(_uids(res["other"]).has(PLATE), "%s：打赢的军功另列（来源军功）" % name)
		t.eq((res["refused"] as Array).size(), 0, "%s：没有拒写" % name)
		var again := m.finish("b1", s.events.last_battle)
		t.check(bool(again.get("replay", false)), "%s：同场次回放" % name)
		t.eq(s.board.get_item(CRYSTAL).charges(), full - 1, "%s：回放不再扣" % name)
		s.dispose()


static func run_smite(t: TestCase) -> void:
	t.begin("MOD-153 · 跳过（秒杀）：不扣磨损，对账无真实消耗")
	var c := CS._content()
	var s := _run(c, _board(c.items), {K.AFFIX_EFFECTS: false})
	var m := Mod153Run.attach(s)
	var node := CS._battle_node(s)
	var full := s.board.get_item(CRYSTAL).charges()
	s.events.pause_before_battle = true
	s.events._battle_at(node, &"battle", node.content, "node")
	t.check(not s.events.pending_battle.is_empty(), "停在战前")
	t.check(bool(m.begin("s1", s.compile_player())["ok"]), "凭据")
	t.check(s.events.smite_pending_battle(), "秒杀")
	var res := m.finish("s1", s.events.last_battle)
	t.check(bool(res["ok"]) and bool(res["smite"]), "对账通过且标了秒杀")
	t.eq((res["real"] as Array).size(), 0, "无真实消耗")
	t.eq(s.board.get_item(CRYSTAL).charges(), full, "次数不变")
	s.dispose()


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-153 · 回放：存的是编译副本（词条关 = 短刀无词条），原件与随机状态不因存 / 读回放改变")
	var c := CS._content()
	var s := _run(c, _board(c.items), {K.AFFIX_EFFECTS: false})
	var got := {}
	var cb := func(_n: MapNode, r: BattleResult, won: bool) -> void:
		got["r"] = r
		got["won"] = won
	s.events.battle_finished.connect(cb)
	_fight(s)
	s.events.battle_finished.disconnect(cb)
	t.check(got.has("r"), "打了一场")
	if not got.has("r"):
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	RunReplays.keep_only(DIR, "")
	var before := Mod153Origin.snap(s)
	var path := RunReplays.append(RunReplays.dir_of(DIR, s.run_id), got["r"], {"won": got["won"]}, s.events.last_battle.get("player"),
		s.events.last_battle.get("enemy"), c.items)
	t.check(path != "", "写了回放")
	var doc := RunReplays.read(path)
	var back := RunReplays.result_of(path, doc)
	t.check(back != null and back.winner == (got["r"] as BattleResult).winner, "回放读回结果一致")
	var after := Mod153Origin.snap(s)
	t.eq(JSON.stringify(after["rows"]), JSON.stringify(before["rows"]), "存 / 读回放不动原件")
	t.eq(JSON.stringify(after["rand"]), JSON.stringify(before["rand"]), "随机状态不变")
	var dagger_saved := false
	for it in ((doc["boards"] as Array)[0] as Dictionary).get("items", []):
		if int((it as Dictionary).get("uid", 0)) == DAGGER:
			dagger_saved = true
			t.check(not ((it as Dictionary).get("state", {}) as Dictionary).has(ItemAffixes.KEY), "回放里的短刀是副本（无词条）")
	t.check(dagger_saved, "回放存了短刀")
	t.check(not ItemAffixes.of(s.board.get_item(DAGGER)).is_empty(), "原件词条还在")
	RunReplays.keep_only(DIR, "")
	s.dispose()


static func run_refuse(t: TestCase) -> void:
	t.begin("MOD-153 · 拒写：换件（同名新件）、未知来源、凭据外的 fed；没来源的原件变化 = check")
	var c := CS._content()
	var s := _run(c, _board(c.items), {})
	var spec := s.compile_player()
	var tk := Mod153Origin.ticket(s, spec)
	t.eq(Mod153Origin.gate(s, tk, spec)["allow"], [CRYSTAL], "放行供能那颗")
	# 换件：同格换一颗同名新件
	var old := s.board.remove(CRYSTAL)
	var fresh := ItemInstance.create(old.def)
	s.board.place(fresh, Vector2i(1, 0), 0)
	var g := Mod153Origin.gate(s, tk, spec)
	t.eq(g["allow"], [], "换件后不放行")
	t.eq(g["refused"], [{"uid": CRYSTAL, "why": Mod153Origin.WHY_SWAPPED}], "旧 uid = 换件")
	var spec2 := s.compile_player()
	var g2 := Mod153Origin.gate(s, tk, spec2)
	t.eq(g2["refused"], [{"uid": fresh.uid, "why": Mod153Origin.WHY_UNKNOWN}], "新件不在凭据里 = 未知来源")
	s.board.remove(fresh.uid)
	s.board.place(old, Vector2i(1, 0), 0)
	# 凭据里有、但凭据那一场没供能（另一份编译说它供能）
	var fake := s.compile_player()
	fake.fed_uids = [TWIN] as Array[int]
	t.eq(Mod153Origin.gate(s, tk, fake)["refused"], [{"uid": TWIN, "why": Mod153Origin.WHY_NOT_FED}], "凭据外的 fed 拒写")
	# 没来源的原件变化
	s.board.get_item(TWIN).spend_charge(1)
	var res := Mod153Origin.settle(s, tk, {"player": spec}, [CRYSTAL])
	t.eq(String(res["why"]), Mod153Origin.WHY_CHECK, "同名另一颗被扣 = check")
	t.eq(_uids(res["check"]), [TWIN], "check 指到那一颗")
	t.eq((res["real"] as Array).size(), 0, "不当真实消耗")
	s.dispose()


static func run_save(t: TestCase) -> void:
	t.begin("MOD-153 · 存档：对账回执随本层存档（JSON 往返整数），读回同场次回放；未结的凭据不存")
	var c := CS._content()
	var s := _run(c, _board(c.items), {K.GROWTH_EFFECTS: false})
	var m := Mod153Run.attach(s)
	m.begin("b1", s.compile_player())
	_fight(s)
	var res := m.finish("b1", s.events.last_battle)
	m.begin("b2", s.compile_player())
	var saved: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var m2 := Mod153Run.attach(s, saved)
	var again := m2.finish("b1", {})
	t.check(bool(again.get("replay", false)), "读回同场次回放")
	t.eq(JSON.stringify(_uids(again["real"])), JSON.stringify(_uids(res["real"])), "真实消耗一致")
	t.eq(typeof((again["real"] as Array)[0]["uid"]) if not (again["real"] as Array).is_empty() else TYPE_INT, TYPE_INT, "uid 读回是整数")
	t.eq(String(m2.finish("b2", s.events.last_battle).get("why", "")), Mod153Origin.WHY_STALE, "未结凭据不随档")
	t.eq(String(m.begin("b1", s.compile_player()).get("why", "")), "settled", "已结场次不能再开")
	s.dispose()
