## MOD-364：异步战斗归档与三份文件的一致性。只在本卡临时目录写合成战斗：同种子同节点两场再第三场（保留上限二）、
## 三份重建对照、回调顺序、三份一并删掉；空输入、路径冲突、重复 flush、无关文件；按写入先后另算该留哪几场
extends RefCounted

const W := preload("res://core/battle/battle_trace_writer.gd")
const A := preload("res://core/battle/battle_archive.gd")
const F := preload("res://core/run/mod_364/mod364_family.gd")
const BT := preload("res://tests/battle/test_battle_trace.gd")


static func _fight(rng_seed: int, node: int = 3, run_seed: int = 5) -> Dictionary:
	var pair := BT._pair(BT._items())
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var trace := BattleTrace.new()
	var r := BattleSim.run(pair[0], pair[1], rng, 60.0, null, trace)
	var info := {"run_seed": run_seed, "chapter": "free_mode", "node": node, "enemy": "raider", "rng_seed": rng_seed, "time_limit": 60,
		"names": [{1: "我%d" % rng_seed}, {1: "敌%d" % rng_seed}], "boards": [{"w": rng_seed}, {}]}
	return {"trace": trace, "result": r, "info": info}


static func _touch(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只照原入口写，不重建；未知键留；存读回一致")
	var dir := F.fresh_dir("cfg")
	var off := F.look([_fight(1)], dir, 5, {Mod364Config.KEY: false})
	t.check(String(off["why"]) == "off" and not off.has("rows") and String(off["bases"][0]) != "", "关：照写、不重建")
	t.check(FileAccess.file_exists(String(off["bases"][0]) + A.REPLAY_EXT), "关时文件照样写出")
	t.eq(String(F.look([], dir, 5, {Mod364Config.KEY: 0})["why"]), "invalid", "写成数字：只停明细")
	var cfg := Mod364Config.from({Mod364Config.KEY: false, "z": 1})
	t.eq(cfg.unknown, {"z": 1}, "未知键原样留")
	t.eq(Mod364Run.restore(JSON.parse_string(JSON.stringify(Mod364Run.save(cfg)))).why(), "off", "存读回：关")
	F.clear(dir)


static func run_three_keep_two(t: TestCase) -> void:
	t.begin("同种子同节点连写两场再第三场，保留二：主干不串场、三份对得上、回调按写入顺序、最旧一场三份一并删")
	var dir := F.fresh_dir("three")
	var fights := [_fight(11), _fight(12), _fight(13)]
	var l := F.look(fights, dir, 2)
	var bases: Array = l["bases"]
	t.check(bases.all(func(b: String) -> bool: return b != ""), "三场都拿到主干")
	t.eq(bases.map(func(b: String) -> String: return b.get_file()).size(), 3, "三个主干")
	var uniq := {}
	for b in bases:
		uniq[b] = true
	t.eq(uniq.size(), 3, "三个主干互不相同（同秒同种子同节点靠 -2、-3 分开）")
	var calls: Array = l["calls"]
	t.eq(calls.map(func(c: Dictionary) -> int: return int(c["index"])), [0, 1, 2], "after 回调按写入顺序")
	for i in 3:
		t.check(int(calls[i]["winner"]) == (fights[i]["result"] as BattleResult).winner and int(calls[i]["duration"]) == (fights[i]["result"] as BattleResult).duration, "第 %d 场回调带的是这一场的结果" % (i + 1))
		t.check(int(calls[i]["stems"]) <= 2, "第 %d 场回调时已滚动删旧（目录 %d 场）" % [i + 1, int(calls[i]["stems"])])
	var rows: Array = l["rows"]
	t.check(not bool(rows[0]["kept"]), "最旧一场三份都删了")
	for ext in A.EXTS:
		t.check(not FileAccess.file_exists(String(bases[0]) + String(ext)), "最旧一场 %s 不在" % ext)
	for i in [1, 2]:
		t.eq(rows[i]["diffs"], [], "第 %d 场三份重建与写入一致（胜方、时长、种子、节点、名字、棋盘、条目、文字稿）%s" % [i + 1, str(rows[i]["diffs"])])
	var fam: Dictionary = l["family"]
	t.eq((fam["complete"] as Array).size(), 2, "目录里两场成套")
	t.eq((fam["partial"] as Dictionary).size(), 0, "没有缺件的")
	t.eq(fam["complete"], l["expect_kept"], "留下的 = 按写入先后最新的两场")
	var r2 := A.load_replay(String(bases[2]) + A.REPLAY_EXT)
	t.eq(String(r2["names"][0][1]), "我13", "回放名字是第三场的")
	t.eq(r2["boards"][0], {"w": 13}, "回放棋盘是第三场的")
	F.clear(dir)


static func run_empty_and_flush(t: TestCase) -> void:
	t.begin("空输入与重复 flush：没有日志或结果不写、不回调；连 flush 两次无事")
	var dir := F.fresh_dir("empty")
	var f := _fight(21)
	var l := F.look([{"trace": null, "result": f["result"], "info": f["info"]}, {"trace": f["trace"], "result": null, "info": f["info"]}], dir, 5)
	t.eq(l["bases"], ["", ""], "两次都回空")
	t.eq(l["calls"], [], "没有回调")
	t.eq((l["family"]["counted"] as Array).size(), 0, "目录里没有文件")
	W.flush()
	W.flush()
	t.eq(W._task, -1, "重复 flush：手上没有在写的")
	var w := F.look([f], dir, 5)
	W.flush()
	t.eq(w["rows"][0]["diffs"], [], "flush 过后再写照常%s" % str(w["rows"][0]["diffs"]))
	t.eq((w["calls"] as Array).size(), 1, "只回调一次")
	F.clear(dir)


static func run_conflicts(t: TestCase) -> void:
	t.begin("路径冲突：已有同名回放 → 加 -2；只有同名 .txt（无关文件）→ 不认重名、被覆盖；目录位置是个文件 → 仍回主干、一份没写、不回调")
	var dir := F.fresh_dir("conflict")
	var f := _fight(31)
	var hit := false
	for _try in 3:
		var stem := A.new_stem(dir, f["info"])
		_touch(dir.path_join(stem + A.REPLAY_EXT), "{}")
		var base := W.write(f["trace"], f["result"], f["info"], dir, 50)
		W.flush()
		if base.get_file().begins_with(stem.left(15)):
			t.eq(base.get_file(), stem + "-2", "已有回放：主干加 -2（%s）" % base.get_file())
			hit = true
			break
	t.check(hit, "同一秒内造出了重名")
	var f2 := _fight(32, 4)
	var over := false
	for _try in 3:
		var stem2 := A.new_stem(dir, f2["info"])
		_touch(dir.path_join(stem2 + A.TEXT_EXT), "无关的笔记")
		var base2 := W.write(f2["trace"], f2["result"], f2["info"], dir, 50)
		W.flush()
		if base2.get_file() == stem2:
			t.check(FileAccess.get_file_as_string(base2 + A.TEXT_EXT) != "无关的笔记", "只有同名 .txt：没加后缀，原文件被覆盖")
			over = true
			break
		DirAccess.remove_absolute(dir.path_join(stem2 + A.TEXT_EXT))
	t.check(over, "同一秒内造出了只有 .txt 的重名")
	var blocker := F.fresh_dir("blocker").path_join("not_a_dir")
	_touch(blocker, "x")
	var called := [0]
	var fb := W.write(f["trace"], f["result"], f["info"], blocker, 5, func(_r: BattleResult, _h: Dictionary) -> void: called[0] += 1)
	W.flush()
	t.check(fb != "", "目录位置是文件：原仍回主干（%s）" % fb.get_file())
	t.check(A.EXTS.all(func(e: String) -> bool: return not FileAccess.file_exists(fb + e)), "三份一份都没写出")
	t.eq(called[0], 0, "写失败不回调")
	F.clear(blocker.get_base_dir())
	F.clear(dir)


static func run_unrelated(t: TestCase) -> void:
	t.begin("无关文件：别的扩展名留着；带 .txt / .jsonl 后缀的也算一场，占保留名额，排在前面的会被当最旧删掉")
	var dir := F.fresh_dir("unrelated")
	_touch(dir.path_join("readme.md"), "留着")
	_touch(dir.path_join("0000_notes.txt"), "排最前")
	_touch(dir.path_join("zzz_notes.txt"), "排最后")
	var l := F.look([_fight(41), _fight(42)], dir, 2)
	var fam: Dictionary = l["family"]
	t.check((fam["unrelated"] as Array).has("readme.md"), "readme.md 留着、不算场次")
	t.check(not FileAccess.file_exists(dir.path_join("0000_notes.txt")), "0000_notes.txt 被当最旧一场删了")
	t.check(FileAccess.file_exists(dir.path_join("zzz_notes.txt")), "zzz_notes.txt 排在最新，占了一个名额")
	t.check((fam["odd_stems"] as Array).has("zzz_notes"), "不是原文件名样子的主干标出来")
	t.check(not bool(l["rows"][0]["kept"]) and bool(l["rows"][1]["kept"]), "真战斗只剩最新一场（另一个名额给了 zzz_notes）")
	t.eq(l["expect_kept"].size(), 2, "按写入先后本该留两场真战斗")
	F.clear(dir)


static func run_suffix_order(t: TestCase) -> void:
	t.begin("同秒十场以上：-10 按文件名排在 -2 前面，原滚动删旧会删掉较新的 -10；按写入先后该留 -10")
	var dir := F.fresh_dir("suffix")
	var stem := "20260101-000000_5_n3_free_mode_raider"
	var order: Array = [stem]
	for k in range(2, 11):
		order.append("%s-%d" % [stem, k])
	for s in order:
		for ext in A.EXTS:
			_touch(dir.path_join(String(s) + String(ext)), "{}")
	t.eq(A.prune(dir, 1), 9, "原：删 9 场")
	var left := A.stems(dir)
	t.eq(left, [stem + "-9"], "原按文件名留下 -9（%s）" % str(left))
	t.eq(F.keep_by_order(order, 1), [stem + "-10"], "按写入先后该留 -10")
	F.clear(dir)


static func run_default_dir_untouched(t: TestCase) -> void:
	t.begin("默认目录不碰：本卡写的都在 user://mod364 下")
	var before := A.stems(A.DIR)
	var dir := F.fresh_dir("default")
	F.look([_fight(51)], dir, 5)
	t.eq(A.stems(A.DIR), before, "默认目录场次没变")
	t.check(dir.begins_with(F.ROOT), "写在本卡目录")
	F.clear(dir)
	DirAccess.remove_absolute(F.ROOT)
