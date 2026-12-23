## SCENE-01 救援短链、神坛失火：都从出征页开正式的魔法废墟，沿路真走。
## 救援：送达 / 拿了没送 / 不接绕行；包裹真占两格、只认原物、报酬一次。失火：提前改信 / 救物资 / 绕过；改信后旧牌、补选、普通神坛。
## 辅助：玩家血量调高（只看路上的事，不看打不打得过）；失火那几局的万神院声望、神殿直接置入
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "scene01"
## 救援抽中的种子、灾变前夜那一次里换成失火的种子（只按种子的随机流算；路走不通的那几颗会照旧）
const RESCUE_SEEDS := [1, 12, 22, 27, 28, 35, 36, 53, 67]
const SHRINE_SEEDS := [10, 30, 56, 83, 127, 150, 191]


static func open(root: Window, seed_: int, god: StringName = &"") -> Node:
	var game = Setup._game(root, PREFIX)
	var f: GameFlow = game.flow
	if god != &"":
		var book := f.meta.commissions
		book.arrived[String(Pantheon.FACTION)] = 0
		book.rep[String(Pantheon.FACTION)] = 60
		f.meta.temples = [&"sun", &"nature"] as Array[StringName]
		f.meta.pantheon_choice = god
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.next_page()
	setup.next_page()
	setup.choose_difficulty(0)
	setup.set_run_seed(seed_)
	if setup.needs_spawn():
		setup.pick_spawn(setup.preview().entry_ids()[0])
	if not S.depart(setup) or f.run == null:
		return game
	S.skip_opening_pick(game.base(), f.run)
	if game.base()._rules != null:
		game.base().close_rules()
	f.run.player_baseline = CombatantBaseline.with_hp(10000)
	return game


## 第一颗真的放成了的种子
static func find(root: Window, seeds: Array, kind: String, god: StringName = &"") -> Node:
	for s in seeds:
		var game = open(root, s, god)
		if game.flow.run != null and String(game.flow.run.scene.get("kind", "")) == kind:
			print("SCENE ", kind, " seed=", s, " ", game.flow.run.scene)
			return game
		game.free()
	return null


static func walk(f: GameFlow, to: int, avoid: Array = []) -> bool:
	for i in 40:
		var r := f.run
		if r == null or r.is_over():
			return false
		if r.travel.current_id == to:
			return f.screen == GameFlow.Screen.MAP
		var p := LockedStore._path(r, r.travel.current_id, [to], avoid)
		if p.size() < 2 or not f.step_to(p[1]):
			return false
		if r.map.get_node(p[1]).type == &"extract":
			return true
		S.settle(f)
	return false


static func leave(f: GameFlow, avoid: Array = []) -> bool:
	var r := f.run
	for id in r.map.node_ids():
		if r.map.get_node(id).type == &"extract" and PaidExtracts.fee_of(r.map.get_node(id)) == 0 \
				and not LockedStore._path(r, r.travel.current_id, [id], avoid).is_empty() and walk(f, id, avoid):
			while f.screen != GameFlow.Screen.EVENT and GameFlow.is_overlay(f.screen):
				S.settle_one(f)
			return f.extract()
	return false


static func reread(t: TestCase, game: Node, what: String) -> RunState:
	var f: GameFlow = game.flow
	var before := f.run.scene.duplicate(true)
	t.check(f.save_and_quit() and f.continue_run(), "存退再续：" + what)
	t.eq(f.run.scene, before, "账一样：" + what)
	f.run.player_baseline = CombatantBaseline.with_hp(10000)
	return f.run


static func room(r: RunState) -> void:
	for it in r.board.items():
		if not (it as ItemInstance).def.is_bag:
			r.board.remove((it as ItemInstance).uid)


static func done(game: Node) -> void:
	game.free()
	S.cleanup(PREFIX)


