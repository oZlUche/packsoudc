## 477：单环节试用 —— 开一张只有「出生点 → 要试的点 → 撤离点」的小地图，人直接站到要试的点上。
##
## 规则、界面都是正式的，只省掉走过去的路。试用台界面（ui/trial）、命令行（tools/trial.gd）、测试代码共用这一份。
## 一次试用写成一个字典（键见 [constant DEFAULTS]），不写的键用默认值：
## [codeblock]
## var f := NodeTrial.new_flow("user://my_test")
## var why := NodeTrial.enter(f, {"kind": "event", "id": "event_clock_vendor", "coins": 50})
## [/codeblock]
class_name NodeTrial
extends RefCounted

## 环节 → 点的类型
const KINDS := {
	"event": &"event", "battle": &"battle", "elite": &"elite", "search": &"search", "shop": &"shop",
	"chest": &"chest", "rest": &"rest", "extract": &"extract", "core": &"core", "wagon": &"rest", "walk": &"search",
}
const DEFAULTS := {
	"kind": "event",
	"id": "",            # 事件 id 或敌人 id；空 = 按这一章的规则随机
	"chapter": "free_mode",
	"character": "",     # 空 = 这一章的第一个角色
	"items": "",         # 带什么：预设 id（data/loadouts）、道具 id 或名字，用 , 隔开；空 = 标准行装
	"coins": -1,         # 局内金币；-1 = 不改
	"vitality": -1,      # 体力；-1 = 满
	"strength": -1,      # 敌人强度；-1 = 按章节算
	"finds": "",         # 搜索点每次搜出什么：一次一段用 / 隔开，一次几件用 , 隔开；空 = 随机
	"origin": "",        # 精英的来头（[constant EliteOrigin.ALL]）；空 = 没有
	"terrain": "",       # 战场地形（[constant Terrain.ALL]）；空 = 平地
	"spot": "",          # 搜索点换成哪一种：shelf / dry_well / den；空 = 普通搜索
	"difficulty": "",    # 进阶难度 id；空 = 不加
	"faith": "",
	"weather": "",       # 天候：rainfall 下雨、snowfall 下雪；空 = 晴天
	"shop": "",          # 商店是哪种怪店：weigh / slab / guess；空 = 普通商店
	"night": false,      # 夜里（[Night]）
	"temper": "",        # 宝箱点是哪种箱子：bell_chest / twin_chest / scale_chest；空 = 普通箱子
	"rarity": -1,        # 宝箱的稀有度 0～5；-1 = 按规则掷
	"hunters": false,    # 猎手会不会来
	"seed": 1,
}
const SPAWN := 1
const TARGET := 2
const EXIT := 3
## WAGON-01：货车从接活到坐车走 —— 人站在驿站，后面依次是抢车轴的人、车场、一个搜索点、撤离点。总在旧驿道上试
const WAGON_CHAPTER := &"post_road"
const WAGON_ROAD := {3: WagonModule.FOE, 4: WagonModule.YARD}


## 一个装好全部内容的 [GameFlow]，存档写在 [param prefix] 开头的文件里，每次从新档开始
static func new_flow(prefix: String) -> GameFlow:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var rules := GameFlow.load_meta_rules()
	var f := GameFlow.new(items, enemies, sets, GameFlow.new_meta(rules))
	f.meta_rules = rules
	f.meta.pace = {}     # PACE-01：试用台里什么都开着
	f.buff_defs = RunBuffs.load_all()
	f.event_defs = EventPlacer.load_all()
	f.chapters = GameFlow.load_chapters()
	f.loadouts = GameFlow.load_loadouts()
	f.characters = GameFlow.load_characters()
	f.difficulties = GameFlow.load_difficulties()
	f.hunter_defs = HunterSystem.load_all()
	f.faith_defs = FaithDef.load_all()
	f.recipes = RecipeDef.load_all()
	f.achievement_defs = GameFlow.load_achievements()
	f.tech_defs = GameFlow.load_techs()
	f.save_path = prefix + "_run.json"
	f.meta_path = prefix + "_meta.json"
	f.settings_path = prefix + "_settings.json"
	remove_saves(f)
	return f


