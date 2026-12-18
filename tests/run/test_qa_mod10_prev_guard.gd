## QA-Entrust-Coverage#decision-266-295 · MOD-266：局外档从 `.prev` 读进来（主档坏、`.prev` 是唯一能读的一份）之后，
## 迁移、首次主动保存或回菜单、失败后的重试都不把坏主档轮换到 `.prev`；新主档落盘并读回核对成功后才恢复常规轮换。
## 照检验线 q266 的构造：999 金、一把匕首、仓库三张券 + 券袋一张；迁移标记缺全部 / 仅 MIGRATED / 仅 TEMPLES / 齐全；
## 正常、回退、阻写（目录占住 .tmp）三组，入槽、回菜单、解阻后两次冷启动。另测切位隔离与 AtomicFile 本身。
extends RefCounted

const ROOT := "user://qa_mod10_prev_guard"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _obj(db: ItemDatabase, m: MetaState, id: StringName, n: int) -> ItemInstance:
	var it := ItemInstance.create(db.get_def(id))
	it.uid = m.allocate_uid()
	if n > 1:
		it.state[ItemInstance.STACK_KEY] = n
	return it


static func _assets(m: MetaState) -> Array:
	var a: Array = []
	for g in m.warehouse.pages:
		for it in g.items():
			a.append([(it as ItemInstance).uid, String((it as ItemInstance).def.id), (it as ItemInstance).stack_count()])
	a.sort()
	return [m.funds, a, m.tickets.duplicate()]


static func _hash(p: String) -> String:
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(p)):
		return "dir"
	return FileAccess.get_sha256(p) if FileAccess.file_exists(p) else "-"


static func _readable(db: ItemDatabase, rules: MetaRules, p: String) -> bool:
	return FileAccess.file_exists(p) and MetaSave.from_text(FileAccess.get_file_as_string(p), db, rules) != null


static func _flow(db: ItemDatabase, rules: MetaRules, dir: String) -> GameFlow:
	var f := GameFlow.new(db)
	f.meta_rules = rules
	f.slots = SaveSlots.new(dir)
	f.slots.ensure_dir(1)
	return f


static func _wipe(dir: String) -> void:
	for n in [1, 2]:
		var d := "%s/%d" % [dir, n]
		var full := ProjectSettings.globalize_path(d)
		var da := DirAccess.open(full)
		if da == null:
			continue
		for x in da.get_directories():
			DirAccess.remove_absolute(full + "/" + x)
		for x in da.get_files():
			DirAccess.remove_absolute(full + "/" + x)
		DirAccess.remove_absolute(full)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir))


## 落一份合成档；mode bad / blocked：好的一份在 .prev，主档写成 null；blocked 再用目录占住 .tmp。回好档的哈希
static func _seed(db: ItemDatabase, rules: MetaRules, p: String, mode: String, flags: int) -> String:
	var m := MetaState.new(rules)
	m.funds = 999
	m.warehouse.try_add(_obj(db, m, &"knife", 1), true)
	m.warehouse.try_add(_obj(db, m, &"ticket_standard", 3), true)
	m.add_ticket(&"ticket_standard", 1)
	if flags & 1:
		m.set_flag(Pantheon.MIGRATED)
	if flags & 2:
		m.set_flag(Pantheon.TEMPLES_MIGRATED)
	var at := p if mode == "good" else AtomicFile.prev_path(p)
	MetaSave.write(m, at)
	if mode != "good":
		var bad := FileAccess.open(p, FileAccess.WRITE)
		bad.store_string("null")
		bad.close()
	if mode == "blocked":
		DirAccess.make_dir_absolute(ProjectSettings.globalize_path(AtomicFile.tmp_path(p)))
	return _hash(at)


