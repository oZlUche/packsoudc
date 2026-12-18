## MOD-178：科技目标追踪与结算提示分离（真 GameFlow，隔离局外档 / 存档位；真科技表）。
extends RefCounted

const Q := preload("res://core/run/mod_178/mod178_tech_target.gd")
const S := preload("res://tests/run/flow_support.gd")
const T110 := preload("res://tests/meta/test_tech.gd")
const PREFIX := "mod178_"
const ROOT := "user://test_mod178_slots"


static func flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := S.flow(c, PREFIX + tag)
	S.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.chapters = GameFlow.load_chapters()
	MetaSave.write(f.meta, f.meta_path)
	return f


## 数 changed：返回一个盒子 [n]
static func count(f: GameFlow) -> Array:
	var box := [0]
	f.meta.changed.connect(func() -> void: box[0] += 1)
	return box


static func disk(c: TestSupport.Content, f: GameFlow) -> StringName:
	var m := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	return m.tracked_tech if m != null else &"?"


## 局外写不进去：meta.json 占成目录（读的时候走 .prev）
static func block(path: String) -> String:
	var held := ProjectSettings.globalize_path(path)
	var text := FileAccess.get_file_as_string(path)
	var w := FileAccess.open(AtomicFile.prev_path(path), FileAccess.WRITE)     # 直接写，不留 .prev.prev
	w.store_string(text)
	w.close()
	DirAccess.remove_absolute(held)
	DirAccess.make_dir_recursive_absolute(held)
	return held


static func unblock(held: String) -> void:
	DirAccess.remove_absolute(held)
	DirAccess.rename_absolute(held + AtomicFile.PREV, held)


static func wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		wipe(path.path_join(d))
	for x in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(x))
	DirAccess.remove_absolute(path)


static func run_choose(t: TestCase) -> void:
	t.begin("MOD-178 · 写目标：切换 / 设为 / 清除；同项再选、换项、无效项；盘上值与 changed 次数")
	var c := TestSupport.load_content("free_mode")
	var f := flow(c, "choose")
	var n := count(f)
	var r := Q.choose(f, &"undaunted", Q.SET)
	t.check(bool(r["ok"]) and bool(r["wrote"]), "设为不屈")
	t.eq([f.meta.tracked_tech, disk(c, f), n[0]], [&"undaunted", &"undaunted", 1], "内存、盘上、发一次")
	r = Q.choose(f, &"undaunted", Q.SET)
	t.check(bool(r["ok"]) and not bool(r["wrote"]), "同项再设：不写")
	t.eq(n[0], 1, "不再发")
	r = Q.choose(f, &"scouting", Q.TOGGLE)
	t.eq([r["before"], r["after"], disk(c, f), n[0]], [&"undaunted", &"scouting", &"scouting", 2], "换项")
	r = Q.choose(f, &"scouting", Q.TOGGLE)
	t.eq([r["after"], disk(c, f), n[0]], [&"", &"", 3], "原按钮：同项再点 = 取消")
	r = Q.choose(f, &"no_such_tech", Q.SET)
	t.eq([r["why"], f.meta.tracked_tech, n[0]], [Q.UNKNOWN, &"", 3], "无效项：不动")
	Q.choose(f, &"undaunted", Q.SET)
	r = Q.choose(f, &"", Q.CLEAR)
	t.eq([r["after"], disk(c, f), n[0]], [&"", &"", 5], "清除")
	t.eq(Q.choose(f, &"", Q.CLEAR)["wrote"], false, "已清再清：不写")
	t.eq(Q.choose(f, &"undaunted", "pin")["why"], Q.BAD_MODE, "不认的写法")
	f.newer_slot = 1
	t.eq(Q.choose(f, &"undaunted", Q.SET)["why"], Q.READ_ONLY, "只读位不写")
	f.newer_slot = 0
	# 原入口对照：同一串操作的盘上值
	var g := flow(c, "choose_orig")
	for id in [&"undaunted", &"scouting", &"scouting"]:
		g.track_tech(id)
	t.eq(disk(c, g), &"", "原 track_tech 同一串操作最后也是空")
	S.cleanup(PREFIX + "choose")
	S.cleanup(PREFIX + "choose_orig")


