## MOD-266：旧档散落券在正式读档（GameFlow.use_slot → SaveSlots.open）时归集。
## 读的时候不收（from_dict 不写盘、不预收）；读完核过（主文件、当前版本、这一位）才按实际拿出来的入账，有变化写局外一次；
## 写失败原件原位、券夹原余额、盘上原样，下次读档再试；仅 .prev 可用、新版本档都不收不写；不同档位互不碰；
## 没收全时读档提示说一句（中英）；其他调用者（MetaSave.read 默认）照旧在读时收
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Q228 := preload("res://tests/meta/test_mod_228_ticket_recovery.gd")
const PREFIX := "mod_266_tickets"
const ROOT := "user://mod_266_slots"


static func _flow() -> GameFlow:
	var f := Support.flow(TestSupport.load_content("free_mode", ["loadouts", "characters"]), PREFIX, 0.0)
	f.slots = SaveSlots.new(ROOT)
	return f


static func _clean() -> void:
	var s := SaveSlots.new(ROOT)
	for n in range(1, SaveSlots.COUNT + 1):
		s.remove(n)
	Support.cleanup(PREFIX)


static func _md5(p: String) -> String:
	return FileAccess.get_md5(p) if FileAccess.file_exists(p) else ""


## 盘上读回（不收），看券夹与散落的券
static func _disk(path: String) -> Array:
	var m := MetaSave.read(Q228.db(), path, GameFlow.load_meta_rules(), [], null, false)
	if m == null:
		return []
	return [m.tickets.duplicate(), Q228.placed(m), m.board != null]


## 旧档（万神院迁移已做过：免得读档时那条迁移另写一次局外，混进写次数）
static func _old(board: GridInventory = null) -> MetaState:
	return _done(Q228.old_meta(board))


static func _done(m: MetaState) -> MetaState:
	m.set_flag(Pantheon.MIGRATED)
	m.set_flag(Pantheon.TEMPLES_MIGRATED)
	return m


static func _write_old(n: int, m: MetaState) -> String:
	var s := SaveSlots.new(ROOT)
	s.ensure_dir(n)
	var p := s.meta_path(n)
	MetaSave.write(m, p)
	return p


static func run_collect_once(t: TestCase) -> void:
	t.begin("MOD-266 · 正式读档归集：三摞制式（3、1、2，非正摞）一摞精锐收进券夹，写一次；再读两轮无变化不写；净增 = 实物减少")
	_clean()
	var p := _write_old(2, _old())
	var f := _flow()
	f.use_slot(2)
	t.eq([f.meta.ticket_count(&"ticket_standard"), f.meta.ticket_count(&"ticket_elite"), Q228.placed(f.meta)], [7, 2, {}], "券夹 1 + 6 制式、2 精锐，散落的没了")
	t.eq([f.last_ticket_pocket.get("state", ""), f.ticket_pocket_writes], ["ok", 1], "收全，写一次")
	t.eq(_disk(p), [{"ticket_standard": 7, "ticket_elite": 2}, {}, true], "盘上：券夹已记，没有散落的券，棋盘（还有刀）还在")
	var md5 := _md5(p)
	for round_ in 2:
		var g := _flow()
		g.use_slot(2)
		t.eq([g.last_ticket_pocket, g.ticket_pocket_writes, g.meta.ticket_count(&"ticket_standard"), _md5(p)], [{}, 0, 7, md5],
			"第 %d 轮读回：没有可收的，不写，余额不变" % (round_ + 1))
	t.eq(f.ticket_pocket_notice(), "", "收全了不提示")
	_clean()


static func run_last_item(t: TestCase) -> void:
	t.begin("MOD-266 · 带回来的棋盘上只剩一摞券：收走后棋盘清空收起，盘上也没有棋盘")
	_clean()
	var m := _done(MetaState.new(GameFlow.load_meta_rules()))
	m.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	m.board.try_add(Q228.item(m, &"ticket_elite", 1))
	var p := _write_old(1, m)
	var f := _flow()
	f.use_slot(1)
	t.eq([f.meta.board, f.meta.ticket_count(&"ticket_elite")], [null, 1], "最后一件收走：棋盘收起，券夹 1")
	t.eq(_disk(p), [{"ticket_elite": 1}, {}, false], "盘上同样")
	_clean()


static func run_no_change(t: TestCase) -> void:
	t.begin("MOD-266 · 没有散落的券：不写、不提示；文件一字不动")
	_clean()
	var m := _done(MetaState.new(GameFlow.load_meta_rules()))
	m.add_ticket(&"ticket_standard", 2)
	m.warehouse.page(0).try_add(Q228.item(m, &"knife"))
	var p := _write_old(1, m)
	var md5 := _md5(p)
	var f := _flow()
	f.use_slot(1)
	t.eq([f.last_ticket_pocket, f.ticket_pocket_writes, _md5(p), f.meta.ticket_count(&"ticket_standard")], [{}, 0, md5, 2], "原样")
	_clean()


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-266 · 写失败：原件原位、券夹原余额、盘上原样，提示（中英）；撤去故障重读：收进来，只加一次")
	_clean()
	var p := _write_old(2, _old())
	var md5 := _md5(p)
	var held := Q228.block(p)
	var f := _flow()
	f.use_slot(2)
	t.eq([f.last_ticket_pocket.get("state", ""), f.ticket_pocket_writes], ["write_failed", 0], "写不成")
	t.eq([Q228.placed(f.meta), f.meta.ticket_count(&"ticket_standard"), f.meta.ticket_count(&"ticket_elite")],
		[{"ticket_standard": 6, "ticket_elite": 2}, 1, 0], "原件原位，券夹原余额")
	t.eq(_md5(p), md5, "盘上一字不动")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		t.eq([f.ticket_pocket_notice(), f.repair_notice().contains(f.ticket_pocket_notice())], [UiText.t("tickets.write_failed"), true], "%s：读档提示里说一句" % lang)
	UiText.lang = keep
	DirAccess.remove_absolute(held)
	var g := _flow()
	g.use_slot(2)
	t.eq([g.last_ticket_pocket.get("state", ""), g.ticket_pocket_writes, g.meta.ticket_count(&"ticket_standard"), g.meta.ticket_count(&"ticket_elite")],
		["ok", 1, 7, 2], "重读：收进来，只加一次")
	_clean()


