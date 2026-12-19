## MOD-585 宿主接点与真实一局的驱动。流程层（GameFlow）由测试 / 工具造好传进来；这里只走宿主的真实入口：
## GameFlow.begin → RunState.pick_spawn / choose_starting_faith → LevelModule.gain / offer / pick → NatureCyclePerk.on_pick → NatureGifts.pool / roll / give。
## 自然出现 = 真实 offer() 摆出来的牌；替换候选 = 欠一次普通选牌时把摆的牌换成指定那张再 pick（宿主 pick 照走）；
## 人为缺数据只在这一局自己的副本上（道具表、牌表各复制一份再改），原表不动。开关只存 "mod585" = {cfg}，记录现算不进存档。
class_name Mod585Run
extends RefCounted

const KEY := "mod585"
const KIT := &"standard"
const FAITH := &"nature"
const CHAPTER := "res://data/chapters/free_mode.tres"

const HOST_POINTS := [
	{"at": "core/run/modules/level_module.gd eligible", "use": "候选资格：牌表行、buff_defs 启用、只拿一次、神、after / upgrade_of / excludes / removes / solo / when / requires"},
	{"at": "core/run/modules/level_module.gd offer / _draw / _weighted", "use": "没摆牌时现抽（draws +1）；只看资格与牌权重，不看赠物池"},
	{"at": "core/run/modules/level_module.gd pick / _apply_now", "use": "记 taken、消耗一次选牌，奉自然之神时调 NatureCyclePerk.on_pick"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd on_pick / sense_weights", "use": "药材感知 herb、食材感知 ingredient、培育 seed（skip）各抽一件 give"},
	{"at": "core/run/faith/nature_gifts.gd _base / pool / roll / rng_for / give", "use": "ItemDatabase.ids（锁着、不进随机来源的不给）→ SearchSession.candidates → SKIP → 按类；先抽档再档内平均；gift_n +1；放地上发 gifted"},
	{"at": "core/inventory/item_database.gd ids / set_locked", "use": "开局按局外解锁算锁着的道具；种子三件都带 requires_unlock"},
	{"at": "save / load", "use": "Mod585Run.save / restore（开关）"},
]

var flow: GameFlow = null
var run: RunState = null
var lv: LevelModule = null
var signals: Array = []
var book: Array = []


static func save(cfg: Mod585Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod585Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod585Config.from({})
	return Mod585Config.from(m["cfg"])


static func look(cfg: Mod585Config, r: RunState) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "audit": Mod585Pool.audit(r)}


#region 开局
## 自由模式（不讲解）、标准出装、种子 [param sd]、奉自然之神。
## [param pantheon] 真 = 存档里万神院已到、选好奉自然之神（GameFlow.faith_open 真，信仰道具不锁），信仰由 begin 按万神院的选择给；
## 假 = 存档没开信仰（begin 会把信仰清空、把带信仰标签的道具都锁上），开局后再强设信仰 —— 只作对照（MOD-573 的开法）
var pantheon := false
var faith_open := false
## 开局后信仰不是自然之神、由这里强设的
var forced := false
## 万神院里选神成功
var chose := false


static func open(p_flow: GameFlow, sd: int, p_pantheon: bool = true) -> Mod585Run:
	var p := Mod585Run.new()
	p.flow = p_flow
	p.pantheon = p_pantheon
	if p_pantheon:
		p_flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
		if not p_flow.meta.temples.has(FAITH):
			p_flow.meta.temples.append(FAITH)     # 存档状态：自然神殿已解锁（玩家走 visit → 一局 → finish_visit 后的样子）
		p.chose = Pantheon.choose(p_flow.meta, FAITH)     # 万神院里选好下一局奉自然之神（begin 按这个给信仰）
	var ch := (load(CHAPTER) as ChapterDef).duplicate() as ChapterDef
	ch.coaches = {}
	p_flow.chapters = [ch] as Array[ChapterDef]
	var kit: LoadoutDef = null
	for l in p_flow.loadouts:
		if l.id == KIT:
			kit = l
	p.faith_open = p_flow.faith_open()
	p.run = p_flow.begin(ch, kit, sd, [] as Array[int], null, [], null, &"", 0, -1, 0, 0, &"", null, FAITH)
	if p.run == null:
		return p
	if p.run.phase == RunState.Phase.PICK_SPAWN:
		p.run.pick_spawn(p.run.map.entry_ids[0])
	if p.run.selected_faith != FAITH:
		p.forced = true
		p.run.choose_starting_faith(FAITH)
	p.lv = LevelModule.of(p.run)
	p.lv.gifted.connect(p._on_gifted)
	return p


func close() -> void:
	if lv != null and lv.gifted.is_connected(_on_gifted):
		lv.gifted.disconnect(_on_gifted)


func _on_gifted(inst: ItemInstance, on_ground: bool) -> void:
	signals.append({"uid": inst.uid if inst != null else -1, "def": String(inst.def.id) if inst != null and inst.def != null else "",
		"r": inst.def.rarity if inst != null and inst.def != null else -1, "says_ground": on_ground, "at": where(inst.uid) if inst != null else "none"})


func where(uid: int) -> String:
	if run.storage.has_item(uid):
		return "地上"
	if run.board.get_item(uid) != null:
		return "背包"
	return "都没有"


## 升到欠一次普通选牌（经验按宿主 gain 加，来源 battle）
func level_up() -> bool:
	var before := lv.level()
	var pr := lv.progress()
	if pr.y <= 0:
		return false
	lv.gain(float(pr.y - pr.x) / lv.mult() + 0.01, &"battle")
	return lv.level() > before
#endregion


#region 拿一张，记下前后
func _take(i: int, how: String, cards: Array) -> Dictionary:
	var cid: StringName = cards[i] if i >= 0 and i < cards.size() else &""
	var gift := Mod585Pool.CARDS.has(cid)
	var a: Dictionary = Mod585Pool.audit(run)[cid] if gift else {}
	var fp0 := Mod585Pool.fingerprint(run)
	var n0 := signals.size()
	var got := lv.pick(i)
	var fp1 := Mod585Pool.fingerprint(run)
	var gifts: Array = signals.slice(n0)
	for g in gifts:
		g["at_end"] = where(int(g["uid"]))
	var row := {"how": how, "level": lv.level(), "offer": cards.map(func(c: StringName) -> String: return String(c)), "card": String(cid),
		"picked": String(got), "gift_card": gift, "class": a.get("class", ""), "eligible": a.get("eligible", lv.eligible(cid)),
		"why": a.get("why", []), "pool": a.get("pool", -1), "verdict": a.get("verdict", ""), "predict": a.get("next", ""),
		"text": a.get("text", lv.card_text(cid)), "gifts": gifts, "gift_n": int(fp1["gift_n"]) - int(fp0["gift_n"]),
		"ground": int(fp1["ground"]) - int(fp0["ground"]), "board": int(fp1["board"]) - int(fp0["board"]),
		"draws": int(fp1["draws"]) - int(fp0["draws"])}
	row["outcome"] = outcome(row)
	book.append(row)
	return row


static func outcome(row: Dictionary) -> String:
	if not bool(row["gift_card"]):
		return "非赠物牌"
	if not (row["gifts"] as Array).is_empty():
		return "给了"
	match String(row["class"]):
		Mod585Pool.IMMEDIATE:
			return "空池未给" if int(row["pool"]) == 0 else "未给（池非空）"
		Mod585Pool.LATER:
			return "正常未触发"
	return "不给道具"


## 自然出现：真实 offer() 摆的牌；有赠物牌挑赠物牌（即时的先），没有挑第一张。[param looks] 每次挑之前只读核对几遍
func natural(steps: int, looks: int = 0) -> Array:
	var out: Array = []
	for s in steps:
		if lv.pending() <= 0 and not level_up():
			break
		for k in looks:
			Mod585Pool.audit(run)
		var cards := lv.offer()
		if cards.is_empty():
			break
		var at := 0
		var best := -1
		for j in cards.size():
			var c: Dictionary = Mod585Pool.CARDS.get(cards[j], {})
			if c.is_empty() or String(c["class"]) == Mod585Pool.NONE:
				continue
			if best < 0 or (String(c["class"]) == Mod585Pool.IMMEDIATE and String(Mod585Pool.CARDS[cards[best]]["class"]) != Mod585Pool.IMMEDIATE):
				best = j
		if best >= 0:
			at = best
		out.append(_take(at, "自然出现", cards))
	return out


## 替换候选：欠一次普通选牌，把摆的牌换成 [param cid]（offer_ids 改写、不抽签），再走宿主 pick
func replace(cid: StringName) -> Dictionary:
	while int(lv.call("_regular_left")) <= 0:
		if not level_up():
			break
	lv.offer_ids = [String(cid)] as Array[String]
	lv.offer_qual = false
	return _take(0, "替换候选", lv.offer())
#endregion


#region 人为缺数据（只在这一局的副本上）
## 道具表换成副本，再把 [param kind] 这一类全锁上 → 空池
func lock_kind(kind: StringName) -> Array:
	var db := ItemDatabase.new()
	db._defs = run.items._defs.duplicate()
	db._locked = run.items._locked.duplicate()
	var locked: Array = []
	for d in NatureGifts.pool(run, kind):
		db._locked[d.id] = true
		locked.append(String(d.id))
	run.items = db
	return locked


## 牌表换成副本，把 [param cid] 的 w0..w4 改成 [param w]（只这一局）
func set_weights(cid: StringName, w: Array) -> void:
	var defs: Dictionary = run.buff_defs.duplicate()
	var def := (lv.card_def(cid) as RunBuffDef).duplicate() as RunBuffDef
	def.effects = def.effects.duplicate()
	var gc: GodCard = null
	for i in def.effects.size():
		if def.effects[i] is GodCard:
			gc = (def.effects[i] as GodCard).duplicate() as GodCard
			gc.values = gc.values.duplicate()
			def.effects[i] = gc
	if gc == null:
		return
	for r in w.size():
		gc.values["w%d" % r] = float(w[r])
	defs[cid] = def
	run.buff_defs = defs
#endregion