static func remove_saves(f: GameFlow) -> void:
	RunSave.remove(f.save_path)
	MetaSave.remove(f.meta_path)
	GameSettings.remove(f.settings_path)


## 补齐默认值
static func full(spec: Dictionary) -> Dictionary:
	var out := DEFAULTS.duplicate()
	out.merge(spec, true)
	return out


## 这份试用哪里写错了；空串 = 没错。写错的键也算错，免得以为改到了
static func refusal(f: GameFlow, spec: Dictionary) -> String:
	for key in spec:
		if not DEFAULTS.has(key):
			return "没有 %s 这一项" % key
	var s := full(spec)
	var kind := String(s["kind"])
	var id := StringName(String(s["id"]))
	if not KINDS.has(kind):
		return "没有 %s 这种环节" % kind
	if id != &"":
		if kind == "event" and not f.event_defs.has(id):
			return "没有事件 %s" % id
		if kind in ["battle", "elite", "core"] and f.enemies.enemy(id) == null:
			return "没有敌人 %s" % id
		if kind not in ["event", "battle", "elite", "core"]:
			return "%s 不用写 id" % kind
	if String(s["spot"]) != "" and (kind != "search" or String(s["spot"]) not in PuzzleSpot.ALL):
		return "搜索点没有 %s 这一种" % s["spot"]
	if f.chapter_of(StringName(String(s["chapter"]))) == null:
		return "没有章节 %s" % s["chapter"]
	if String(s["character"]) != "" and f.character_of(StringName(String(s["character"]))) == null:
		return "没有角色 %s" % s["character"]
	if String(s["origin"]) != "" and (kind != "elite" or not EliteOrigin.ALL.has(StringName(String(s["origin"])))):
		return "没有 %s 这种来头，来头也只给精英" % s["origin"]
	if String(s["terrain"]) != "" and (kind not in ["battle", "elite"] or not Terrain.ALL.has(StringName(String(s["terrain"])))):
		return "没有 %s 这种地形，地形也只给普通和精英战斗" % s["terrain"]
	if String(s["difficulty"]) != "" and f.difficulty_of(StringName(String(s["difficulty"]))) == null:
		return "没有难度 %s" % s["difficulty"]
	if String(s["faith"]) != "" and not f.faith_defs.has(StringName(String(s["faith"]))):
		return "没有信仰 %s" % s["faith"]
	if String(s["weather"]) != "" and not Weather.known(StringName(String(s["weather"]))):
		return "没有天候 %s" % s["weather"]
	if String(s["temper"]) != "" and not ChestTemper.ALL.has(StringName(String(s["temper"]))):
		return "没有 %s 这种箱子" % s["temper"]
	if String(s["shop"]) != "" and (kind != "shop" or not OddShop.ALL.has(StringName(String(s["shop"])))):
		return "没有 %s 这种店" % s["shop"]
	for word in _words(s["items"]):
		if item_id(f, word) == &"" and f.loadout_of(word) == null:
			return "没有道具或行装 %s" % word
	for one in String(s["finds"]).split("/", false):
		for word in _words(one):
			if item_id(f, word) == &"":
				return "没有道具 %s" % word
	return ""


