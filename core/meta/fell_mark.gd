## FELL-01 上回倒下的地方（docs/plans/2026-12-24-where-you-fell.md）：在一张主图战败以后，下次再去，差不多深的一个普通点上插着一根木棍。
##
## - 记在 [member MetaState.fell]：图 → 上回那一次（[method after_run]）；空字典 = 看过了或撤离过，没有了。
##   更早的存档没有这一项，就看对局记录里最近一次是不是倒在那儿（只知道倒下过，写不出经过）。
## - 经过只记几个编号（第几秒、谁、哪件、还剩几份药），打输那一刻从战斗记录里取（[method note_battle]），名字显示时现查。
##   回放簿只留一局，等下次再来时早换掉了，所以这几个数得自己带着。
## - 开局 [method place] 挑一个点，写 `node.content` 的 [constant KEY]：走上去先弹这一则，看完再照这个点原来的来，点本身不动。
##   这一局选了什么记在 `map.layout_meta` 的 [constant KEY]，跟着图存。没倒下过的局什么也不写、随机数也不动
class_name FellMark
extends RefCounted

const KEY := "fell"
## 三则只差第一项：上回那种敌人这局还有 / 没有或不知道是谁 / 不是打输的
const FOE := &"event_fell_foe"
const PLAIN := &"event_fell_plain"
const LATE := &"event_fell_late"
const FOE_PCT := 15
const PLAIN_PCT := 5
const CLOCK := 1
const CARDS := 1
const AMP := &"fell_mark"
## 普通敌人：战斗点上的和搜索时撞见的
const PLAIN_TYPES: Array[StringName] = [&"battle", &"search"]
## 各人绑的东西
const TOKENS := {
	&"andreus": &"rope_coil", &"astrologer": &"star_astrolabe", &"brutus": &"beast_hide", &"collector": &"cracked_bell",
	&"gambler": &"bone_dice", &"gardener": &"thorn_seed", &"marcus": &"round_shield", &"mechanist": &"brass_gear",
	&"merchant": &"wool_cloth", &"scavenger": &"bandage", &"tamer": &"antler",
}
## 打输了才会这样结束
const FIGHT_ENDS: Array[StringName] = [&"boss_lost", &"fatal_loss"]


#region 记
## 一场打输了：从战斗记录里取经过，记在 [member RunState.gallery]，下一场输了就换掉
static func note_battle(run: RunState, r: BattleResult, won: bool) -> void:
	var last := run.events.last_battle
	var enemy := String((last.get("content", {}) as Dictionary).get("enemy", ""))
	if won or r == null or r.log.is_empty() or enemy == "":
		return
	var out := {"enemy": enemy, "type": String(last.get("type", "")), "sec": floori(r.duration_sec()), "how": "time"}
	var hit: BattleEvent = null
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"amount") > 0:
			hit = e
		elif e.name == BattleEvent.DIED and e.side == 0:
			out["how"] = "fell"
			out["sec"] = floori(StatMath.to_float(e.time))
			break
	var key := DamageMeter.classify(hit, 1) if hit != null and out["how"] == "fell" else []
	if not key.is_empty():
		out["how"] = "hit"
		var by := _def_of(last.get("enemy", null), int(key[1])) if key[0] == DamageMeter.ITEM else ""
		if by != "":
			out["by"] = by
	var left := _unused(last.get("player", null), r)
	if left > 0:
		out["left"] = left
	run.gallery["lost"] = out


static func _def_of(spec: CombatantSpec, uid: int) -> String:
	var it := spec.item_of(uid) if spec != null else null
	return String(it.def_id) if it != null else ""


## 带着的药，从头到尾一次没用上的有几份
static func _unused(spec: CombatantSpec, r: BattleResult) -> int:
	if spec == null or spec.board == null:
		return 0
	var fired := {}
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0:
			fired[e.get_int(&"uid")] = true
	var n := 0
	for inst: ItemInstance in spec.board.items():
		if inst.def.tags.has(&"remedy") and not inst.def.is_bag and not fired.has(inst.uid):
			n += inst.stack_count()
	return n


## 体力是打输扣掉的，还是别的事扣掉的
static func note_spent(run: RunState, reason: StringName) -> void:
	if run.gallery.has("lost"):
		run.gallery["lost"]["paid"] = reason == &"battle_lost"


