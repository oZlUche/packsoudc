## NPC-01（docs/plans/2026-12-24-three-regulars.md）：铁匠布伦努斯、店主哈基姆、摊主德米特里各自的三段事，
## 办完三段以后各给一样一直都在的小便利，另有几句只说一次的话。
##
## - 前一段办完，再过 [constant GAP] 次出征才有下一段。没有期限，不写进度。
## - 听他说过（[method hear]）才开始算；办到了点【完成】（[method finish]）。
## - 借来的剑和钱袋出征时摆上棋盘（[method loans]），记成 [LoanCase] 的借件：不能卖、不带回家，丢了下次照样有。
## - 几句话做过对应的事以后记在 `due`，下次见面说一次，说过记在 `said`。
## 全部状态在 [member MetaState.regulars]，空 = 从第一段开始。没有人的集市还没做，那一句先不登记。
class_name Regulars
extends RefCounted

const GAP := 3
const BLADE := &"unfinished_blade"
const PURSE := &"old_purse"
const LOANS: Array[StringName] = [BLADE, PURSE]
const RIDGE := &"thunder_ridge"
const MINE := &"sunken_mine"

## 局内计数（[member RunState.tally]）：这一局开过几个箱子、想卖借来的东西没卖成
const CHESTS := "chests_opened"
const REFUSED := "loan_refused"

## 每段要什么
const HAND := &"hand"     # 交东西
const CARRY := &"carry"     # 带着借来的东西撤离
const CHEST := &"chest"     # 开箱子
const OWN := &"own"     # 仓库里有几种
const LOOK := &"look"     # 去看一眼就行
const PICK := &"pick"     # 三件里挑一件

const STAGES := {
	NpcDef.BLACKSMITH: [
		{"need": HAND, "id": &"steel_ingot", "count": 2,
			"say": {"zh": "架子上那把，打了十一年。差一块好钢，我一直没舍得去买。", "en": "That one on the rack? Eleven years I've been at it. It wants one good piece of steel, and I never could bring myself to buy it."},
			"goal": {"zh": "给他两块钢锭", "en": "Give him two Steel Ingots"},
			"end": {"zh": "行。那就没有借口了。", "en": "Right. No excuses left, then."}},
		{"need": CARRY, "id": BLADE, "count": 1,
			"say": {"zh": "剑这东西，得有人拿着它输过一次。你去吧，输了也带回来。", "en": "A sword needs someone to have lost with it once. Go on. Lose if you must, but bring it back."},
			"goal": {"zh": "带着他借你的剑出征，成功撤离", "en": "Take the sword he lends you on a run and extract with it"},
			"end": {"zh": "刃口卷了。好，卷在该卷的地方。", "en": "The edge rolled. Good. Rolled right where it should."}},
		{"need": LOOK, "count": 1,
			"say": {"zh": "打完了。挂回去吧，它就该在那儿。", "en": "It's finished. Hang it back up. That's where it belongs."},
			"end": {"zh": "从此每次出征回来，头一次补箭补一捆不收钱", "en": "From now on, the first bundle of arrows refilled after each run is free"}},
	],
	NpcDef.SHOPKEEPER: [
		{"need": CHEST, "count": 2, "chapter": RIDGE,
			"say": {"zh": "有个人欠我三十金，欠了很多年。我不是要钱，我是想知道他还走不走那条路。", "en": "A man owes me thirty gold. Has for years. It isn't the money. I only want to know if he still walks that road."},
			"goal": {"zh": "在雷鸣山径打开两个宝箱", "en": "Open two chests on Thunder Ridge"},
			"end": {"zh": "没人动过。那他是换了条路。", "en": "Nobody had touched them. So he found another road."}},
		{"need": CARRY, "id": PURSE, "count": 1, "chapter": MINE,
			"say": {"zh": "你把这个袋子捎上。见到他就给他，见不到就带回来。", "en": "Take this purse along. If you see him, give it to him. If you don't, bring it back."},
			"goal": {"zh": "带着旧钱袋，从沉根矿井成功撤离", "en": "Extract from the Sunken Mine with the old purse"},
			"end": {"zh": "袋子轻了。你没打开看过吧？……那就好。", "en": "It's lighter. You didn't look inside, did you? ...Good."}},
		{"need": PICK, "count": 1,
			"say": {"zh": "账我划掉了。来，挑一样，算他请的。", "en": "I've struck the debt. Come, pick one. Call it his treat."},
			"goal": {"zh": "从三件里挑一件", "en": "Choose one of three"},
			"end": {"zh": "从此营地的散货摊每次多摆一件，由你选定品类", "en": "From now on, the loose stall at camp sets out one more item each time, of a kind you choose"}},
	],
	NpcDef.STALL_KEEPER: [
		{"need": HAND, "tag": ItemDef.VALUABLE, "rarity": 3, "count": 1,
			"say": {"zh": "我卖了半辈子的『宫里出来的』。你给我带一件真的，我想看看差在哪儿。", "en": "Half my life I've sold things \"straight from the palace.\" Bring me a real one. I want to see what's different."},
			"goal": {"zh": "交给他一件史诗或以上的贵重物", "en": "Give him one valuable of Epic rarity or better"},
			"end": {"zh": "……没差多少嘛。", "en": "...Not much in it, is there."}},
		{"need": OWN, "tag": ItemDef.VALUABLE, "count": 5,
			"say": {"zh": "差在底下。真的底下有磨痕，它在桌子上站过很多年。", "en": "It's underneath. A real one is worn on the bottom. It stood on somebody's table for years."},
			"goal": {"zh": "仓库里同时有五种不同的贵重物", "en": "Have five different valuables in the Warehouse at once"},
			"end": {"zh": "你现在也看得出来了。", "en": "Now you can see it too."}},
		{"need": LOOK, "count": 1,
			"say": {"zh": "我那些假的，不卖了。摆着，写上假的。", "en": "Those fakes of mine, I'm done selling them. They can sit there, marked fake."},
			"end": {"zh": "从此散货摊上的珍宝，买之前就写明买价和转手能卖多少", "en": "From now on, treasures on the loose stall show both their price and what they resell for"}},
	],
}

