## QA-Entrust-Coverage#decision-364：战斗归档按写入次序保留最新完整场次；同一秒后缀跨十、旧主干腾空不倒置；
## 只数、只删认得出的归档（名字合格且三份齐全），来源不明的文件不计场次、不删不覆盖；写入失败不挤掉上一份有效归档。
## 全在 user://test_qa364/ 下的临时目录里写，不碰默认目录与真实档
extends RefCounted

const ROOT := "user://test_qa364"
const INFO := {"run_seed": 7, "node": 1, "chapter": "free_mode", "enemy": "raider"}


static func _wipe(dir: String) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		_wipe(dir.path_join(sub))
	for f in d.get_files():
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


static func _dir(name: String) -> String:
	var d := ROOT.path_join(name)
	_wipe(d)
	DirAccess.make_dir_recursive_absolute(d)
	return d


static func _put(path: String, text := "QA-364-only") -> String:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	return FileAccess.get_sha256(path)


## 写第 i 场（时长 i 秒），等写完；返回 [路径, 回调次数]
static func _battle(dir: String, i: int, keep: int) -> Array:
	var r := BattleResult.new()
	r.duration = i * StatMath.ONE
	r.winner = 0
	r.log.append(BattleEvent.make(BattleEvent.BATTLE_START, 0, -1))
	var calls := [0]
	var p := BattleTraceWriter.write(BattleTrace.new(), r, INFO, dir, keep, func(_res, _head) -> void: calls[0] += 1)
	BattleTraceWriter.flush()
	return [p, calls[0]]


## 一份有效归档的样本：真实写一场到草稿目录，读出三份内容（[base] 路径不带扩展名）
static func _sample() -> Dictionary:
	var d := _dir("sample")
	var w := _battle(d, 1, 1)
	var out := {}
	for ext in BattleArchive.EXTS:
		out[ext] = FileAccess.get_file_as_string(String(w[0]) + String(ext))
	_wipe(d)
	return out


## 用样本内容在 [param dir] 里摆一份有效归档，主干 [param stem]
static func _valid(dir: String, stem: String, sample: Dictionary) -> void:
	for ext in BattleArchive.EXTS:
		_put(dir.path_join(stem + String(ext)), String(sample[ext]))


static func _whole(p: String) -> bool:
	if p == "":
		return false
	for ext in BattleArchive.EXTS:
		if not FileAccess.file_exists(p + String(ext)):
			return false
	return true


## 留下的场次（写入次序），用时长认第几场
static func _kept(dir: String) -> Array:
	var out := []
	for stem in BattleArchive.archives(dir):
		var r := BattleArchive.load_replay(dir.path_join(stem + BattleArchive.REPLAY_EXT))
		out.append(roundi(StatMath.to_float(int(r.get("result", {}).get("duration", 0)))))
	return out


static func run_order_keys(t: TestCase) -> void:
	t.begin("qa364_order_keys")
	var sample := _sample()
	var d := _dir("order")
	for s in ["20261219-012027_7_n1_free_mode_raider", "20261219-012027_7_n1_free_mode_raider-9", "20261219-012027_7_n1_free_mode_raider-10",
			"20261219-012026_7_n1_free_mode_raider-12", "20261219-012027_7_n1_free_mode_wolf-2"]:
		_valid(d, s, sample)
	_put(d.path_join("20261219-012027_7_n1_free_mode_raider-11.txt"))     # 缺件：不算场次
	_put(d.path_join("0000_notes.txt"))
	for ext in BattleArchive.EXTS:
		_put(d.path_join("20200101-010101_notes" + String(ext)))     # 时间开头但不是归档格式
		_put(d.path_join("20261219-012027_7_n1_free_mode_raider-13" + String(ext)))     # 名字合格、三份齐，但回放不是本版格式
	_valid(d, "20200101-010101_copy", sample)     # 内容是有效回放，但名字不是归档格式（另存的副本）
	t.eq(BattleArchive.archives(d), ["20261219-012026_7_n1_free_mode_raider-12", "20261219-012027_7_n1_free_mode_raider",
		"20261219-012027_7_n1_free_mode_wolf-2", "20261219-012027_7_n1_free_mode_raider-9", "20261219-012027_7_n1_free_mode_raider-10"],
		"先比时间再比后缀数字，-10 在 -9 之后；缺件与笔记不算")
	_wipe(d)