static func run_refused(t: TestCase) -> void:
	t.begin("MOD-266 · 拿不出来的那一摞：留在原处、不记账，别的照收照写；提示「有 N 件没收进去」")
	_clean()
	var stuck := Q228.StuckGrid.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	var m := _old(stuck)
	for v in stuck.items():
		if (v as ItemInstance).def.is_ticket():
			stuck.stuck = (v as ItemInstance).uid
	var p := _write_old(2, m)
	var f := _flow()
	f.slot = 2
	f.meta_path = p
	f.meta = m
	f._pocket_tickets({"meta": m, "slot": 2, "backup": "", "newer": 0, "prev_used": false}, 2)
	t.eq([f.last_ticket_pocket.get("state", ""), (f.last_ticket_pocket["refused"] as Array).size(), f.ticket_pocket_writes], ["partial", 1, 1], "部分收：1 摞没收，写一次")
	t.eq([Q228.placed(m), m.ticket_count(&"ticket_standard")], [{"ticket_standard": 2}, 5], "那一摞原样在棋盘，只记拿出来的")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		t.eq(f.ticket_pocket_notice(), UiText.t("tickets.partial") % 1, "%s：提示部分没收" % lang)
	UiText.lang = keep
	_clean()


static func run_prev_newer_slots(t: TestCase) -> void:
	t.begin("MOD-266 · 仅 .prev 可用：不收不写，坏主文件和 .prev 都不被覆盖；新版本档不读不写；不同档位互不碰")
	_clean()
	var s := SaveSlots.new(ROOT)
	var p := _write_old(2, _old())
	MetaSave.write(_old(), p)     # 第二份：上一份 .prev 是同样的旧档
	var bad := FileAccess.open(p, FileAccess.WRITE)
	bad.store_string("{坏")
	bad.close()
	var main0 := _md5(p)
	var prev0 := _md5(AtomicFile.prev_path(p))
	var f := _flow()
	f.use_slot(2)
	t.eq([f.last_ticket_pocket.get("state", ""), f.last_ticket_pocket.get("why", ""), f.ticket_pocket_writes], ["skipped", "prev_used", 0], "用了上一份：不收")
	t.eq([_md5(p), _md5(AtomicFile.prev_path(p))], [main0, prev0], "坏主文件和唯一可用的 .prev 都没被写")
	t.eq(Q228.placed(f.meta), {"ticket_standard": 6, "ticket_elite": 2}, "券原样在仓库与棋盘（读出来能看到）")
	var p3 := _write_old(3, _old())
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(p3))
	raw["version"] = MetaState.SAVE_VERSION + 1
	var nf := FileAccess.open(p3, FileAccess.WRITE)
	nf.store_string(JSON.stringify(raw))
	nf.close()
	var newer0 := _md5(p3)
	var g := _flow()
	g.use_slot(3)
	t.eq([g.newer_slot > 0, g.last_ticket_pocket, g.ticket_pocket_writes, _md5(p3)], [true, {}, 0, newer0], "新版本档：不读、不收、不写")
	_clean()


static func run_two_slots(t: TestCase) -> void:
	t.begin("MOD-266 · 不同档位互不碰：读 1 位只写 1 位，3 位一字不动；再读 3 位才收 3 位")
	_clean()
	var p1 := _write_old(1, _old())
	var p3 := _write_old(3, _old())
	var three0 := _md5(p3)
	var h := _flow()
	h.use_slot(1)
	t.eq([h.ticket_pocket_writes, _md5(p3), _disk(p1)[0]], [1, three0, {"ticket_standard": 7, "ticket_elite": 2}], "读 1 位只写 1 位")
	h.use_slot(3)
	t.eq([h.ticket_pocket_writes, _disk(p3)[0]], [2, {"ticket_standard": 7, "ticket_elite": 2}], "再读 3 位：收 3 位，共写两次")
	_clean()


static func run_other_callers(t: TestCase) -> void:
	t.begin("MOD-266 · 其他调用者照旧：MetaSave.read 默认、MetaState.from_dict 默认在读时收（只改内存，不写盘）")
	_clean()
	var p := _write_old(1, _old())
	var md5 := _md5(p)
	var m := MetaSave.read(Q228.db(), p, GameFlow.load_meta_rules())
	t.eq([m.ticket_count(&"ticket_standard"), Q228.placed(m), _md5(p)], [7, {}, md5], "MetaSave.read 默认：读时收（内存），盘上不动")
	var d := _old().to_dict()
	var m2 := MetaState.from_dict(d, Q228.db(), GameFlow.load_meta_rules())
	t.eq(m2.ticket_count(&"ticket_elite"), 2, "from_dict 默认：照旧收")
	var m3 := MetaState.from_dict(d, Q228.db(), GameFlow.load_meta_rules(), [], null, false)
	t.eq([m3.ticket_count(&"ticket_elite"), Q228.placed(m3)], [0, {"ticket_standard": 6, "ticket_elite": 2}], "pocket = false：不收")
	_clean()
