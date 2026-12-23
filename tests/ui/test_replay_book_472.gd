## 472（作者 12-12）：本局回放簿 —— 战记每行带类型和道具；每场存进这一局的回放目录，开新一局清掉别的局；
## 战后控制条出「回放」键（不自动弹），按了开回放簿选中这一场；顶端栏有入口；筛选按方 / 类型 / 道具，点行跳时刻
extends RefCounted

const N272 := preload("res://tests/battle/test_battle_narrator_272.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "replay_book_472"
const SLOTS := "user://test_replay_book_472_slots"


static func run_kinds(t: TestCase) -> void:
	t.begin("472 · 战记每行带 kind / uid：出手的伤害和施加挂着道具，跳伤、消失、倒下、末行战报各是各的")
	UiText.lang = "zh"
	var r: BattleResult = N272._result()
	var ls := BattleNarrator.lines(r, ["阿丽", "坑蝰"], [{3: "短剑", 4: "伤药", 7: "魔法杖", 1: "冰晶石"}, {9: "毒牙"}])
	var kinds: Array = ls.map(func(l: Dictionary) -> String: return String(l["kind"]))
	t.eq(kinds, ["damage", "damage", "status", "damage", "dot", "dot", "heal", "damage", "damage", "fade", "down", "report"], "类型按行")
	t.eq(int(ls[0]["uid"]), 3, "短剑那一下挂 uid 3")
	t.eq(int(ls[2]["uid"]), 9, "毒牙施加的中毒挂毒牙（uid 9）")
	t.eq(int(ls[4]["uid"]), 0, "跳伤没有道具")
	for l in ls:
		t.check(BattleNarrator.KINDS.has(String(l["kind"])), "类型都在表里：%s" % l["kind"])


static func run_store(t: TestCase) -> void:
	t.begin("472 · 每局一个回放目录：按先后编号、列表新的在前、读回来能重演；开新一局清掉别的局")
	var root := "user://test_472_store"
	RunReplays.keep_only(root, "")
	var dir := RunReplays.dir_of(root, "run_a")
	var r: BattleResult = N272._result()
	var p1 := RunReplays.append(dir, r, {"step": 2, "won": true, "enemy_content": {"enemy": "x"}}, null, null, null)
	var p2 := RunReplays.append(dir, r, {"step": 5, "won": false, "enemy_content": {"enemy": "y"}}, null, null, null)
	t.check(p1.ends_with("001.json") and p2.ends_with("002.json"), "按先后编号（%s / %s）" % [p1, p2])
	t.eq(RunReplays.append(dir, BattleResult.new(), {}, null, null, null), "", "空回放不记")
	var list := RunReplays.list(dir)
	t.eq(list.size(), 2, "两场")
	t.eq(int(list[0]["step"]), 5, "新的在前")
	t.check(not list[0].has("result"), "列表不带回放本体")
	var doc := RunReplays.read(p1)
	var back := BattleResult.from_dict(doc["result"], r.buffs)
	t.eq(back.log.size(), r.log.size(), "读回来事件一条不少")
	t.eq(RunReplays.result_of(p1, doc), r, "这次开着游戏写的：直接给打完那一份")
	var other := RunReplays.dir_of(root, "run_b")
	RunReplays.append(other, r, {"step": 1}, null, null, null)
	RunReplays.keep_only(root, "run_b")
	t.eq(RunReplays.count(dir), 0, "别的局清掉了")
	t.eq(RunReplays.count(other), 1, "这一局留着")
	RunReplays.keep_only(root, "")


static func run_hud(t: TestCase) -> void:
	t.begin("472 · 顶端栏右槽头一个是「本局回放」（放大镜删了）；旧布局文件里没有也补上、放大镜静默丢掉")
	t.eq(HudLayout.BAR_RIGHT[0], &"replays_button", "占放大镜原来的位置")
	var old := HudLayout.from_dict({"widgets": [{"id": "reopen_button", "anchor": "bar_right"}]})
	t.check(old != null and not old.entry_of(&"replays_button").is_empty(), "旧布局补上")
	t.check(old != null and old.entry_of(&"reopen_button").is_empty(), "放大镜静默丢掉")


## 容器的排布是延迟的，同一帧里手动排一遍
static func _lay_out(n: Node) -> void:
	if n is Container:
		n.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in n.get_children():
		_lay_out(c)


static func frame_book(t: TestCase, root: Window) -> void:
	t.begin("472 · 打完一场：控制条出「回放」，按了开回放簿选中这场；筛选按方 / 类型 / 道具；点行跳到那一刻；Esc 关")
	UiText.lang = "zh"
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, &"battle", kit.items)
	if found.is_empty():
		t.check(false, "找不到出生点旁边就是战斗点的种子")
		return
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	flow.slots = SaveSlots.new(SLOTS)
	flow.slot = 1
	flow.begin(c.chapter, kit, int(found["seed"]), [] as Array[int], null)
	var map = game.base()
	t.check(map.hud_part(&"replays_button") is IconButton and (map.hud_part(&"replays_button") as IconButton).has_art(), "顶端栏有「本局回放」，图是 UI 设计线程出的")
	t.is_null(map.hud_part(&"reopen_button"), "放大镜删了")
	map.pick_spawn(int(found["entry"]))
	map.step(int(found["next"]))
	var pre = game.overlay()
	t.check(pre != null and pre.screen == GameFlow.Screen.PREBATTLE and pre.start_battle(), "开战")
	var screen = game.overlay()
	if screen == null or screen.screen != GameFlow.Screen.BATTLE:
		t.check(false, "没到回放屏")
		_end(game)
		return
	t.is_null(screen.book_button(), "没看完：没有「回放」键")
	t.is_null(game.replays(), "不自动弹窗")
	screen.view().skip_to_end()
	var key: IconButton = screen.book_button()
	t.not_null(key, "看完了：控制条出「回放」")
	if key == null:
		_end(game)
		return
	key.pressed.emit()
	var book: ReplayBookScreen = game.replays()
	t.not_null(book, "按了：回放簿开了")
	if book == null:
		_end(game)
		return
	_lay_out(book)
	t.eq(book.entries().size(), 1, "这一局一场")
	t.eq(book.current_path(), String(book.entries()[0]["path"]), "选中的是刚打的这场")
	var all := book.shown_lines()
	t.check(all.size() > 2, "全部战记（%d 行）" % all.size())
	t.check(not "\n".join(all).contains("又"), "不写「又」")
	book.set_side(1)
	var foe := book.shown_lines()
	t.check(foe.size() < all.size(), "只看对手：行少了（%d → %d）" % [all.size(), foe.size()])
	book.set_side(-1)
	book.toggle_group(0)
	t.check(not book.shown_lines().any(func(s: String) -> bool: return s.contains("造成了") and not s.contains("因【")), "关掉伤害：没有出手伤害行")
	book.toggle_group(0)
	var uid := 0
	for l in book.view.log_lines():
		if int(l["side"]) == 0 and int(l["uid"]) > 0:
			uid = int(l["uid"])
			break
	if uid > 0:
		book.set_item(0, uid)
		var only := book.shown_lines()
		var name_ := String(book.view.panel(0).item_names.get(uid, "?"))
		t.check(only.size() >= 2 and only.slice(0, only.size() - 1).all(func(s: String) -> bool: return s.contains(name_)), "只看 %s：都是它的行" % name_)
		t.eq(book.view.board_view(0).selected, {uid: true}, "棋盘上那件打了勾")
		book.set_item(0, uid)
		t.eq(book.shown_lines().size(), all.size(), "再点同一件：取消")
	book.jump_to_shown(1)
	t.check(book.view.now() > 0.0 and not book.view.is_playing(), "点行：跳到那一刻停住（%.2f s）" % book.view.now())
	t.check(game.escape(), "Esc 关")
	t.is_null(game.replays(), "关掉了")
	_end(game)


static func _end(game: Node) -> void:
	game.queue_free()
	Support.cleanup(PREFIX)
	RunReplays.keep_only(SLOTS + "/1", "")