static func run_three_keep_two(t: TestCase) -> void:
	t.begin("qa364_three_keep_two")
	var d := _dir("three")
	for i in range(1, 4):
		var w := _battle(d, i, 2)
		t.check(_whole(w[0]), "第 %d 场三件套齐" % i)
		t.eq(w[1], 1, "第 %d 场回调一次" % i)
	t.eq(_kept(d), [2, 3], "三场留二：第 2、3 场")
	t.eq(DirAccess.get_files_at(d).size(), 6, "剩两场六个文件")
	_wipe(d)


static func run_ten_then_one(t: TestCase) -> void:
	t.begin("qa364_ten_then_one")
	var d := _dir("ten")
	var last := ""
	for i in range(1, 11):
		var w := _battle(d, i, 10)
		t.check(_whole(w[0]), "第 %d 场三件套齐" % i)
		t.eq(w[1], 1, "第 %d 场回调一次" % i)
		last = w[0]
	t.eq(_kept(d), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10], "先留十场，按写入次序")
	t.eq(BattleArchive.prune(d, 1), 9, "清到一场删 9 场")
	t.eq(_kept(d), [10], "留第 10 场")
	t.check(_whole(last), "第 10 场的返回路径三件套都在")
	t.eq(DirAccess.get_files_at(d).size(), 3, "只剩三个文件")
	_wipe(d)


static func run_every_keep_one(t: TestCase) -> void:
	t.begin("qa364_every_keep_one")
	var d := _dir("every")
	var seen := {}
	for i in range(1, 11):
		var w := _battle(d, i, 1)
		t.check(not seen.has(w[0]), "第 %d 场不复用腾空的主干" % i)
		seen[w[0]] = true
		t.check(_whole(w[0]), "第 %d 场返回路径三件套都在" % i)
		t.eq(w[1], 1, "第 %d 场回调一次" % i)
		t.eq(_kept(d), [i], "逐场留一：留第 %d 场" % i)
	t.eq(DirAccess.get_files_at(d).size(), 3, "只剩三个文件")
	_wipe(d)


static func run_foreign_files(t: TestCase) -> void:
	t.begin("qa364_foreign_files")
	# 混放笔记：上限二连写三场，笔记字节不变、不算场次
	var d := _dir("notes")
	var note := d.path_join("0000_notes.txt")
	var h := _put(note)
	for i in range(1, 4):
		_battle(d, i, 2)
		t.eq(FileAccess.get_sha256(note) if FileAccess.file_exists(note) else "absent", h, "第 %d 场后笔记还在、字节不变" % i)
	t.eq(_kept(d), [2, 3], "笔记不占名额：留第 2、3 场")
	_wipe(d)
	# 只有同名文本：选名避开，不覆盖；上限一逐场写也不删它
	d = _dir("clash")
	var lone := d.path_join(BattleArchive.new_stem(d, INFO) + BattleArchive.TEXT_EXT)
	h = _put(lone)
	for i in range(1, 4):
		var w := _battle(d, i, 1)
		t.check(w[0] + BattleArchive.TEXT_EXT != lone, "第 %d 场不写进已有同名文本" % i)
		t.eq(FileAccess.get_sha256(lone) if FileAccess.file_exists(lone) else "absent", h, "第 %d 场后同名文本字节不变" % i)
		t.eq(_kept(d), [i], "第 %d 场留最新" % i)
	_wipe(d)
	# 模拟命名（不是归档格式）：不算场次、清理不动
	d = _dir("fake")
	for i in range(1, 11):
		_put(d.path_join("stamp" + ("-%d" % i if i > 1 else "") + ".txt"))
	t.eq(BattleArchive.prune(d, 1), 0, "来源不明的文本不计、不删")
	t.eq(DirAccess.get_files_at(d).size(), 10, "十个模拟文本都在")
	_wipe(d)
	# 同名目录：选名避开
	d = _dir("dirclash")
	var stem := BattleArchive.new_stem(d, INFO)
	DirAccess.make_dir_recursive_absolute(d.path_join(stem + BattleArchive.REPLAY_EXT))
	t.check(BattleArchive.new_stem(d, INFO) != stem, "同名目录也避开")
	_wipe(d)