## 做过的事 → 他说的那一句
const LINES := {
	NpcDef.BLACKSMITH: {
		"lost_epic": {"zh": "丢了就丢了。人回来就行。", "en": "Gone is gone. You came back. That'll do."},
		"stone_armor": {"zh": "这不归我管。去找垒墙的。", "en": "Not my trade. Go find a mason."},
		"empty_handed": {"zh": "轻快吧。", "en": "Light on your feet, eh?"},
		"first_core": {"zh": "听说了。坐，喝口水。", "en": "I heard. Sit. Have some water."},
	},
	NpcDef.SHOPKEEPER: {
		"big_haul": {"zh": "你别笑，我也没笑。", "en": "Don't smile. I'm not smiling either."},
		"three_losses": {"zh": "先赊着，不记名字。", "en": "Put it on the slate. I won't write a name."},
		"merchant_out": {"zh": "抢我生意啊。", "en": "Stealing my trade, are you?"},
	},
	NpcDef.STALL_KEEPER: {
		"left_pawn": {"zh": "在我这儿就好好的。", "en": "With me it would have been safe."},
		"tried_loan": {"zh": "这个我可不敢收。", "en": "Now that, I wouldn't dare take."},
		"thirty_kinds": {"zh": "你那儿比我这儿像样。", "en": "Your place looks better than mine."},
		"collector_run": {"zh": "同行。", "en": "A fellow in the trade."},
	},
}
const BIG_HAUL := 500
const LOSSES := 3
const KINDS := 30


#region 走到哪一段
static func _row(meta: MetaState, npc: StringName) -> Dictionary:
	return meta.regulars.get(String(npc), {}) if meta != null else {}


## 办完了几段
static func done(meta: MetaState, npc: StringName) -> int:
	return int(_row(meta, npc).get("done", 0))


## 现在开着的这一段；三段都完了、还没隔够出征 = 空
static func stage(meta: MetaState, npc: StringName) -> Dictionary:
	var n := done(meta, npc)
	if meta == null or not STAGES.has(npc) or n >= (STAGES[npc] as Array).size():
		return {}
	if n > 0 and meta.runs - int(_row(meta, npc).get("at", 0)) < GAP:
		return {}
	return STAGES[npc][n]


static func heard(meta: MetaState, npc: StringName) -> bool:
	return bool(_row(meta, npc).get("heard", false))