static func run_save_fail(t: TestCase) -> void:
	t.begin("MOD-178 · 写盘失败：退回原值、不发 changed；拿掉阻碍后同一次再来成")
	var c := TestSupport.load_content("free_mode")
	var f := flow(c, "fail")
	Q.choose(f, &"undaunted", Q.SET)
	var n := count(f)
	var held := block(f.meta_path)
	var r := Q.choose(f, &"scouting", Q.SET)
	t.eq([r["ok"], r["why"], f.meta.tracked_tech, n[0]], [false, Q.SAVE_FAILED, &"undaunted", 0], "退回、不发")
	unblock(held)
	t.eq(disk(c, f), &"undaunted", "盘上还是原来的")
	r = Q.choose(f, &"scouting", Q.SET)
	t.eq([r["ok"], disk(c, f), n[0]], [true, &"scouting", 1], "重试成了，发一次")
	# 原入口对照：写不进去时内存已经改了、照发
	var g := flow(c, "fail_orig")
	var m := count(g)
	var h := block(g.meta_path)
	g.track_tech(&"scouting")
	t.eq([g.meta.tracked_tech, m[0]], [&"scouting", 1], "原 track_tech：内存改了也发了")
	unblock(h)
	t.eq(disk(c, g), &"", "原 track_tech：盘上没有")
	S.cleanup(PREFIX + "fail")
	S.cleanup(PREFIX + "fail_orig")


static func run_view(t: TestCase) -> void:
	t.begin("MOD-178 · 只读投影：缺材料、满级、提示关保留偏好；反复查不扣料、不升级、不发 changed")
	var c := TestSupport.load_content("free_mode")
	var f := flow(c, "view")
	t.eq(Q.view(f)["tracked"], &"", "没追踪")
	Q.choose(f, &"undaunted", Q.SET)
	T110._add(f.meta, f.items, &"steel_ingot")
	var before := JSON.stringify(f.meta.to_dict())
	var n := count(f)
	var v := Q.view(f)
	t.eq(v["short"]["items"], {"bone_dice": 1, "hardwood_plank": 2, "steel_ingot": 1}, "缺材料：仓库有的扣掉")
	t.eq(v["line"], f.tech_target_line(), "那一行与原入口一样")
	t.check(String(v["line"]) != "", "有那一行")
	var off := Q.view(f, false)
	t.eq([off["tracked"], off["line"], off["short"]], [&"undaunted", "", v["short"]], "提示关：偏好和还差照留，只是不给那一行")
	for i in 5:
		Q.view(f)
		Q.view(f, false)
	t.eq(JSON.stringify(f.meta.to_dict()), before, "查 12 次：局外一字不差（不扣料、不升级、不动见识）")
	t.eq(n[0], 0, "查不发 changed")
	f.meta.tech_levels["undaunted"] = TechService.find(f.tech_defs, &"undaunted").max_level()
	var mx := Q.view(f)
	t.eq([mx["maxed"], mx["line"], mx["short"]], [true, "", {}], "满级：没有那一行")
	t.eq(Q.choose(f, &"undaunted", Q.SET)["wrote"], false, "满级照留追踪（同原规则）")
	f.meta.tracked_tech = &"gone_tech"
	var gone := Q.view(f)
	t.eq([gone["valid"], gone["line"]], [false, ""], "档里追踪的项已不存在：不给那一行")
	S.cleanup(PREFIX + "view")


static func run_research(t: TestCase) -> void:
	t.begin("MOD-178 · 研究不看提示：提示关着、追踪着，升级照常；升完追踪不变，还差照新等级算")
	var c := TestSupport.load_content("free_mode")
	var f := flow(c, "research")
	Q.choose(f, &"thorough_search", Q.SET)
	f.meta.insight = 9
	var lv := TechService.level(f.meta, &"thorough_search")
	var ok := f.upgrade_tech(&"thorough_search")
	t.check(ok, "升级成了")
	t.eq(TechService.level(f.meta, &"thorough_search"), lv + 1, "升一级")
	t.eq(Q.view(f, false)["tracked"], &"thorough_search", "追踪不变")
	t.eq(f.meta.insight, 9 - TechService.find(f.tech_defs, &"thorough_search").tiers[lv].insight, "见识扣的是升级本身")
	S.cleanup(PREFIX + "research")


static func run_slots(t: TestCase) -> void:
	t.begin("MOD-178 · 切档：各存档位各记各的，切回来还在")
	var c := TestSupport.load_content("free_mode")
	wipe(ROOT)
	var f := flow(c, "slots")
	f.slots = SaveSlots.new(ROOT)
	f.use_slot(1)
	t.check(bool(Q.choose(f, &"undaunted", Q.SET)["ok"]), "1 号追踪不屈")
	f.use_slot(2)
	t.eq(Q.view(f)["tracked"], &"", "2 号没追踪")
	Q.choose(f, &"scouting", Q.SET)
	f.use_slot(1)
	t.eq(Q.view(f)["tracked"], &"undaunted", "切回 1 号还在")
	f.use_slot(2)
	t.eq(Q.view(f)["tracked"], &"scouting", "2 号是侦察")
	wipe(ROOT)
	S.cleanup(PREFIX + "slots")