## 检验线 r2 退回例：主干 20200101-010101_notes 的三种同名扩展文件，写一场留一后都在、字节不变
static func run_notes_triple(t: TestCase) -> void:
	t.begin("qa364_notes_triple")
	var d := _dir("triple")
	var hashes := {}
	for ext in BattleArchive.EXTS:
		hashes[ext] = _put(d.path_join("20200101-010101_notes" + String(ext)))
	for i in range(1, 3):
		var w := _battle(d, i, 1)
		t.check(_whole(w[0]), "第 %d 场三件套齐" % i)
		t.eq(_kept(d), [i], "第 %d 场后只留这一场" % i)
		for ext in BattleArchive.EXTS:
			var p := d.path_join("20200101-010101_notes" + String(ext))
			t.eq(FileAccess.get_sha256(p) if FileAccess.file_exists(p) else "absent", hashes[ext], "第 %d 场后 notes%s 字节不变" % [i, ext])
	t.eq(DirAccess.get_files_at(d).size(), 6, "三份笔记 + 一场归档")
	# 名字合格、三份齐，但回放内容不是本版格式：不算、不删
	var e := _dir("garbage")
	var bad := "20200101-010101_7_n1_free_mode_raider"
	for ext in BattleArchive.EXTS:
		_put(e.path_join(bad + String(ext)))
	_battle(e, 1, 1)
	t.eq(_kept(e), [1], "内容不对的不算场次")
	t.check(FileAccess.file_exists(e.path_join(bad + BattleArchive.REPLAY_EXT)), "内容不对的不删")
	_wipe(d)
	_wipe(e)


## 检验线 r3 退回例：名字合格、三份齐、回放末尾也是 `"version":1,"when":"…"}`，但 load_replay 读不出 ——
## 不算场次、写一场留一后三件都在且字节不变；开发工具的列表也不列。对照：同名主干换成有效回放就照常计数、照常清理
const SAME_TAIL := [
	"{\"notes\":\"meeting\",\"version\":1,\"when\":\"today\"}",
	"{\"result\":5,\"version\":1,\"when\":\"today\"}",
	"{\"result\":[1,2],\"version\":1,\"when\":\"today\"}",
	"QA-364-only {\"version\":1,\"when\":\"today\"}",
	"[{\"version\":1,\"when\":\"today\"}",
]


static func run_same_tail_unreadable(t: TestCase) -> void:
	t.begin("qa364_same_tail_unreadable")
	var stem := "20200101-010103_7_n1_free_mode_raider"
	for k in SAME_TAIL.size():
		var d := _dir("tail%d" % k)
		var hashes := {}
		for ext in BattleArchive.EXTS:
			var text := String(SAME_TAIL[k]) if ext == BattleArchive.REPLAY_EXT else "QA-364-only"
			hashes[ext] = _put(d.path_join(stem + String(ext)), text)
		var rp := d.path_join(stem + BattleArchive.REPLAY_EXT)
		t.check(BattleArchive.load_replay(rp).is_empty(), "样本 %d：load_replay 读不出" % k)
		t.eq(BattleArchive.archives(d), [] as Array[String], "样本 %d：不算场次" % k)
		t.eq(BattleArchive.prune(d, 0), 0, "样本 %d：上限零也不删" % k)
		for i in range(1, 3):
			var w := _battle(d, i, 1)
			t.check(_whole(w[0]), "样本 %d 第 %d 场三件套齐" % [k, i])
			t.eq(_kept(d), [i], "样本 %d 第 %d 场后只留这一场" % [k, i])
			for ext in BattleArchive.EXTS:
				var p := d.path_join(stem + String(ext))
				t.eq(FileAccess.get_sha256(p) if FileAccess.file_exists(p) else "absent", hashes[ext], "样本 %d 第 %d 场后外来%s字节不变" % [k, i, ext])
		var listed := []
		for row in BattleArchive.list(d):
			listed.append(String(row["stem"]))
		t.check(not listed.has(stem), "样本 %d：开发工具列表也不列" % k)
		t.eq(listed.size(), 1, "样本 %d：列表只有新写的一场" % k)
		_wipe(d)
	# 对照：同一主干放有效旧回放 → 计数、读得回来、按次序清理
	var sample := _sample()
	var c := _dir("tail_ok")
	_valid(c, stem, sample)
	t.eq(BattleArchive.archives(c), [stem] as Array[String], "对照：有效旧回放算一场")
	t.check(not BattleArchive.load_replay(c.path_join(stem + BattleArchive.REPLAY_EXT)).is_empty(), "对照：读得回来")
	_battle(c, 4, 1)
	t.eq(_kept(c), [4], "对照：写一场留一，旧回放被清理")
	t.check(not FileAccess.file_exists(c.path_join(stem + BattleArchive.REPLAY_EXT)), "对照：旧回放三件一起删")
	t.eq(DirAccess.get_files_at(c).size(), 3, "对照：只剩新写的一场")
	_wipe(c)