## 听他说这一段。[param run] = 局内碰见的（哈基姆）：第三段要挑的三件这时定下
static func hear(meta: MetaState, npc: StringName, run: RunState = null) -> bool:
	var st := stage(meta, npc)
	if st.is_empty() or heard(meta, npc):
		return false
	var row := _row(meta, npc).duplicate(true)
	row["heard"] = true
	if st["need"] == PICK:
		row["offer"] = _offer(run).map(func(id: StringName) -> String: return String(id))
	meta.regulars[String(npc)] = row
	return true


## 这一段办到了没有（听过才算）
static func ready(meta: MetaState, npc: StringName) -> bool:
	var st := stage(meta, npc)
	if st.is_empty() or not heard(meta, npc):
		return false
	match st["need"]:
		HAND:
			return choices(meta, npc).size() >= int(st["count"])
		CARRY, CHEST:
			return int(_row(meta, npc).get("n", 0)) >= int(st["count"])
		OWN:
			return kinds_owned(meta, st["tag"]).size() >= int(st["count"])
	return true


## 头像边要不要点小点：没听过，或者能点【完成】了
static func calling(meta: MetaState, npc: StringName) -> bool:
	return not stage(meta, npc).is_empty() and (not heard(meta, npc) or ready(meta, npc))


## 仓库里能交的，便宜的在前。锁着的、收藏的、押着的、独一的不拿
static func choices(meta: MetaState, npc: StringName) -> Array[ItemInstance]:
	var st := stage(meta, npc)
	var out: Array[ItemInstance] = []
	if st.is_empty() or st["need"] != HAND or meta.warehouse == null:
		return out
	for raw in meta.warehouse.items():
		var inst := raw as ItemInstance
		if inst.is_locked_by_player() or inst.is_reserved() or inst.is_staked() or inst.def.is_unique() or meta.is_favorite(inst.def.id):
			continue
		if inst.def.id == st["id"] if st.has("id") else inst.def.has_tag(st["tag"]) and inst.def.rarity >= int(st["rarity"]):
			out.append(inst)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var va := ItemValue.of_instance(a)
		var vb := ItemValue.of_instance(b)
		return va < vb if va != vb else a.uid < b.uid)
	return out