static func run_matrix(t: TestCase) -> void:
	var db := _db()
	var rules := GameFlow.load_meta_rules()
	var want := [999, [[1, "knife", 1]], {"ticket_standard": 4}]     # 宿主读档把仓库里的券收进券夹，共四张
	for mode in ["good", "bad", "blocked"]:
		for flags in [0, 1, 2, 3]:
			var tag := "%s/%d" % [mode, flags]
			var dir := "%s_%s%d" % [ROOT, mode, flags]
			_wipe(dir)
			var f := _flow(db, rules, dir)
			var p := f.slots.meta_path(1)
			var prev := AtomicFile.prev_path(p)
			var good := _seed(db, rules, p, mode, flags)
			var main0 := _hash(p)
			var migrates: bool = int(flags) != 3
			f.use_slot(1)
			t.eq(_assets(f.meta), want, tag + ": assets after load")
			t.eq(f.prev_guard, mode == "bad" and not migrates or mode == "blocked", tag + ": guard after load")
			match mode:
				"good":
					t.eq(_hash(prev), main0 if migrates else "-", tag + ": normal rotation unchanged")
				"bad":
					t.eq(_hash(prev), good, tag + ": the readable .prev survives the load")
					t.eq(_readable(db, rules, p), migrates, tag + ": migration wrote a readable main" if migrates else tag + ": no write yet, main still bad")
				"blocked":
					t.eq([_hash(p), _hash(prev), _hash(AtomicFile.tmp_path(p))], [main0, good, "dir"], tag + ": write blocked, files untouched")
			var mid := _hash(p)
			f.to_main_menu()
			t.check(_readable(db, rules, prev), tag + ": .prev still readable after menu save")
			match mode:
				"good":
					t.eq(_hash(prev), mid, tag + ": menu save rotates as before")
				"bad":
					t.check(_readable(db, rules, p), tag + ": main readable after menu save")
					t.eq(_hash(prev), mid if migrates else good, tag + ": rotation only after a verified write")
					t.check(not f.prev_guard, tag + ": guard released after the verified write")
				"blocked":
					t.eq([_hash(p), _hash(prev), f.prev_guard], [main0, good, true], tag + ": retry blocked, guard kept")
			if mode == "blocked":
				DirAccess.remove_absolute(ProjectSettings.globalize_path(AtomicFile.tmp_path(p)))
			for boot in 2:
				var g := _flow(db, rules, dir)
				g.use_slot(1)
				var at := "%s boot %d" % [tag, boot + 1]
				t.eq(_assets(g.meta), want, at + ": assets")
				t.eq([g.meta.flag(Pantheon.MIGRATED) != 0, g.meta.flag(Pantheon.TEMPLES_MIGRATED) != 0, g.meta.migration_log.size()], [true, true, 0], at + ": migrated once")
				t.check(_readable(db, rules, prev), at + ": .prev readable")
				if mode == "blocked" and boot == 0:
					t.eq(_hash(prev), good, at + ": first write after unblocking keeps the old .prev")
					g.to_main_menu()
				if mode == "blocked" and boot == 1:
					t.eq([_readable(db, rules, p), g.prev_guard], [true, false], at + ": main restored, back to normal")
			_wipe(dir)


static func run_slot_isolation(t: TestCase) -> void:
	var db := _db()
	var rules := GameFlow.load_meta_rules()
	var dir := ROOT + "_slots"
	_wipe(dir)
	var f := _flow(db, rules, dir)
	f.slots.ensure_dir(2)
	var p1 := f.slots.meta_path(1)
	var p2 := f.slots.meta_path(2)
	var good1 := _seed(db, rules, p1, "bad", 3)
	_seed(db, rules, p2, "good", 3)
	f.use_slot(1)
	t.check(f.prev_guard, "slot 1 read from .prev: guarded")
	f.use_slot(2)
	t.check(not f.prev_guard, "slot 2 normal: not guarded")
	var main2 := _hash(p2)
	t.check(f.save_meta(), "slot 2 save")
	t.eq(_hash(AtomicFile.prev_path(p2)), main2, "slot 2 rotates normally")
	t.eq(_hash(AtomicFile.prev_path(p1)), good1, "slot 1 .prev untouched by slot 2")
	f.use_slot(1)
	t.check(f.prev_guard, "back to slot 1: guarded again")
	t.check(f.save_meta(), "slot 1 first save")
	t.eq([_hash(AtomicFile.prev_path(p1)), _readable(db, rules, p1), f.prev_guard], [good1, true, false], "slot 1: .prev kept, main readable, guard released")
	_wipe(dir)


static func run_atomic(t: TestCase) -> void:
	var dir := ROOT + "_atomic"
	_wipe(dir)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir + "/1"))
	var p := dir + "/1/a.json"
	AtomicFile.write(p, "one")
	AtomicFile.write(p, "two")
	t.eq([FileAccess.get_file_as_string(p), FileAccess.get_file_as_string(AtomicFile.prev_path(p))], ["two", "one"], "default: rotates")
	t.eq(AtomicFile.write(p, "three", true), OK, "keep_prev write ok")
	t.eq([FileAccess.get_file_as_string(p), FileAccess.get_file_as_string(AtomicFile.prev_path(p)), FileAccess.file_exists(AtomicFile.tmp_path(p))],
		["three", "one", false], "keep_prev: main replaced, .prev kept, no .tmp left")
	t.check(MetaSave.verified(p, "three") == false, "verified needs a JSON object")
	AtomicFile.write(p, "{\"a\": 1}", true)
	t.eq([MetaSave.verified(p, "{\"a\": 1}"), MetaSave.verified(p, "{\"a\": 2}")], [true, false], "verified compares the bytes")
	AtomicFile.remove(p)
	_wipe(dir)