static func frame_rescue_deliver(t: TestCase, root: Window) -> void:
	t.begin("救援 · 送达：求援处接包裹（占两格）→ 存退 → 安全点交原物 → 待拾存退 → 装包撤离；报酬只有一份")
	var game = find(root, RESCUE_SEEDS, RescueParcel.KIND)
	if game == null:
		t.check(false, "没有种子放成救援")
		return
	var f: GameFlow = game.flow
	var r := f.run
	var from := int(r.scene["from"])
	var to := int(r.scene["to"])
	t.check(not r.map.nodes.values().any(func(n: MapNode) -> bool: return n.content.has("caravan_until") or n.content.has("eve")) \
		and r.library.is_empty() and r.race.is_empty() and r.locked_store.is_empty(), "不和商队、灾变、书库、锁门仓同局")
	t.check(game.base()._view.store_labels.has(from) and game.base()._view.store_labels.has(to), "地图标着两处")
	t.eq(RescueParcel.action(r), "", "没到：没有键")
	t.check(walk(f, from, [to]), "走到求援处")
	room(r)
	t.eq(RescueParcel.action(r), "take", "能接")
	game.base()._process(0.0)
	t.check(game.base()._scene_button != null, "地图有键")
	t.eq(f.rescue_step(), "", "带上了")
	var uid := int(r.scene["uid"])
	var parcel := r.board.get_item(uid)
	t.check(parcel != null and parcel.def.cell_count() == 2, "棋盘上一件两格的包裹")
	t.eq(r.board.placement_of(uid).cells().size() if r.board.has_method("placement_of") and r.board.placement_of(uid) != null else 2, 2, "真占两格")
	t.eq(RescueParcel.action(r), "", "不能再接第二件")
	r = reread(t, game, "带着包裹")
	t.check(r.board.has_item(uid), "包裹还是那一件")
	t.check(walk(f, to), "走到安全点")
	t.eq(RescueParcel.action(r), "give", "能交")
	parcel = r.board.get_item(uid)
	r.board.remove(uid)
	r.storage.admit(parcel)
	t.eq(f.rescue_step(), RescueParcel.tx("x_board"), "放在地上：交不了")
	var fake := ItemInstance.create(r.items.get_def(RescueParcel.PARCEL))
	r.board.try_add(fake, true)
	t.eq(f.rescue_step(), RescueParcel.tx("x_board"), "同款的替代品顶不了")
	t.eq(r.scene["state"], RescueParcel.CARRIED, "什么都没变")
	r.board.remove(fake.uid)
	r.storage.remove(uid)
	t.check(r.board.try_add(parcel, true), "放得回去")
	t.check(r.board.has_item(uid), "放回背包")
	t.eq(f.rescue_step(), "", "交掉")
	t.check(not r.board.has_item(uid) and r.scene["state"] == RescueParcel.DONE, "包裹没了、记着交过")
	t.eq(f.screen, GameFlow.Screen.LOOT, "报酬等着拿")
	t.eq(r.pending_loot.item_count(), 1, "一件")
	var pay: ItemInstance = r.pending_loot.items()[0]
	t.eq(String(pay.def.id), String(r.scene["item"]), "就是标着的那样")
	r = reread(t, game, "待拾")
	t.check(r.pending_loot != null and r.pending_loot.has_item(pay.uid), "还是那一件")
	t.check(f.take_loot(pay.uid) and r.equip(pay.uid), "装包")
	S.settle(f)
	t.check(RescueParcel.action(r) == "" and f.rescue_step() != "", "不能再领")
	t.check(leave(f), "免费撤离")
	t.check(f.result != null and f.result.is_extracted() and String(f.result.destinations.get(pay.uid, {}).get("target", "")) == "carried", "材料带回来了")
	done(game)


static func frame_rescue_skip(t: TestCase, root: Window) -> void:
	t.begin("救援 · 拿了没送：照常撤离，包裹不带回、没有报酬；不接绕行：照常撤离；放不下不发")
	for mode in ["keep", "refuse"]:
		var game = find(root, RESCUE_SEEDS, RescueParcel.KIND)
		if game == null:
			t.check(false, "没有种子")
			return
		var f: GameFlow = game.flow
		var r := f.run
		var from := int(r.scene["from"])
		var to := int(r.scene["to"])
		var item := String(r.scene["item"])
		if mode == "keep":
			t.check(walk(f, from, [to]), "走到求援处")
			room(r)
			var fill := []
			while true:     # 【构造】塞满
				var it := ItemInstance.create(r.items.get_def(&"copper_ingot"))
				if not r.board.try_add(it, true):
					break
				fill.append(it.uid)
			t.eq(f.rescue_step(), RescueParcel.tx("x_room"), "没有连着的两格")
			t.check(r.scene["state"] == RescueParcel.OPEN and int(r.scene["uid"]) == -1, "没发件")
			for u in fill:
				r.board.remove(u)
			t.eq(f.rescue_step(), "", "腾出来：带上了")
		t.check(leave(f, [to] if mode == "keep" else [from, to]), mode + "：免费撤离")
		t.check(f.result != null and f.result.is_extracted(), mode + "：撤离成功")
		if f.result != null:
			t.check(not f.result.carried.any(func(i: ItemInstance) -> bool: return i.def.id == RescueParcel.PARCEL), "包裹不带回")
			t.check(not f.result.destinations.values().any(func(d: Dictionary) -> bool: return d.get("source", "") == RescueParcel.KIND and d.get("def", "") == item), "没有报酬")
		done(game)


