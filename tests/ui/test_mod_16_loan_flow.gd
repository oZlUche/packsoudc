## MOD-16 A2（Godot 4.7.1，正式游戏场景，魔法废墟）：候选宿主 Mod16LoanHost 在开局页与真实出发之间 ——
## 确认时拿出发判定，提交时再比：换角色、关新借、挪了包都作废，一步不走（不进局、不记趟、东西都在）；交回准备页按有效值重摆；
## 合法提交走原 setup.depart → GameFlow.begin 一次，同一份确认不出发两次；写档失败整份退回，重试只记一次；开发覆盖关时原配置
## 不改、设置文件不动、不记趟；出发后停用只影响新借：读档二次登录借包照在，撤离空包收回、垫货的留着，下一趟不再借；同款自有换上后
## 只记借包槽，自有包不带借包标记
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const K := preload("res://core/run/mod_16/mod16_loan_keys.gd")
const R := preload("res://core/run/mod_16/mod16_loan_rules.gd")
const D := preload("res://core/run/mod_16/mod16_loan_depart.gd")
const H := preload("res://core/run/mod_16/mod16_loan_host.gd")
const PREFIX := "mod_16_loan"


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO


static func _pick(setup, who: StringName) -> void:
	for i in setup._characters.size():
		if setup._characters[i].id == who:
			setup.choose_character(i)


static func _setup(root: Window, who: StringName, on: bool, old_gift := false, keep := false) -> Array:
	var g := Formal.game(root, PREFIX, keep)
	var flow: GameFlow = g.flow
	flow.settings.expedition_bags = on
	if old_gift:
		for c in flow.characters:
			if c.id == who:
				flow.meta.grant_starting_bags(c, flow.items)
	flow.new_run()
	var setup = g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	_pick(setup, who)
	return [g, flow, setup]


static func _trips(flow: GameFlow, who: String) -> int:
	return int((flow.meta.expedition_bags.get("trips", {}) as Dictionary).get(who, 0))


static func _go(setup) -> Callable:
	return func() -> bool: return Formal.FlowSupport.depart(setup)


## 自有的东西（非借包）在哪儿都算：仓库、包架、这一页棋盘
static func _own(flow: GameFlow, board: GridInventory) -> Array:
	var out: Array = []
	for it in flow.meta.warehouse.items() + flow.meta.rack.items() + (board.items() if board != null else []):
		if not P07ExpeditionBags.is_loan(it as ItemInstance) and not (it as ItemInstance).is_pinned():     # 随身之物每次重摆新钉，不算
			out.append((it as ItemInstance).uid)
	out.sort()
	return out


