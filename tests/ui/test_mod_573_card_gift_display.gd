## MOD-573：选牌赠物弹窗与地面实收。真实游戏屏（标准出装、自由模式、自然之神），按实例标识对照信号、弹窗行与去向；
## 自然出现、替换候选牌、宿主结算、宿主发放直调与注入信号分开
extends RefCounted

const X := preload("res://core/run/mod_573/mod573_gifts.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 7


static func make_game(root: Window) -> Callable:
	return func(prefix: String) -> Object:
		var p := Support.paths(prefix)
		Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		root.add_child(game)
		Support.pass_tutorials(game.flow)
		game.flow.player_baseline = CombatantBaseline.with_hp(10000.0)
		return game


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod573Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod573Config.from({"map.card_gift_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod573Config.from({"map.card_gift_detail": 1})).get("why", "")), "invalid", "非布尔")
	var c := Mod573Config.from({"map.card_gift_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod573Run.restore(JSON.parse_string(JSON.stringify(Mod573Run.save(c)))).why(), "off", "存读回")


static func _cleanup() -> void:
	for n in X.scenes():
		Support.cleanup("m573_" + String(n))
	Support.cleanup("m573_find")


static func frame_scenes(t: TestCase, root: Window) -> void:
	t.begin("情形：每件恰好显示一次、行与队列一致、在地上；同帧多件一个窗；前窗未关被换掉；换局不串；注入只显示不发")
	var mk := make_game(root)
	var nat := X.find_natural(mk, range(1, 25))
	t.check(nat.has("seed"), "自然出现：找到升一级就自然摆出给道具牌的种子（%s）" % str(nat))
	var all := {}
	for n in X.scenes():
		var r := X.run_scene(String(n), mk, SEED, nat)
		all[n] = r
		t.check(bool(r["ok"]), "%s：开局成功" % n)
		var v := X.verdict(r)
		t.eq(v["bad_rows"], [], "%s：弹窗行 = 队列（名字、顺序）" % n)
		t.eq(v["missing_show"], [], "%s：没有漏显示" % n)
		t.eq(v["twice"], [], "%s：没有重复显示" % n)
		t.eq(v["missing_give"], [], "%s：没有漏发" % n)
		t.eq(v["silent"], [], "%s：没有无声发放" % n)
		t.check(not (r["gifts"] as Array).is_empty(), "%s：有赠物信号（不以空集合通过）" % n)
	_cleanup()
	var s: Dictionary = all["single_replace"]
	t.eq((s["gifts"] as Array).size(), 1, "单件：一次信号")
	t.check(not bool(s["frames"][0]["popup"]) and int(s["frames"][0]["queue"]) == 1 and bool(s["frames"][1]["popup"]) and int(s["frames"][1]["queue"]) == 0,
		"单件：同帧还没窗、队列 1；帧末出窗、队列清空")
	t.eq(String(s["gifts"][0]["at"]), "ground", "单件：发信号时已在地上")
	t.check(not bool(s["frames"][-1]["popup"]), "关窗后窗没了")
	var m: Dictionary = all["same_frame"]
	t.check((m["gifts"] as Array).size() == 3 and (m["popups"] as Array).size() == 1 and (m["popups"][0]["rows"] as Array).size() == 3, "同帧三件：三次信号、一个窗、三行")
	var nm: Dictionary = all["same_name"]
	var uids: Array = nm["popups"][0]["uids"]
	t.check(uids.size() == 2 and uids[0] != uids[1] and nm["popups"][0]["rows"][0] == nm["popups"][0]["rows"][1], "同名两件：两行同名、实例不同")
	var o: Dictionary = all["overlap"]
	t.eq((o["replaced"] as Array).size(), 1, "前窗未关：第二批把第一批的窗换掉（观察）")
	t.eq((o["popups"][1]["rows"] as Array).size(), 1, "换上的窗只写第二批")
	var re: Dictionary = all["reopen"]
	t.check((re["replaced"] as Array).is_empty() and (re["popups"] as Array).size() == 2, "关窗后再来：新开一个窗，不算替换")
	var nr: Dictionary = all["new_run"]
	t.check(not bool(nr["old"]["map_same"]) and not bool(nr["old"]["old_connected_to_new"]), "换局：新地图屏，旧局模块没接到新屏")
	var first_new: Array = (nr["frames"] as Array).filter(func(x: Dictionary) -> bool: return String(x["tag"]) == "新局第一帧")
	t.check(not first_new.is_empty() and not bool(first_new[0]["popup"]) and int(first_new[0]["queue"]) == 0, "换局：新局第一帧没有旧窗、队列空")
	var after_old: Array = (nr["frames"] as Array).filter(func(x: Dictionary) -> bool: return String(x["tag"]) == "旧局模块发信号后")
	t.check(not after_old.is_empty() and not bool(after_old[0]["popup"]), "旧局模块再发信号：新屏不弹")
	var inj: Dictionary = all["inject"]
	var vi := X.verdict(inj)
	t.eq((vi["shown_not_given"] as Array).size(), 1, "注入：显示了但地上没有（只作对照）")
	t.check(String(all["single_natural"].get("kind", "")) == "自然出现" and (all["single_natural"]["gifts"] as Array).size() == 1, "自然出现：选到给道具牌，一件")