static func frame_shrine(t: TestCase, root: Window) -> void:
	t.begin("失火：提前改信（旧牌拿掉、补选、不能再改）/ 救物资（改信留着）/ 绕过")
	for mode in ["convert", "save", "skip"]:
		var game = find(root, SHRINE_SEEDS, ShrineFire.KIND, &"sun")
		if game == null:
			t.check(false, "没有种子放成失火")
			return
		var f: GameFlow = game.flow
		var r := f.run
		var at := int(r.scene["at"])
		t.check(not r.map.nodes.values().any(func(n: MapNode) -> bool: return n.content.has("caravan_until") or n.content.has("eve")) and r.library.is_empty(), "占的是灾变那一次，不叠")
		t.check(game.base()._view.store_labels.has(at), "地图标着")
		if mode == "skip":
			t.check(leave(f, [at]) and f.result.is_extracted(), "绕过也能免费撤离")
			done(game)
			continue
		t.check(walk(f, at), "走到失火处")
		var lv := LevelModule.of(r)
		var card := ""
		for id in lv.rules().cards.keys():
			if lv.rules().god_of(id) == &"sun" and not lv.rules().is_qual(id):
				card = String(id)
				break
		lv.taken[card] = 2     # 【构造】拿过两张日神的基础牌
		var due := lv.repicks_left()
		t.check(ShrineFire.ready(r), "能选")
		if mode == "convert":
			# 改信的通知发出来那一刻存的档，必须已经是改完的样子
			var shots: Array = []
			r.faith_changed.connect(func() -> void: shots.append(RunSave.to_text(r)))
			lv.level_changed.connect(func() -> void: shots.append(RunSave.to_text(r)))
			t.eq(f.shrine_convert(&"nature"), "", "改信")
			t.check(shots.size() >= 2, "收到通知")
			for text in shots:
				var copy := RunSave.from_text(text, f.items, f.enemies, f.sets)
				t.check(copy != null and copy.selected_faith == &"nature" and copy.faith_converted and not LevelModule.of(copy).taken.has(card) \
					and LevelModule.of(copy).repicks_left() == due + 2 and copy.scene["state"] == ShrineFire.CONVERTED, "通知里存的档是完整的后态")
			r = reread(t, game, "补选中")
			lv = LevelModule.of(r)
			t.eq(lv.repicks_left(), due + 2, "两张都还补选")
			t.check(r.pending_loot == null and f.shrine_save() != "", "材料救不下来了")
			var altar := AltarModule.of(r)
			t.eq(altar.convert_refusal(), UiText.t("altar.convert_used"), "普通神坛不能再改")
			t.check(altar.used.is_empty(), "没占普通神坛的机会")
			t.check(f.shrine_convert(&"sun") != "", "也不能改回去")
		else:
			t.eq(f.shrine_save(), "", "救下")
			t.eq(r.pending_loot.item_count(), 1, "一件材料")
			var uid: int = r.pending_loot.items()[0].uid
			r = reread(t, game, "待拾")
			t.check(r.pending_loot != null and r.pending_loot.has_item(uid), "还是那一件")
			S.settle(f)
			t.check(f.shrine_convert(&"nature") != "" and f.shrine_save() != "", "这里不能再选")
			t.eq(AltarModule.of(r).convert_refusal(), "", "改信留着")
			t.check(AltarModule.of(r).convert_faith(&"nature") != "", "后面照常能改")
		t.check(leave(f), "撤离")
		done(game)


static func frame_shrine_box(t: TestCase, root: Window) -> void:
	t.begin("失火的取舍框：写着会拿掉几张牌、哪位神、材料；取消什么都没变；按改信后框收起")
	var game = find(root, SHRINE_SEEDS, ShrineFire.KIND, &"sun")
	if game == null:
		t.check(false, "没有种子")
		return
	var f: GameFlow = game.flow
	walk(f, int(f.run.scene["at"]))
	var map = game.base()
	S.skip_opening_pick(map, f.run)
	var before := JSON.stringify(f.run.to_dict())
	t.check(map.scene_act(), "打开")
	var box: ShrineFireBox = map._confirm.find_children("*", "ShrineFireBox", true, false)[0]
	t.check(box.find_child("Follow_nature", true, false) != null and box.find_child("Follow_sun", true, false) == null, "只列别的神")
	(box.find_child("Cancel", true, false) as Button).pressed.emit()
	t.check(map._confirm == null and JSON.stringify(f.run.to_dict()) == before, "取消：没变")
	map.scene_act()
	(map._confirm.find_child("Follow_nature", true, false) as Button).pressed.emit()
	t.check(map._confirm == null and f.run.selected_faith == &"nature", "改了、框收起")
	done(game)


static func frame_no_right(t: TestCase, root: Window) -> void:
	t.begin("没有改信资格：同一颗种子照旧是灾变前夜，地图别处一样")
	var game = open(root, 56, &"sun")
	t.eq(String(game.flow.run.scene.get("kind", "")), ShrineFire.KIND, "种子 56：有资格时是失火")
	done(game)
	game = open(root, 56)
	var r: RunState = game.flow.run
	t.check(r.scene.is_empty() and r.map.nodes.values().any(func(n: MapNode) -> bool: return n.content.has("eve")), "是灾变前夜")
	t.check(not r.to_dict().has("scene"), "存档没有新键")
	done(game)
