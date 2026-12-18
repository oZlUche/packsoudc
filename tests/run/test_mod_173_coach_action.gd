extends RefCounted
## MOD-173：真实动作事实（合成成功、入库搬动）与教学提示订阅分开。真开局、真合成（刀 + 磨刀石）、真入库：
## 成功 / 失败合成、空 / 部分入库、同一通知重复到达、同类动作再次真正发生、停提示、缺订阅者、重开提示、读档、换档位。

const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_173/mod173_keys.gd")
const F := preload("res://core/run/mod_173/mod173_facts.gd")
const D := preload("res://core/run/mod_173/mod173_desk.gd")
const R := preload("res://core/run/mod_173/mod173_run.gd")
const PREFIX := "mod173_"


## 开一局，接上配方，棋盘上摆一把刀和一块磨刀石；返回 [flow, 刀, 磨刀石]
static func _ready(c, tag: String) -> Array:
	var f := S.flow(c, PREFIX + tag)
	var run := f.begin(c.chapter, GF._loadout(c, &"standard"), 1, [] as Array[int], null)
	if run == null:
		return []
	CraftingModule.of(run).recipes = RecipeDef.load_all()
	return [f] + _pair(run)


static func _pair(run: RunState) -> Array:
	var k := ItemInstance.create(run.items.get_def(&"knife"), 0)
	var w := ItemInstance.create(run.items.get_def(&"whetstone"), 0)
	if not run.board.try_add(k, true) or not run.board.try_add(w, true):
		return [null, null]
	return [k, w]


static func _heard(f: GameFlow) -> Array:
	var heard: Array = []
	f.tutorial_action.connect(func(id: StringName): heard.append(id))
	return heard


static func _board_with(f: GameFlow, ids: Array) -> void:
	f.meta.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	for id in ids:
		var inst := ItemInstance.create(f.items.get_def(StringName(id)), 0)
		inst.uid = f.meta.allocate_uid()
		f.meta.board.try_add(inst, true)


static func run_craft(t: TestCase) -> void:
	t.begin("MOD-173 · 合成：成了记一条事实、发一次提示、coach_done 照原规则；同一通知再到不记；再真合一次记第二条")
	var c := GF._content()
	var got := _ready(c, "craft")
	if got.is_empty() or got[1] == null:
		t.check(false, "开局摆件")
		return
	var f: GameFlow = got[0]
	var desk := D.make(f)
	t.check(desk.bind(), "接上合成模块")
	var crafting := CraftingModule.of(f.run)
	t.check(not crafting.done.is_connected(f._on_crafted), "原版提示处理先摘下（不双发）")
	var heard := _heard(f)
	var hint_n := [0]
	desk.hint.connect(func(_k: StringName, _key: String): hint_n[0] += 1)
	var d := crafting.fuse((got[1] as ItemInstance).uid, (got[2] as ItemInstance).uid)
	t.check(bool(d["ok"]), "刀 + 磨刀石合成了")
	t.eq(desk.facts.count(GameFlow.ACTION_FUSE), 1, "事实 1 条")
	t.eq(heard, [GameFlow.ACTION_FUSE], "原提示信号发了一次")
	t.eq(hint_n[0], 1, "本台提示一次")
	t.check(f.meta.coach_done.has("fuse"), "coach_done 记了")
	crafting.done.emit(d)
	t.eq(desk.facts.count(GameFlow.ACTION_FUSE), 1, "同一通知再到：不记")
	t.eq(desk.facts.dup_count(GameFlow.ACTION_FUSE), 1, "记成一次重复到达")
	t.eq(heard.size(), 1, "重复到达不再提示")
	var p2 := _pair(f.run)
	var d2 := crafting.fuse((p2[0] as ItemInstance).uid, (p2[1] as ItemInstance).uid)
	t.check(bool(d2["ok"]), "再合一次")
	t.eq(desk.facts.count(GameFlow.ACTION_FUSE), 2, "同类动作再次真正发生：第二条")
	t.eq(heard.size(), 2, "第二次也提示（是否展示由提示方按 coach_done 定）")
	t.eq(f.meta.coach_done.count("fuse"), 1, "coach_done 只记一次")
	t.eq(int(f.run.tally.get("crafts", 0)), 2, "合成计数照原版 2")
	desk.unbind()
	t.check(crafting.done.is_connected(f._on_crafted), "解绑后原版处理接回")
	S.cleanup(PREFIX + "craft")