## 一局结束，和结算同一次落盘：倒下了就记，撤离了就清
static func after_run(meta: MetaState, run: RunState, result: RunResult) -> void:
	if meta == null or run == null or result == null or not _counts(run.chapter):
		return
	var at := String(run.chapter.id)
	if result.is_extracted():
		if meta.fell.has(at):
			meta.fell[at] = {}
		return
	var row := {"why": String(run.end_reason), "char": String(run.character_id)}
	if run.map != null and run.travel != null and run.map.has_node(run.travel.current_id):
		row["depth"] = roundi(float(EnemyPlacer.depths_of(run.map)[run.travel.current_id]) * 100.0)     # 存整数：读回来逐字节不变
	var lost: Dictionary = run.gallery.get("lost", {})
	if not lost.is_empty() and (FIGHT_ENDS.has(run.end_reason) or run.end_reason == &"vitality_depleted" and bool(lost.get("paid", false))):
		row["fight"] = lost.duplicate()
		(row["fight"] as Dictionary).erase("paid")
	meta.fell[at] = row


## 只有主图算
static func _counts(chapter: ChapterDef) -> bool:
	return chapter != null and chapter.main_role != &"" and not Feats.is_tutorial(chapter)


## 上回倒在 [param chapter_id] 的那一次；没有返回空
static func of(meta: MetaState, chapter_id: StringName) -> Dictionary:
	if meta == null:
		return {}
	if meta.fell.has(String(chapter_id)):
		return meta.fell[String(chapter_id)]
	for r in meta.history:
		var row := r as Dictionary
		if IdAliases.chapter(StringName(String(row.get("chapter", "")))) == chapter_id:
			return {"why": "", "char": String(row.get("character", ""))} if String(row.get("outcome", "")) == "defeated" else {}
	return {}


## 读档：只收认得的形状
static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for at in raw:
			if raw[at] is Dictionary:
				out[String(at)] = MapGraph.normalize(raw[at])
	return out
#endregion


#region 这一局
## 新开的一局：上回倒在这张图就挑一个点插上。返回放在哪个点，没放返回 -1
static func place(run: RunState, meta: MetaState) -> int:
	if run == null or run.map == null or run.travel == null or run.events == null or not _counts(run.chapter):
		return -1
	var row := of(meta, run.chapter.id)
	if row.is_empty():
		return -1
	var depths := EnemyPlacer.depths_of(run.map)
	var want := float(row.get("depth", 50)) / 100.0
	var reach := MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int]) if run.map.has_node(run.travel.current_id) \
		else MapGenerator.reachable_from(run.map, run.map.entry_ids)
	var best := INF
	var spots: Array[int] = []
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not reach.has(id) or id == run.travel.current_id or node.type == &"random" or PuzzleSpot.waiting(node) or not EventChain.free_spot(run, node):
			continue
		var gap := absf(float(depths[id]) - want)
		if gap < best - 0.0001:
			best = gap
			spots.clear()
		if gap < best + 0.0001:
			spots.append(id)
	if spots.is_empty():
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("fell:%s:%d" % [run.chapter.id, run.run_seed])
	var at := spots[rng.randi_range(0, spots.size() - 1)]
	var event := PLAIN
	if String(row["why"]) != "" and not row.has("fight"):
		event = LATE
	elif row.has("fight") and _here_again(run, row["fight"]):
		event = FOE
	run.map.get_node(at).content[KEY] = String(event)
	run.map.layout_meta[KEY] = {"node": at, "last": row.duplicate(true)}
	return at


## 上回那种敌人这局有没有
static func _here_again(run: RunState, fight: Dictionary) -> bool:
	if String(fight["type"]) == String(HunterSystem.TYPE):
		return run.hunters != null
	return run.map.node_ids().any(func(id: int) -> bool: return String(run.map.get_node(id).content.get("enemy", "")) == String(fight["enemy"]))


## 这个点上还插着没看：先弹哪一则；没有返回空
static func waiting(node: MapNode) -> StringName:
	return StringName(String(node.content.get(KEY, ""))) if node != null else &""


static func _book(run: RunState) -> Dictionary:
	return run.map.layout_meta.get(KEY, {}) if run != null and run.map != null else {}