static func _words(text: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	for w in String(text).replace("，", ",").replace("、", ",").split(",", false):
		if w.strip_edges() != "":
			out.append(StringName(w.strip_edges()))
	return out


## 道具 id：[param word] 可以是 id，也可以是现在这种语言的名字；没有返回空
static func item_id(f: GameFlow, word: StringName) -> StringName:
	if f.items.get_def(word) != null:
		return word
	for id in f.items.all_ids():
		if Names.of(f.items.get_def(id)) == String(word):
			return id
	return &""


## 小地图：三个点一条线（货车是六个，走图是八个）
static func map_of(f: GameFlow, spec: Dictionary) -> MapGraph:
	var s := full(spec)
	var g := MapGraph.new()
	g.layout_kind = &"line"
	var types: Array[StringName] = [&"spawn", KINDS[String(s["kind"])], &"extract"]
	if String(s["kind"]) == "wagon":
		types = [&"spawn", &"rest", &"battle", &"rest", &"search", &"extract"]
	elif String(s["kind"]) == "walk":     # RAIN-SNOW-01：连着六处搜索点，看走路的花费
		types = [&"spawn", &"search", &"search", &"search", &"search", &"search", &"search", &"extract"]
	for i in types.size():
		var n := MapNode.new()
		n.id = i + 1
		n.type = types[i]
		n.tier = i
		n.erosion_band = i
		n.layout = {"col": i, "row": 0}
		n.content_seed = hash([int(s["seed"]), i])     # 随机的部分跟种子走
		g.add_node(n)
	for i in range(1, types.size()):
		g.connect_nodes(i, i + 1)
	g.entry_ids = [SPAWN] as Array[int]
	g.goal_ids = [types.size()] as Array[int]
	if String(s["kind"]) == "wagon":
		g.get_node(TARGET).layout[WagonModule.KEY] = WagonModule.POST
		for id: int in WAGON_ROAD:
			g.get_node(id).layout[WagonModule.KEY] = WAGON_ROAD[id]
	var at := g.get_node(TARGET).content
	if String(s["id"]) != "":
		at["event" if String(s["kind"]) == "event" else "enemy"] = String(s["id"])
	if int(s["strength"]) >= 0:
		at["strength"] = int(s["strength"])
	if String(s["shop"]) != "":
		at[OddShop.KEY] = String(s["shop"])
	if String(s["spot"]) == PuzzleSpot.LINE:
		LineTable.put(g.get_node(TARGET), int(s["seed"]))
	elif String(s["spot"]) != "":
		PuzzleSpot.put(g.get_node(TARGET), String(s["spot"]))
	if String(s["finds"]) != "":
		var finds := []
		for one in String(s["finds"]).split("/"):
			finds.append(_words(one).map(func(w: StringName) -> String: return String(item_id(f, w))))
		at["search_finds"] = finds
		at["search_max"] = finds.size()
	return g


## 开局并走到要试的点上。返回空串 = 站上去了，否则是原因
static func enter(f: GameFlow, spec: Dictionary) -> String:
	var why := refusal(f, spec)
	if why != "":
		return why
	leave(f)
	var s := full(spec)
	var path := f.save_path.get_basename() + "_map.json"
	if MapPreset.save(map_of(f, s), path) != OK:
		return "试用的小地图写不了"
	var chapter := f.chapter_of(WAGON_CHAPTER if String(s["kind"]) == "wagon" else StringName(String(s["chapter"]))).on_fixed_map(path)
	chapter.intro_event = &""
	chapter.departure_event = &""
	chapter.side_area = null     # AREA-01：试一个环节，不管这张小图开没开、钟走完去哪
	chapter.opening_qual_pick = false     # 开局那次选牌和要试的环节无关
	f.skip_prologue()
	f.meta.grant_unlock(StringName("main:" + String(chapter.id)))
	f.playtest_all_characters = true
	var who := f.character_of(StringName(String(s["character"])))
	if who == null:
		var open := f.characters_for(chapter)
		who = open[0] if not open.is_empty() else null
	if not bool(s["hunters"]):
		f.hunter_defs = {}
	f.next_weather = StringName(String(s["weather"]))
	f.next_night = bool(s["night"])
	var hard := f.difficulty_of(StringName(String(s["difficulty"])))
	if hard != null and hard.requires_unlock != &"":
		f.meta.grant_unlock(hard.requires_unlock)
	var kit := _kit(f, s["items"])
	if f.begin(chapter, kit, int(s["seed"]), [] as Array[int], who, [], hard, &"", 0, SPAWN) == null:
		return "开不了局"
	var run := f.run
	_bags_first(run, kit)
	if String(s["faith"]) != "":
		run.choose_starting_faith(StringName(String(s["faith"])))
	if int(s["coins"]) >= 0:
		run.wallet.balance = int(s["coins"])
	if int(s["vitality"]) >= 0:
		run.vitality.current = clampi(int(s["vitality"]), 1, run.vitality.maximum)
	var node := run.map.get_node(TARGET)
	node.type = KINDS[String(s["kind"])]     # 开局挂的那些隐藏内容可能改过它
	if String(s["kind"]) == "event" and String(s["id"]) != "":
		node.content["event"] = String(s["id"])
	if String(s["origin"]) != "":
		node.content[EliteOrigin.KEY] = String(s["origin"])
	if String(s["terrain"]) != "":
		node.content[Terrain.KEY] = Terrain.make(StringName(String(s["terrain"])), int(s["seed"]))
	if String(s["kind"]) == "chest":
		ChestPlacer.roll_one(node, run.events.chest_rules(), run.events.chest_skin)
		if int(s["rarity"]) >= 0:
			ChestTemper.put(node, "rarity", clampi(int(s["rarity"]), 0, 5))
		if String(s["temper"]) != "":
			ChestTemper.put(node, ChestTemper.KEY, String(s["temper"]))
	var spare := run.storage.items().duplicate()     # 背不下的留在出生点就捡不回来了，跟着放到要试的点上
	for inst: ItemInstance in spare:
		run.storage.remove(inst.uid)
	if not f.step_to(TARGET):
		return "走不到那个点"
	for inst: ItemInstance in spare:
		run.storage.admit(inst)
	return ""


## 收掉手上这一局（再开一局之前、退出之前都要调）：战斗日志还在后台写、信号没断开就退出，引擎收尾会崩
static func leave(f: GameFlow) -> void:
	BattleTraceWriter.flush()
	if f.run != null:
		f.run.dispose()
	f.run = null
	f.result = null
	f.last_payload = {}
	f.screen = GameFlow.Screen.MAIN_MENU


static func _kit(f: GameFlow, text: Variant) -> LoadoutDef:
	var words := _words(text)
	if words.is_empty():
		return f.loadout_of(&"standard")
	var kit := LoadoutDef.new()
	kit.id = &"trial"
	for w in words:
		var preset := f.loadout_of(w)
		if preset != null:
			kit.items.append_array(preset.items)
		else:
			kit.items.append(item_id(f, w))
	return kit


## 点名要带的包被角色自带的包占了地方、没摆上：棋盘腾空，点名的包先摆，再摆原来的包（放不下就不带了，随身包除外），最后摆东西
static func _bags_first(run: RunState, kit: LoadoutDef) -> void:
	var board := run.board
	var held: Array[ItemInstance] = []
	held.assign(board.items())
	var here := held.map(func(i: ItemInstance) -> StringName: return i.def.id)
	var bags: Array[ItemInstance] = []
	for id in kit.items:
		var def := run.items.get_def(id)
		if def != null and def.is_bag:
			bags.append(ItemInstance.create(def, 0))
	if bags.all(func(b: ItemInstance) -> bool: return here.count(b.def.id) >= bags.filter(func(o: ItemInstance) -> bool: return o.def.id == b.def.id).size()):
		return
	var old := held.filter(func(i: ItemInstance) -> bool: return i.def.is_bag and not kit.items.has(i.def.id))
	var rest := held.filter(func(i: ItemInstance) -> bool: return not i.def.is_bag)
	for inst: ItemInstance in rest + held.filter(func(i: ItemInstance) -> bool: return i.def.is_bag):
		board.remove(inst.uid)
	for inst: ItemInstance in run.storage.items().duplicate():     # 刚才没处放的也再试一次
		rest.append(run.storage.remove(inst.uid))
	for inst: ItemInstance in bags + old:
		board.try_add(inst, true)
	if old.any(func(i: ItemInstance) -> bool: return i.is_pinned() and not board.has_item(i.uid)):     # 随身包不能没有（收藏家的展示柜占大半张棋盘）：它先摆，点名的往后排
		for inst: ItemInstance in bags + old:
			if board.has_item(inst.uid):
				board.remove(inst.uid)
		for inst: ItemInstance in old.filter(func(i: ItemInstance) -> bool: return i.is_pinned()) + bags + old.filter(func(i: ItemInstance) -> bool: return not i.is_pinned()):
			board.try_add(inst, true)
	for inst: ItemInstance in rest:
		if not board.try_add(inst, true):
			run.storage.admit(inst)


## 不开界面把这个环节走完，返回每一屏发生了什么：`[{screen, ...}]`。
## [param picks] = 事件依次选第几项（从 0 数）；用完了或选不了就挑第一个能选的。
## 打、拿、搜都做到底；商店只看货不买
static func play(f: GameFlow, picks: Array[int] = [] as Array[int], limit: int = 40) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var left := picks.duplicate()
	while limit > 0 and f.run != null and f.screen != GameFlow.Screen.RESULT:
		limit -= 1
		if f.screen == GameFlow.Screen.MAP:
			if f.run.current_node().type != &"extract" or not f.extract():
				break
			continue
		out.append(_play_one(f, left))
		if out[-1].has("stuck"):
			return out
	if limit <= 0:
		out.append({"screen": "没走完"})
	if f.screen == GameFlow.Screen.RESULT and f.result != null:
		out.append({"screen": "结算", "outcome": String(f.result.outcome), "reason": String(f.result.reason)})
	return out


static func _play_one(f: GameFlow, picks: Array[int]) -> Dictionary:
	var e := f.run.events
	match f.screen:
		GameFlow.Screen.EVENT:
			var def := e.pending_event()
			if def == null:
				var text := {"screen": "事件结果", "detail": f.last_payload.get("detail", [])}
				f.resume()
				return text
			var rows := options_of(f)
			var at := -1
			if not picks.is_empty():
				at = picks.pop_front()
				if at < 0 or at >= rows.size() or rows[at]["locked"] != "":
					at = -1
			for i in rows.size():
				if at < 0 and rows[i]["locked"] == "":
					at = i
			var row := {"screen": "事件", "id": String(def.id), "options": rows, "picked": at}
			if at < 0 or not f.choose_event(at):
				row["stuck"] = true     # 一项都选不了：停在这里
			return row
		GameFlow.Screen.PREBATTLE:
			var foe := String((e.pending_battle.get("content", {}) as Dictionary).get("enemy", ""))
			f.start_battle()
			return {"screen": "战前", "enemy": foe}
		GameFlow.Screen.BATTLE:
			var r := f.last_payload.get("result") as BattleResult
			var row := {"screen": "战斗", "won": bool(f.last_payload.get("won", false)), "seconds": r.duration_sec() if r != null else 0.0}
			f.resume()
			return row
		GameFlow.Screen.LOOT:
			var got := names_in(f.run.pending_loot)
			f.take_all_loot()
			if f.screen == GameFlow.Screen.LOOT:
				f.discard_loot()     # 包里放不下的
			return {"screen": "战利品", "items": got}
		GameFlow.Screen.SEARCH:
			var session := e.current_search
			while session.active and session.can_search() and session.encounter.is_empty():
				session.search()
			var found := session.found.duplicate()
			if session.active:
				session.leave()
			if f.screen == GameFlow.Screen.SEARCH:
				f.resume()
			return {"screen": "搜索", "items": found, "times": session.searches_done, "met": String(session.encounter.get("enemy", ""))}
		GameFlow.Screen.SHOP:
			var shop := e.current_shop
			var goods := []
			for inst in shop.display_items():
				goods.append({"id": String(inst.def.id), "price": shop.price_of(inst.def)})
			for offer in shop.offers:     # 怪店：一板一个价；猜价的写底价
				goods.append({"id": "+".join((offer["board"] as GridInventory).items().map(func(i: ItemInstance) -> String: return String(i.def.id))), "price": int(offer.get("price", offer.get("floor", 0)))})
			shop.leave()
			if f.screen == GameFlow.Screen.SHOP:
				f.resume()
			return {"screen": "商店", "goods": goods}
		GameFlow.Screen.CHEST:
			return _play_chest(f, f.last_payload.get("node"))
		GameFlow.Screen.HANDS:     # 摆什么要自己动手（测试里放），这里只打开看一眼就收起
			var table := f.run.cart as HandsTable
			f.hide_overlay()
			return {"screen": "动手摆", "id": String(table.kind), "size": table.bed.size}
		GameFlow.Screen.LINE:     # 同上：铺路、放料要自己动手
			var line := (f.run.cart as LineTable).board.to_dict()
			f.hide_overlay()
			return {"screen": "流水线", "board": line}
		GameFlow.Screen.BUCKETS:     # 照备好的那种摆法全接住
			var wet: MapNode = f.last_payload.get("node")
			f.finish_buckets(RainBuckets.solved(wet))
			return {"screen": "摆桶", "caught": RainBuckets.LEAKS}
		GameFlow.Screen.SPOT:
			return _play_spot(f)
		GameFlow.Screen.BOSS_LEAVE:
			f.leave_after_boss()
			return {"screen": "撤离还是留下"}
		GameFlow.Screen.RANSOM:
			f.refuse_ransom()
			return {"screen": "求饶", "accepted": false}
	var name_: String = GameFlow.Screen.keys()[f.screen]
	f.resume()
	return {"screen": name_}


## 宝箱：拴铃的有布就缠，夹层撬开，秤盘箱从最不值钱的往上放、够数为止；开不了就走
static func _play_chest(f: GameFlow, node: MapNode) -> Dictionary:
	var row := {"screen": "宝箱", "temper": String(ChestTemper.of(node)), "opened": false}
	if ChestTemper.lower_waiting(node):
		row["screen"] = "夹层"
		row["opened"] = f.pry_chest(node)
	elif ChestTemper.of(node) == ChestTemper.SCALE:
		var uids: Array[int] = []
		var each := ChestTemper.weights(f.run)
		var pool := f.run.board.items().filter(func(i: ItemInstance) -> bool: return int(each[i.uid]) > 0 and ChestTemper.refusal(f.run, i) == "")
		pool.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return ItemValue.of(a.def) < ItemValue.of(b.def))
		for inst: ItemInstance in pool:
			if ChestTemper.total(f.run, uids) < ChestTemper.needs(node, f.run.events.chest_rules()):
				uids.append(inst.uid)
		row["paid"] = uids.map(func(uid: int) -> String: return String(f.run.board.get_item(uid).def.id))
		row["opened"] = f.pay_scale(node, uids)
	else:
		row["muffled"] = f.muffle_chest(node)
		row["opened"] = f.open_chest(node)
	if not row["opened"]:
		f.leave_chest()
	return row