static func kinds_owned(meta: MetaState, tag: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for raw in meta.warehouse.items() if meta != null and meta.warehouse != null else []:
		var d := (raw as ItemInstance).def
		if d.has_tag(tag) and not out.has(d.id):
			out.append(d.id)
	return out


## 能挑的三件（第三段，哈基姆）
static func offers(meta: MetaState, npc: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in _row(meta, npc).get("offer", []):
		out.append(StringName(String(id)))
	return out


## 三件稀有：局里能拿到的装备里挑，同一局同三件
static func _offer(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	if run == null or run.items == null:
		return out
	var rules := Market.load_rules()
	var pool: Array[StringName] = []
	for id in run.items.ids():
		var d := run.items.get_def(id)
		if d.rarity == 2 and Market._sellable(rules, d) and d.has_any_tag(rules.battle_tags):
			pool.append(id)
	Ids.sort(pool)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("regulars:%s" % run.run_id)
	while out.size() < 3 and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out


## 点【完成】。[param pick]：交东西 = 交哪一件的 uid（不给就从便宜的拿），挑东西 = 道具 id。
## [param run] = 在局里办的：给的东西落在地上，这一趟不算在隔的 [constant GAP] 次里。
## 返回 {"ok", "text": 他说的话或从此多了什么, "got": 给的那件（没有 null）}
static func finish(meta: MetaState, npc: StringName, pick: Variant = null, run: RunState = null) -> Dictionary:
	var out := {"ok": false, "text": "", "got": null}
	if not ready(meta, npc):
		return out
	var st := stage(meta, npc)
	match st["need"]:
		HAND:
			var give := choices(meta, npc)
			if pick != null:
				give = give.filter(func(i: ItemInstance) -> bool: return i.uid == int(pick))
			if give.size() < int(st["count"]):
				return out
			for inst in give.slice(0, int(st["count"])):
				meta.warehouse.remove(inst.uid)
		PICK:
			var id := StringName(String(pick)) if pick != null else &""
			if run == null or not offers(meta, npc).has(id):
				return out
			out["got"] = NatureGifts.give(run, run.items.get_def(id))
			if out["got"] == null:
				return out
	var row := {"done": done(meta, npc) + 1, "at": meta.runs + (1 if run != null else 0)}
	meta.regulars[String(npc)] = row
	out["ok"] = true
	out["text"] = Names.pick(st["end"], st["end"]["zh"])
	meta.changed.emit()
	return out


static func say(st: Dictionary) -> String:
	return Names.pick(st["say"], st["say"]["zh"])


static func goal(st: Dictionary) -> String:
	return Names.pick(st["goal"], st["goal"]["zh"]) if st.has("goal") else ""
#endregion


#region 出征
static func is_loan(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and LOANS.has(inst.def.id)


## 去 [param chapter] 时他们借你带上的
static func loans(meta: MetaState, chapter: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for npc: StringName in STAGES:
		var st := stage(meta, npc)
		if not st.is_empty() and st["need"] == CARRY and heard(meta, npc) and not ready(meta, npc) and st.get("chapter", chapter) == chapter:
			out.append(st["id"])
	return out


## 把 [param inst] 递给店主、他不收：是借来的就记一笔
static func on_refused(run: RunState, inst: ItemInstance) -> void:
	if run != null and inst != null and (inst.is_issued() or inst.is_loan() or inst.state.has("role_loan") or run.issued_by_record(inst)):
		run.tally[REFUSED] = 1


## 一局结算（局外已经记完账）：算进开着的那几段，记下该说的话
static func on_run(meta: MetaState, run: RunState, result: RunResult) -> void:
	if meta == null or run == null or result == null:
		return
	var out := result.is_extracted()
	for npc: StringName in STAGES:
		var st := stage(meta, npc)
		if st.is_empty() or not heard(meta, npc):
			continue
		var n := 0
		if st["need"] == CHEST and result.chapter_id == st["chapter"]:
			n = int(run.tally.get(CHESTS, 0))
		elif st["need"] == CARRY and out and result.chapter_id == st.get("chapter", result.chapter_id) and _carries(run, st["id"]):
			n = 1
			if run.items != null and run.items.ids(true).has(st["id"]):
				meta.codex[String(st["id"])] = maxi(1, meta.codex_count(st["id"]))     # 借的不进仓库，带回来过也算点亮
		if n > 0:
			meta.regulars[String(npc)]["n"] = int(_row(meta, npc).get("n", 0)) + n
	var losses := 0 if out else int(meta.regulars.get("losses", 0)) + 1
	if losses > 0:
		meta.regulars["losses"] = losses
	else:
		meta.regulars.erase("losses")
	var deeds := {
		"lost_epic": _lost_epic(run, result),
		"stone_armor": out and run.board.items().any(func(i: ItemInstance) -> bool: return i.def.has_tag(&"armor") and i.def.material in [&"stone", &"clay"]),
		"empty_handed": out and Feats.bag_count(run) == 0,
		"first_core": result.boss_cleared,
		"big_haul": out and result.balance >= BIG_HAUL,
		"three_losses": losses >= LOSSES,
		"left_pawn": PawnBoard.left(run) > 0,
		"tried_loan": run.tally.has(REFUSED),
	}
	var own := RoleRun.by_id(result.character_id).talked_about(out)
	if own != "":
		deeds[own] = true
	for id: String in deeds:
		if deeds[id]:
			_owe(meta, id)


## LINK-01：接着走下一张图之前，先把第一张图上办成的算进去（只认写明了哪张图的那几段，别的等整趟结算）
static func on_leg(meta: MetaState, run: RunState, first: Dictionary) -> void:
	for npc: StringName in STAGES:
		var st := stage(meta, npc)
		if st.is_empty() or not heard(meta, npc) or String(st.get("chapter", "")) != String(first["chapter"]):
			continue
		var n := 0
		if st["need"] == CHEST:
			n = int(first.get(CHESTS, 0))
		elif st["need"] == CARRY and (_carries(run, st["id"]) or first["sent"].any(func(d: Dictionary) -> bool: return String(d.get("def", "")) == String(st["id"]))):
			n = 1
			meta.codex[String(st["id"])] = maxi(1, meta.codex_count(st["id"]))
		if n > 0:
			meta.regulars[String(npc)]["n"] = int(_row(meta, npc).get("n", 0)) + n


static func _carries(run: RunState, id: StringName) -> bool:
	return run.board != null and run.board.items().any(func(i: ItemInstance) -> bool: return i.def.id == id)


static func _lost_epic(run: RunState, result: RunResult) -> bool:
	var epic := func(i: ItemInstance) -> bool: return i.def.has_tag(&"weapon") and i.def.rarity >= 3
	return result.lost_items.any(epic) or run.board.items().any(func(i: ItemInstance) -> bool: return epic.call(i) and i.is_broken())
#endregion


#region 几句话
static func _owe(meta: MetaState, id: String) -> void:
	if _list(meta, "said").has(id) or _list(meta, "due").has(id):
		return
	meta.regulars["due"] = _list(meta, "due") + [id]


static func _list(meta: MetaState, key: String) -> Array:
	return meta.regulars.get(key, []) if meta != null else []


## 带出过多少种贵重物；没有这项记录时看仓库里现有的
static func kinds_out(meta: MetaState, items: ItemDatabase) -> int:
	var n := 0
	for id in meta.extracted_defs:
		var d := items.get_def(StringName(String(id))) if items != null else null
		if d != null and d.has_tag(ItemDef.VALUABLE):
			n += 1
	return n if n > 0 else kinds_owned(meta, ItemDef.VALUABLE).size()


## 这位见面该说的那句，说一次就记下；没有 = 空串
static func recall(meta: MetaState, npc: StringName, items: ItemDatabase) -> String:
	if meta == null or not LINES.has(npc):
		return ""
	if npc == NpcDef.STALL_KEEPER and kinds_out(meta, items) >= KINDS:
		_owe(meta, "thirty_kinds")
	for id: String in _list(meta, "due"):
		if LINES[npc].has(id):
			meta.regulars["due"] = _list(meta, "due").filter(func(x: String) -> bool: return x != id)
			meta.regulars["said"] = _list(meta, "said") + [id]
			return Names.pick(LINES[npc][id], LINES[npc][id]["zh"])
	return ""
#endregion


#region 三样便利
static func has_perk(meta: MetaState, npc: StringName) -> bool:
	return done(meta, npc) >= 3


## 铁匠：这次回来还没用过那一捆
static func free_arrows(meta: MetaState) -> bool:
	return has_perk(meta, NpcDef.BLACKSMITH) and int(meta.regulars.get("free_at", -1)) != meta.runs


static func use_free_arrows(meta: MetaState) -> void:
	if free_arrows(meta):
		meta.regulars["free_at"] = meta.runs


## 店主：散货摊多的那一件要哪一类（空 = 哪一类都行）
static func extra_kind(meta: MetaState) -> StringName:
	return StringName(String(meta.regulars.get("kind", "")))


static func set_extra_kind(meta: MetaState, kind: StringName) -> void:
	meta.regulars["kind"] = String(kind)
	meta.changed.emit()


static func is_extra(entry: Dictionary) -> bool:
	return bool(entry.get("regular", false))


## 摊主：散货摊上这件珍宝转手能卖多少；不用写 = -1
static func resale(meta: MetaState, def: ItemDef, ratio: float) -> int:
	if not has_perk(meta, NpcDef.STALL_KEEPER) or def == null or not def.has_tag(&"treasure"):
		return -1
	return MetaState.sell_price_of(ItemInstance.create_preview(def, 0, 1), ratio)
#endregion


## 读档：缺的、认不得的都当没有
static func read(d: Variant) -> Dictionary:
	var out := {}
	if not d is Dictionary:
		return out
	for npc: StringName in STAGES:
		var row: Variant = d.get(String(npc), null)
		if not row is Dictionary:
			continue
		var keep := {"done": clampi(int(row.get("done", 0)), 0, 3)}
		for k in ["at", "n"]:
			if row.has(k):
				keep[k] = int(row[k])
		if bool(row.get("heard", false)):
			keep["heard"] = true
		if row.get("offer") is Array:
			keep["offer"] = (row["offer"] as Array).map(func(x: Variant) -> String: return String(IdAliases.item(StringName(String(x)))))
		out[String(npc)] = keep
	for k in ["said", "due"]:
		if d.get(k) is Array:
			out[k] = (d[k] as Array).map(func(x: Variant) -> String: return String(x))
	for k in ["losses", "free_at"]:
		if d.has(k):
			out[k] = int(d[k])
	if String(d.get("kind", "")) != "":
		out["kind"] = String(d["kind"])
	return out