static func run_craft_fail(t: TestCase) -> void:
	t.begin("MOD-173 · 失败合成（成品变了、不配对）：不记事实、不提示、不记 coach_done，物件不动")
	var c := GF._content()
	var got := _ready(c, "fail")
	if got.is_empty() or got[1] == null:
		t.check(false, "开局摆件")
		return
	var f: GameFlow = got[0]
	var desk := D.make(f)
	desk.bind()
	var heard := _heard(f)
	var crafting := CraftingModule.of(f.run)
	var before := f.run.board.items().size()
	var d := crafting.fuse((got[1] as ItemInstance).uid, (got[2] as ItemInstance).uid, &"mod173_other")
	t.check(not bool(d["ok"]) and bool(d.get("changed", false)), "成品对不上：不合")
	var e := crafting.fuse((got[1] as ItemInstance).uid, (got[1] as ItemInstance).uid)
	t.check(not bool(e["ok"]), "自己配自己：不合")
	t.eq(desk.facts.count(GameFlow.ACTION_FUSE), 0, "没有事实")
	t.eq(heard.size(), 0, "没有提示")
	t.check(not f.meta.coach_done.has("fuse"), "coach_done 不记")
	t.eq(f.run.board.items().size(), before, "棋盘上东西没动")
	desk.unbind()
	S.cleanup(PREFIX + "fail")


static func run_hints_off(t: TestCase) -> void:
	t.begin("MOD-173 · 停提示：合成与入库照常、coach_done 照记，只是不通知；坏值只停提示；缺订阅者不妨碍实物")
	t.eq(K.resolve({})["on"], true, "缺键 = 开")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "坏值：只停提示并说明")
	var c := GF._content()
	var got := _ready(c, "off")
	if got.is_empty() or got[1] == null:
		t.check(false, "开局摆件")
		return
	var f: GameFlow = got[0]
	var desk := D.make(f, {K.KEY: false})
	desk.bind()
	var heard := _heard(f)
	var d := CraftingModule.of(f.run).fuse((got[1] as ItemInstance).uid, (got[2] as ItemInstance).uid)
	t.check(bool(d["ok"]), "合成照常")
	t.check(f.run.board.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"quenched_dagger"), "成品在棋盘上")
	t.eq(desk.facts.count(GameFlow.ACTION_FUSE), 1, "事实照记")
	t.check(f.meta.coach_done.has("fuse"), "coach_done 照记")
	t.eq(heard.size(), 0, "不通知")
	t.eq(int(desk.hints.get("fuse", 0)), 0, "提示 0 次")
	desk.unbind()
	var g := S.flow(c, PREFIX + "nosub")
	var lone := D.make(g)     # 开着，但谁也没接
	_board_with(g, ["bandage"])
	var r := lone.store_all()
	t.eq(int(r["moved"]), 1, "没有订阅者：照样搬进仓库")
	t.check(g.meta.coach_done.has("store"), "coach_done 照记")
	S.cleanup(PREFIX + "off")
	S.cleanup(PREFIX + "nosub")


static func run_store(t: TestCase) -> void:
	t.begin("MOD-173 · 入库：与原版搬法与存档一致；空入库不记；部分入库记一条；连续两次真入库记两条")
	var c := GF._content()
	var host := S.flow(c, PREFIX + "host")
	var cand := S.flow(c, PREFIX + "cand")
	_board_with(host, ["bandage", "bandage"])
	_board_with(cand, ["bandage", "bandage"])
	var desk := D.make(cand)
	var heard := _heard(cand)
	var a := host.store_all()
	var b := desk.store_all()
	t.eq(int(b["moved"]), int(a["moved"]), "搬了几件同原版（%d）" % int(a["moved"]))
	t.eq(JSON.stringify(cand.meta.warehouse.to_dict() if cand.meta.warehouse.has_method("to_dict") else cand.meta.to_dict()["warehouse"]),
		JSON.stringify(host.meta.warehouse.to_dict() if host.meta.warehouse.has_method("to_dict") else host.meta.to_dict()["warehouse"]), "仓库同原版")
	t.check(FileAccess.file_exists(S.paths(PREFIX + "cand")["meta"]), "照原版存了局外档")
	t.eq(desk.facts.count(GameFlow.ACTION_STORE), 1, "一条事实")
	t.eq(heard, [GameFlow.ACTION_STORE], "提示一次")
	var empty := desk.store_all()
	t.eq(int(empty["moved"]), 0, "再按一次：没东西")
	t.eq(desk.facts.count(GameFlow.ACTION_STORE), 1, "空入库不记")
	t.eq(heard.size(), 1, "空入库不提示")
	desk.note(GameFlow.ACTION_STORE, String(b["fact_key"]))
	t.eq(desk.facts.count(GameFlow.ACTION_STORE), 1, "同一通知（界面再报一次）：不记")
	t.eq(heard.size(), 1, "也不提示")
	_board_with(cand, ["bandage"])
	desk.store_all()
	t.eq(desk.facts.count(GameFlow.ACTION_STORE), 2, "同类动作再次真正发生：第二条")
	t.eq(cand.meta.coach_done.count("store"), 1, "coach_done 只一次")
	# 部分入库：仓库只剩一格
	var part := S.flow(c, PREFIX + "part")
	var pd := D.make(part)
	var wh := Warehouse.new(Vector2i(1, 1), part.meta.warehouse.id, 1)
	wh.accept_filter = part.meta.warehouse.accept_filter
	part.meta.warehouse = wh
	_board_with(part, ["bandage", "bandage"])
	var pr := pd.store_all()
	t.check(int(pr["moved"]) == 1 and String(pr["stuck"]) != "", "搬了一件、一件没地方（%d / %s）" % [int(pr["moved"]), pr["stuck"]])
	t.eq(pd.facts.count(GameFlow.ACTION_STORE), 1, "部分入库：记一条")
	for p in ["host", "cand", "part"]:
		S.cleanup(PREFIX + p)