## 架子、兽窝：有什么拿什么。枯井：能放进桶的都放，放到第二层提上来
static func _play_spot(f: GameFlow) -> Dictionary:
	var node: MapNode = f.last_payload.get("node")
	var row := {"screen": "特殊搜索点", "kind": String(PuzzleSpot.state(node).get("kind", "")), "state": PuzzleSpot.state(node).duplicate(true)}
	if not PuzzleSpot.waiting(node):
		f.resume()
		return row
	if PuzzleSpot.kind_of(node) == PuzzleSpot.WELL:
		if PuzzleSpot.layer(node) > 0:
			var found := PuzzleSpot.box(node, "found", f.items)
			var bucket := PuzzleSpot.box(node, "bucket", f.items)
			InventoryService.transfer_all(found, bucket)
			PuzzleSpot.keep_boxes(node, found, bucket)
		if PuzzleSpot.layer(node) >= 2:
			f.well_raise()
		else:
			f.spot_act(PuzzleSpot.LOWER)
		return row
	for i in (PuzzleSpot.state(node)["items"] as Array).size():
		if f.spot_act(PuzzleSpot.TAKE, i):
			return row
	row["stuck"] = true
	return row


## 正等着选的事件有哪些选项：`[{label, locked}]`，locked 空串 = 能选
static func options_of(f: GameFlow) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var e := f.run.events
	var def := e.pending_event()
	if def == null:
		return out
	var ctx := TextTemplate.context_for(f.run, e.pending_node())
	for i in def.options.size():
		var state := e.option_state(i)
		var words := TextTemplate.option_context(ctx, def.options[i], e.pending_node())
		words.merge(e.option_params(i), true)
		out.append({"label": TextTemplate.plain(def.options[i].label_for(), words), "locked": String(state["why"])})
	return out


static func names_in(box: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if box != null:
		for inst in box.items():
			out.append(String(inst.def.id))
	return out