static func frame_depart_once(t: TestCase, root: Window) -> void:
	t.begin("MOD-16 A2 · 开着：确认 → 提交走原出发一次，记第 1 趟 A/B/C；同一份确认再交不出发；写档失败整份退回，重试只记一次")
	var got := _setup(root, &"brutus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	var host := H.new(flow)
	var tk := host.confirm(setup)
	t.eq([tk["on"], tk["slots"], tk["trip"]], [true, ["A", "B", "C"], 1], "判定：开着，带 A/B/C，第 1 趟")
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(flow.meta_path))
	t.eq(DirAccess.make_dir_absolute(tmp), OK, "用同名目录挡住局外写入")
	var bad := host.submit(setup, tk, _go(setup))
	t.eq([bad["ok"], bad["why"], flow.run == null, _trips(flow, "brutus")], [false, H.WHY_BEGIN, true, 0], "写档失败：没进局、没记趟")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	var tk2 := host.confirm(setup)
	t.eq(D.stale(tk, tk2), D.W_OK, "退回后这一页同原样，旧确认仍算数")
	var ok := host.submit(setup, tk, _go(setup))
	t.eq([ok["ok"], ok["why"]], [true, ""], "重试出发")
	t.eq([_trips(flow, "brutus"), ok["record"].get("trip"), ok["record"].get("slots")], [1, 1, ["A", "B", "C"]], "记一趟：第 1 趟 A/B/C")
	var again := host.submit(setup, tk, _go(setup))
	t.eq([again["ok"], again["why"], again["run_id"], host.go_calls, _trips(flow, "brutus")], [false, H.WHY_DONE, ok["run_id"], 2, 1],
		"同一份确认再交：不出发、不多记")
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_stale(t: TestCase, root: Window) -> void:
	t.begin("MOD-16 A2 · 旧确认作废：换角色、关新借、挪了包都一步不走，东西都在；交回准备页按有效值重摆后出发，关着不记趟")
	var got := _setup(root, &"marcus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	var host := H.new(flow)
	var own0 := _own(flow, setup.board)
	var tk := host.confirm(setup)
	_pick(setup, &"brutus")
	var r1 := host.submit(setup, tk, _go(setup))
	t.eq([r1["why"], flow.run == null, host.go_calls], ["mod16:" + D.W_ROLE, true, 0], "换了角色：作废，不出发")
	_pick(setup, &"marcus")
	tk = host.confirm(setup)
	var eff := host.eff_for(setup.character(), setup.chapter())
	t.check(bool(R.step(eff, setup.board, setup.character(), flow.meta, flow.items, setup.loans_off(), "unload", ["C"])["ok"]), "确认后卸下 C")
	var r2 := host.submit(setup, tk, _go(setup))
	t.eq([r2["why"], flow.run == null], ["mod16:" + D.W_LAYOUT, true], "挪了包：作废")
	tk = host.confirm(setup)
	flow.settings.expedition_bags = false
	var r3 := host.submit(setup, tk, _go(setup))
	t.eq([r3["why"], flow.run == null, _trips(flow, "marcus")], ["mod16:" + D.W_SWITCH, true, 0], "关了新借：作废，不扣趟次")
	var r3b := host.submit(setup, host.confirm(setup), _go(setup))
	t.eq(r3b["why"], "mod16:" + D.W_LOANS_OFF, "关着但这一页还摆着借包：先回准备页")
	var tk4 := host.back_to_prep(setup)
	t.eq([tk4["on"], tk4["slots"]], [false, []], "按有效值重摆：没有借包")
	t.eq(_own(flow, setup.board).filter(func(u: Variant) -> bool: return own0.has(u)), own0, "原有的自有东西一件不少")
	var r4 := host.submit(setup, tk4, _go(setup))
	t.eq([r4["ok"], r4["record"], _trips(flow, "marcus")], [true, {}, 0], "关着出发：不记趟")
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_dev_off(t: TestCase, root: Window) -> void:
	t.begin("MOD-16 A2 · 开发覆盖关：原配置仍开、设置文件不动；重摆后没有借包，出发不记趟；覆盖开不能补资格")
	var got := _setup(root, &"andreus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	flow.save_settings()
	var md5 := FileAccess.get_md5(flow.settings_path)
	var host := H.new(flow, {K.KEY: false})
	t.eq(host.eff_for(setup.character(), setup.chapter())["why"], K.WHY_DEV_OFF, "有效值：开发覆盖关")
	var tk := host.back_to_prep(setup)
	t.eq([tk["on"], tk["slots"], flow.settings.expedition_bags], [false, [], true], "重摆后没有借包，原配置仍开")
	var r := host.submit(setup, tk, _go(setup))
	t.eq([r["ok"], r["record"], _trips(flow, "andreus"), flow.settings.expedition_bags], [true, {}, 0, true], "出发不记趟，原配置放回")
	t.eq(FileAccess.get_md5(flow.settings_path), md5, "设置文件一字不动")
	t.eq(H.new(flow, {K.KEY: true}).cfg()["why"], K.WHY_ON, "覆盖开：照原配置（开）")
	flow.settings.expedition_bags = false
	t.eq(H.new(flow, {K.KEY: true}).cfg()["final"], false, "原配置关时覆盖开也不开")
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_after_depart(t: TestCase, root: Window) -> void:
	t.begin("MOD-16 A2 · 出发后停用只影响新借：读档二次登录借包照在；撤离时空借包收回、垫货的 A 留着；置入后借包不进包架仓库；下一趟不借、趟数不动")
	var got := _setup(root, &"brutus", true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	var host := H.new(flow)
	var r := host.submit(setup, host.confirm(setup), _go(setup))
	t.check(bool(r["ok"]), "出发")
	if flow.run == null:
		_free(g)
		return
	var a := P07ExpeditionBags.loan_on(flow.run.board, "A")
	var knife := ItemInstance.create(flow.items.get_def(&"knife"))
	t.check(a != null and flow.run.board.place(knife, a.origin, 0), "小刀放进借包 A")
	flow.settings.expedition_bags = false
	t.check(flow.save() and flow.save_settings(), "局内存档（开关已关）")
	_free(g)
	var g2 := Formal.game(root, PREFIX, true)
	var f2: GameFlow = g2.flow
	t.eq(f2.settings.expedition_bags, false, "二次登录：开关关着")
	t.check(f2.continue_run(), "读档继续同一局")
	if f2.run == null:
		_free(g2)
		return
	var loans: Array = []
	for b in f2.run.board.bags():
		if P07ExpeditionBags.is_loan(b):
			loans.append(P07ExpeditionBags.slot_of(b))
	loans.sort()
	t.eq(loans, ["A", "B", "C"], "借包照在（凭标记，不看开关）")
	f2.run.force_extract()
	f2.resume()
	var back := f2.meta.board
	var kept: Array = []
	if back != null:
		for b in back.bags():
			if P07ExpeditionBags.is_loan(b):
				kept.append(P07ExpeditionBags.slot_of(b))
	t.eq(kept, ["A"], "空借包 B、C 收回，A 垫着小刀")
	f2.meta.store_all()
	var leaked := 0
	for it in f2.meta.rack.items() + f2.meta.warehouse.items():
		if P07ExpeditionBags.is_loan(it):
			leaked += 1
	t.eq(leaked, 0, "借包不进包架仓库")
	f2.new_run()
	var s2 = g2.base()
	for i in s2._chapters.size():
		if s2._chapters[i].id == &"free_mode":
			s2.choose_chapter(i)
	_pick(s2, &"brutus")
	var tk := H.new(f2).confirm(s2)
	t.eq([tk["on"], tk["slots"], _trips(f2, "brutus")], [false, [], 1], "下一趟：不借，趟数仍 1")
	_free(g2)
	Formal.FlowSupport.cleanup(PREFIX)


static func frame_own_same(t: TestCase, root: Window) -> void:
	t.begin("MOD-16 A2 · 同款自有：旧档首赠的皮革包换上 A，出发只记 B、C；自有包没有借包标记")
	var got := _setup(root, &"marcus", true, true)
	var g: Node = got[0]
	var flow: GameFlow = got[1]
	var setup = got[2]
	var host := H.new(flow)
	var eff := host.eff_for(setup.character(), setup.chapter())
	var own := P07ExpeditionBags.own_for(flow.meta, setup.board, "A")
	t.check(own != null, "包架里有同款皮革包")
	if own == null:
		_free(g)
		return
	t.check(bool(R.step(eff, setup.board, setup.character(), flow.meta, flow.items, setup.loans_off(), "swap", ["A", own.uid])["ok"]), "换自有")
	var r := host.submit(setup, host.confirm(setup), _go(setup))
	t.eq([r["ok"], r["record"].get("slots")], [true, ["B", "C"]], "出发只记 B、C")
	var at := own.origin
	var mine: Array = []
	if flow.run != null:     # 入局时 uid 重排，按位置和定义认
		for b in flow.run.board.bags():
			if (b as ItemInstance).origin == at and (b as ItemInstance).def.id == &"bag_leather":
				mine.append(b)
	t.check(mine.size() == 1 and not P07ExpeditionBags.is_loan(mine[0]), "自有皮革包随身带走（%s），不带借包标记" % at)
	_free(g)
	Formal.FlowSupport.cleanup(PREFIX)