## 地图上写的字：{点号: 字}
static func marks(run: RunState) -> Dictionary:
	var at := int(_book(run).get("node", -1))
	return {at: UiText.t("fell.mark")} if at >= 0 and run.map.has_node(at) and waiting(run.map.get_node(at)) != &"" else {}


## 看过了，[param pick] 是选了哪一项。局外那份也清掉
static func seen(ctx: EventContext, pick: StringName) -> void:
	ctx.node.content.erase(KEY)
	(ctx.graph.layout_meta[KEY] as Dictionary)["pick"] = String(pick)
	if ctx.meta != null:
		ctx.meta.fell[String(ctx.chapter)] = {}


static func _picked(run: RunState, pick: StringName) -> bool:
	return String(_book(run).get("pick", "")) == String(pick)


## 行动钟多几点
static func clock_extra(run: RunState) -> int:
	return CLOCK if _picked(run, &"clock") else 0


## 下一次升级多几张可选的
static func extra_cards(run: RunState) -> int:
	return CARDS if _picked(run, &"card") else 0


## 多出来的那张已经摆上了
static func cards_dealt(run: RunState) -> void:
	if _picked(run, &"card"):
		_book(run)["pick"] = "card_dealt"


## 带着它的那一批选完了
static func cards_used(run: RunState) -> void:
	if _picked(run, &"card_dealt"):
		_book(run)["pick"] = "card_used"


## 真开打那一刻：记住了的那种敌人，伤害多几成
static func before_battle(run: RunState, me: CombatantSpec, enemy: StringName, type: StringName) -> void:
	var pct := 0
	if _picked(run, &"foe") and String(((_book(run)["last"] as Dictionary)["fight"] as Dictionary)["enemy"]) == String(enemy):
		pct = FOE_PCT
	elif _picked(run, &"plain") and PLAIN_TYPES.has(type):
		pct = PLAIN_PCT
	if pct > 0:
		me.amps.append(DamageAmp.make(AMP, pct))
		me.passives.append(PassiveNote.make(AMP, UiText.t("fell.note"), 1, [], UiText.t("fell.note_desc") % pct))
#endregion


#region 说给玩家的
## 事件里的占位符。没有记号的局都是空串
static func words(run: RunState) -> Dictionary:
	var last: Dictionary = _book(run).get("last", {})
	var out := {"fell_line": "", "fell_token": "", "fell_foe": "", "fell_foe_pct": FOE_PCT, "fell_plain_pct": PLAIN_PCT, "fell_clock": CLOCK, "fell_cards": CARDS}
	if last.is_empty():
		return out
	out["fell_line"] = line(last, run.enemies, run.items)
	var token := run.items.get_def(TOKENS.get(StringName(String(last["char"])), &"bandage")) if run.items != null else null
	out["fell_token"] = Names.of(token) if token != null else ""
	var foe := run.enemies.enemy(StringName(String((last.get("fight", {}) as Dictionary).get("enemy", "")))) if run.enemies != null else null
	out["fell_foe"] = Names.of(foe) if foe != null else ""
	return out


## 上回是怎么输的。四段：什么时候、谁、用什么、还剩什么；没有的不写
static func line(last: Dictionary, enemies: EnemyDatabase, items: ItemDatabase) -> String:
	var f: Dictionary = last.get("fight", {})
	if f.is_empty():
		return UiText.t({"time_out": "fell.late", "vitality_depleted": "fell.spent"}.get(String(last["why"]), "fell.unknown"))
	var foe := enemies.enemy(StringName(String(f["enemy"]))) if enemies != null else null
	if foe == null:
		return UiText.t("fell.unknown")
	var by := items.get_def(StringName(String(f.get("by", "")))) if items != null and f.has("by") else null
	var out := ""
	match String(f["how"]):
		"hit":
			out = UiText.t("fell.hit_by") % [int(f["sec"]), Names.of(foe), Names.of(by)] if by != null else UiText.t("fell.hit") % [int(f["sec"]), Names.of(foe)]
		"fell":
			out = UiText.t("fell.fell") % [int(f["sec"]), Names.of(foe)]
		_:
			out = UiText.t("fell.time") % Names.of(foe)
	return out + (UiText.t("fell.left") % int(f["left"]) if int(f.get("left", 0)) > 0 else "")
#endregion