static func run_reopen(t: TestCase) -> void:
	t.begin("MOD-173 · 重开提示：关着时做过的不补发；之后真做成才提示")
	var c := GF._content()
	var f := S.flow(c, PREFIX + "reopen")
	var desk := D.make(f, {K.KEY: false})
	var heard := _heard(f)
	_board_with(f, ["bandage"])
	desk.store_all()
	desk.set_cfg({K.KEY: true})
	t.eq(heard.size(), 0, "重开：不补发")
	t.eq(desk.facts.count(GameFlow.ACTION_STORE), 1, "事实在")
	_board_with(f, ["bandage"])
	desk.store_all()
	t.eq(heard, [GameFlow.ACTION_STORE], "之后真做成：提示一次")
	S.cleanup(PREFIX + "reopen")


static func run_save_slots(t: TestCase) -> void:
	t.begin("MOD-173 · 读档与换档位：历史只是历史，不当新成功；旧键再到算重复；各档位各一本账")
	var c := GF._content()
	var f := S.flow(c, PREFIX + "slot1")
	var desk := D.make(f)
	_board_with(f, ["bandage"])
	var r := desk.store_all()
	var side := JSON.parse_string(JSON.stringify(R.save_of(desk))) as Dictionary
	for turn in [1, 2]:
		var g := S.flow(c, PREFIX + "slot1", 10000.0, null, true)
		var heard := _heard(g)
		var back := D.make(g)
		R.load_into(back, side)
		t.eq(back.facts.count(GameFlow.ACTION_STORE), turn, "第 %d 轮：事实数回来（上一轮新记的也在）" % turn)
		t.check(g.meta.coach_done.has("store"), "第 %d 轮：coach_done 随局外档" % turn)
		t.eq(heard.size(), 0, "第 %d 轮：读档不发提示" % turn)
		t.check(not bool(back.note(GameFlow.ACTION_STORE, String(r["fact_key"]))["fresh"]), "第 %d 轮：旧键再到 = 重复" % turn)
		_board_with(g, ["bandage"])
		var nr := back.store_all()
		t.check(String(nr["fact_key"]) != String(r["fact_key"]), "第 %d 轮：新入库换新键（%s）" % [turn, nr["fact_key"]])
		t.eq(heard, [GameFlow.ACTION_STORE], "第 %d 轮：新入库提示一次" % turn)
		side = JSON.parse_string(JSON.stringify(R.save_of(back))) as Dictionary
		r = nr
	var other := S.flow(c, PREFIX + "slot2")
	var od := D.make(other)
	R.load_into(od, {})
	t.eq(od.facts.count(GameFlow.ACTION_STORE), 0, "另一档位：空账")
	t.check(not other.meta.coach_done.has("store"), "另一档位：coach_done 也没有")
	t.eq(F.from_dict({"facts": [{"key": "a", "kind": "store"}, {"key": "a", "kind": "store"}, {"kind": "store"}, 3]}).count(&"store"), 1, "坏行 / 重复键读回时去掉")
	S.cleanup(PREFIX + "slot1")
	S.cleanup(PREFIX + "slot2")
