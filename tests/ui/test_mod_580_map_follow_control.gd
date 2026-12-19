## MOD-580：走图中的镜头。真实游戏屏（自由模式、标准出装、缩放 2 倍），手动逐帧：跟随带边界、跳的途中按 / 松空格、
## 按住时拖图、跳到一半拖断 / 直接到头、关动画；同一路线开关动画比时钟、付步与到达
extends RefCounted

const X := preload("res://core/run/mod_580/mod580_follow.gd")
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
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留")
	t.eq(String(X.look(Mod580Config.from({})).get("why", "")), "", "缺省开")
	t.eq(String(X.look(Mod580Config.from({"map.follow_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod580Config.from({"map.follow_detail": "yes"})).get("why", "")), "invalid", "非布尔")
	var c := Mod580Config.from({"map.follow_detail": true, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod580Config.from(JSON.parse_string(JSON.stringify(c.to_dict()))).why(), "", "存读回")


static func _cleanup() -> void:
	for n in X.scenes():
		Support.cleanup("m580_" + String(n))
	Support.cleanup("m580_route_a")
	Support.cleanup("m580_route_b")


static func _followed(r: Dictionary) -> bool:
	return int(X.tween_span(r["rows"])[0]) >= 0


static func frame_band(t: TestCase, root: Window) -> void:
	var mk := make_game(root)
	t.begin("跟随带边界：左边内 0.01 不跟、外 0.5 跟；右边内 0.5 不跟、正好在右边界跟（右边界不算带内）")
	var a := X.run_scene("edge_near", mk, SEED)
	t.check(bool(a["ok"]) and int(a["target"]) >= 0, "开局有能走的点")
	t.check(not _followed(a), "左边内不跟")
	t.check(_followed(X.run_scene("edge_near_out", mk, SEED)), "左边外跟")
	t.check(not _followed(X.run_scene("edge_far_in", mk, SEED)), "右边内不跟")
	t.check(_followed(X.run_scene("edge_far", mk, SEED)), "右边界上跟")
	t.begin("带外：跟随补间与跳同长，站定后棋子回到带内")
	var o := X.run_scene("out", mk, SEED)
	t.eq(X.tween_span(o["rows"]), X.hop_span(o["rows"]), "补间与跳同起止")
	t.check(bool(o["end"]["in_band"]), "站定在带内")
	t.begin("纸边：自然图没有点被夹住；构造缩纸后不跟、站定在带外")
	var pp := X.run_scene("paper", mk, SEED)
	t.eq(int(pp["natural"].get("clamped", -1)), 0, "自然图 0 夹住")
	t.check(float(pp["focus_gap"]) < 0.01, "缩纸后对焦平移就是当前平移")
	t.check(not _followed(pp), "不跟")
	t.check(not bool(pp["end"]["in_band"]), "站定在带外")
	_cleanup()


static func frame_space(t: TestCase, root: Window) -> void:
	var mk := make_game(root)
	t.begin("先按住空格再走：镜头锁住，跳的途中跟着棋子（落后至多一帧）")
	var h := X.run_scene("hold", mk, SEED)
	var hs := X.lock_stats(h["rows"])
	t.check(int(hs["hop"]) > 0, "锁住时在跳")
	t.check(float(hs["worst_free"]) < 60.0, "没补间时离棋子不到 60 像素（一帧落后）")
	t.begin("跳的途中按下：回正补间朝目的点，期间镜头跟补间不跟棋子；补间一结束跳回棋子")
	var pm := X.run_scene("press_mid", mk, SEED)
	var ps := X.lock_stats(pm["rows"])
	t.check(int(ps["tween"]) > 0, "锁住时有回正补间")
	t.check(float(ps["worst_tween"]) > 100.0, "补间中离棋子远（跟补间不跟棋子）")
	t.check(float(ps["worst_free"]) > 100.0, "补间结束那一帧跳回棋子（一下挪很远）")
	t.begin("跳的途中松开：镜头不回跟，站定棋子在带外")
	var rm := X.run_scene("release_mid", mk, SEED)
	t.check(not bool(rm["end"]["lock"]), "松开后不锁")
	t.check(not bool(rm["end"]["in_band"]), "站定在带外")
	_cleanup()


static func frame_drag(t: TestCase, root: Window) -> void:
	var mk := make_game(root)
	t.begin("松开空格后拖图：空处和邻点上拖 40 都只平移不走；邻点上小挪算点击，走一步")
	var r := X.run_scene("release_drag", mk, SEED)
	t.eq(Vector2(r["drag_empty"]["pan_moved"]), Vector2(40, 0), "空处拖：平移 40")
	t.check(not bool(r["drag_empty"]["stepped"]), "空处拖：没走")
	if int(r["drag_target"]) >= 0:
		t.eq(Vector2(r["drag_node"]["pan_moved"]), Vector2(40, 0), "邻点上拖：平移 40")
		t.check(not bool(r["drag_node"]["stepped"]), "邻点上拖：没走")
	else:
		t.skip("屏上没有邻点")
	if int(r["nudge_target"]) >= 0:
		t.check(bool(r["nudge_node"]["stepped"]), "邻点上小挪：走了一步")
	else:
		t.skip("屏上没有邻点")
	t.begin("按住空格时拖图：当帧平移，下一帧拉回锁定")
	var hd := X.run_scene("hold_drag", mk, SEED)
	t.eq(Vector2(hd["pan_after_drag"]), Vector2(40, 0), "当帧平移 40")
	t.check(Vector2(hd["pan_next_frame"]).length() < 1.0, "下一帧拉回")
	t.begin("跳的途中拖图：拖断跟随、不多走；直接跳到头：补间照跑到跳的原长")
	var idg := X.run_scene("interrupt_drag", mk, SEED)
	t.check(not bool(idg["drag"]["following"]), "拖完不再跟")
	t.check(not bool(idg["drag"]["stepped"]), "拖不走")
	var isk := X.run_scene("interrupt_skip", mk, SEED)
	var sp: Array = X.tween_span(isk["rows"])
	t.check(int(sp[1]) > 5, "到头后补间还在跑")
	t.begin("模拟失焦（只发通知）：锁不松、空格仍按着")
	var fs := X.run_scene("focus_sim", mk, SEED)
	t.check(bool(fs["after_out"]["lock"]) and bool(fs["after_out"]["space"]), "仍锁、仍按着")
	_cleanup()


static func frame_route(t: TestCase, root: Window) -> void:
	var mk := make_game(root)
	t.begin("关动画：镜头一帧到位；同一路线开 / 关动画时钟、付步、到达都一样")
	var na := X.run_scene("no_anim", mk, SEED)
	t.check(not _followed(na), "关动画不补间")
	t.check(bool(na["end"]["in_band"]), "关动画站定在带内")
	var a := X.route(mk, SEED, true)
	var b := X.route(mk, SEED, false)
	t.check((a["path"] as Array).size() >= 3, "走了几步")
	t.eq(a["path"], b["path"], "路线一样")
	t.eq(a["clocks"], b["clocks"], "时钟一样")
	t.eq(a["paid"], b["paid"], "付步一样")
	t.eq(int(a["arrivals"]), int(b["arrivals"]), "到达次数一样")
	_cleanup()