## 可读旧归档对照：先前真实写出的归档（含跨秒的旧时间）照样算场次、按写入次序清理；读得回来
static func run_readable_old(t: TestCase) -> void:
	t.begin("qa364_readable_old")
	var sample := _sample()
	var d := _dir("old")
	_valid(d, "20200101-010101_7_n1_free_mode_raider", sample)
	_valid(d, "20200101-010101_7_n1_free_mode_raider-2", sample)
	t.eq(BattleArchive.archives(d).size(), 2, "旧归档认得出")
	t.check(not BattleArchive.load_replay(d.path_join("20200101-010101_7_n1_free_mode_raider-2" + BattleArchive.REPLAY_EXT)).is_empty(), "旧归档读得回来")
	var w := _battle(d, 5, 2)
	t.eq(BattleArchive.archives(d), ["20200101-010101_7_n1_free_mode_raider-2", String(w[0]).get_file()], "留二：旧的第二份 + 新写的")
	_battle(d, 6, 2)
	t.eq(_kept(d), [5, 6], "再写一场：旧归档按次序清掉")
	t.eq(DirAccess.get_files_at(d).size(), 6, "只剩两场")
	_wipe(d)


static func run_failed_write_keeps_previous(t: TestCase) -> void:
	t.begin("qa364_failed_write_keeps_previous")
	var d := _dir("fail")
	var first := _battle(d, 1, 1)
	t.check(_whole(first[0]), "第 1 场完整")
	# 第 2 场的文字稿写不了（同名位置是个目录）：直接走工作线程那一段
	var base := d.path_join(BattleArchive.new_stem(d, INFO))
	DirAccess.make_dir_recursive_absolute(base + BattleArchive.TEXT_EXT)
	var r := BattleResult.new()
	r.duration = 2 * StatMath.ONE
	r.log.append(BattleEvent.make(BattleEvent.BATTLE_START, 0, -1))
	BattleTraceWriter._write_files(BattleTrace.new(), r, INFO, "x", base, d, 1)
	t.check(_whole(first[0]), "写失败的那场没挤掉第 1 场")
	t.eq(_kept(d), [1], "缺件的不算场次")
	var third := _battle(d, 3, 1)
	t.eq(_kept(d), [3], "下一场正常写完后留最新")
	t.check(FileAccess.file_exists(base + BattleArchive.TRACE_EXT), "缺件的那份来源不明，不删")
	t.check(not FileAccess.file_exists(first[0] + BattleArchive.REPLAY_EXT), "第 1 场按上限清掉")
	t.check(_whole(third[0]), "第 3 场完整")
	_wipe(d)
	# 目录位置被文件占着：返回路径不算成功，零回调、零产物，阻挡文件字节不变
	d = _dir("obstruct")
	var block := d.path_join("file")
	var h := _put(block)
	var w := _battle(block, 1, 1)
	t.eq(w[1], 0, "零回调")
	t.check(not _whole(w[0]), "没有三件套")
	t.eq(FileAccess.get_sha256(block), h, "阻挡文件字节不变")
	_wipe(d)


static func run_default_cap(t: TestCase) -> void:
	t.begin("qa364_default_cap_200")
	t.eq(BattleArchive.KEEP, 200, "默认上限不变")
	var sample := _sample()
	var d := _dir("cap")
	for i in BattleArchive.KEEP - 1:
		_valid(d, "20200101-%06d_1_n0_c_e" % i, sample)
	var note := d.path_join("readme.txt")
	var h := _put(note)
	var a := _battle(d, 1, BattleArchive.KEEP)
	t.eq(BattleArchive.archives(d).size(), 200, "到 200 场不删")
	t.check(FileAccess.file_exists(d.path_join("20200101-000000_1_n0_c_e" + BattleArchive.REPLAY_EXT)), "最旧的还在")
	var b := _battle(d, 2, BattleArchive.KEEP)
	t.eq(BattleArchive.archives(d).size(), 200, "超过一场后仍 200")
	t.check(not FileAccess.file_exists(d.path_join("20200101-000000_1_n0_c_e" + BattleArchive.REPLAY_EXT)), "删的是最旧一场")
	t.check(_whole(a[0]) and _whole(b[0]), "两场新写的都在")
	t.eq(FileAccess.get_sha256(note), h, "混放笔记字节不变")
	t.eq(DirAccess.get_files_at(d).size(), 601, "200 场 × 3 + 笔记")
	_wipe(d)
	_wipe(ROOT)
