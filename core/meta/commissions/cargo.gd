## CARGO-01 难带的货（docs/plans/2026-12-24-awkward-cargo.md）：营地「捎货」一栏的六件货、各自的脾气、坏了几档、送到给什么。
##
## - 栏上那件只看出征过几次（[method offer]），不占存档；每次出征回来换一件。接了记在 [member MetaState.cargo]：{"id", "chapter"}。
## - 货是借来的（[constant LoanCase.CARGO]）：不能卖、拆、存、押，不进仓库。路上的事在 [CargoModule]。
## - 坏了多少记在那件自己身上（[constant HURT]），悬浮窗、棋盘上的小字都看它
class_name Cargo
extends RefCounted

const EGGS := &"cargo_eggs"
const GLASS := &"cargo_glass"
const FISH := &"cargo_ice_fish"
const HOUND := &"cargo_hound"
const SEAL := &"cargo_seal_box"
const BELL := &"cargo_bell"

## 实例状态里的键：坏了几下（碎了几颗、几道划痕、化了几格、叫了几声、裂了几道）
const HURT := "cargo_hurt"
const EGG_COUNT := 6
const ICE_COUNT := 6
## 每几步化一格冰；化了这么几格还算完好
const MELT_STEPS := 3
const MELT_SPARE := 3
const WORST := 3

## 酬劳按那一方的声望分四档（作者 2026-12-24：奖励按档次升级）：到这些声望升一档；每档完好送到的金币、声望、挑的东西多几倍
const GRADES: Array[int] = [0, 25, 50, 75]
const PAYS: Array[int] = [60, 90, 120, 150]
const REPS: Array[int] = [5, 6, 7, 8]
const GOODS: Array[float] = [1.0, 1.5, 2.0, 2.5]
const REP_WORST := 1
## 从最值钱的几样里抽，抽几样
const POOL := 5
const PICKS := 3

const ROWS := {
	EGGS: {"faction": &"growers",
		"temper": {"zh": "正上方不能压东西。每打一场，上面压着一格就碎一颗。", "en": "Nothing may sit directly above it. After each battle, every covered cell above breaks one egg."},
		"good": {"zh": "六颗。她数了两遍。", "en": "Six. She counted them twice."},
		"bad": {"zh": "还剩这些？……够做一顿的。", "en": "This is what's left? ...Enough for one meal."}},
	GLASS: {"faction": &"society",
		"temper": {"zh": "出发以后不能转方向。每走一步，四边挨着金属就多一道划痕。", "en": "It can't be turned once you set out. Each step beside metal adds a scratch."},
		"good": {"zh": "他对着光看了很久，看的不是玻璃。", "en": "He held it to the light for a long time. It wasn't the glass he was looking at."},
		"bad": {"zh": "有划痕也是窗户。", "en": "A window with scratches is still a window."}},
	FISH: {"faction": &"greylamp",
		"temper": {"zh": "每走 3 步化一格冰，轻 1 重。挨着冰霜的东西就不化。", "en": "Every 3 steps one block of ice melts and it weighs 1 less. Beside something icy, it doesn't melt."},
		"good": {"zh": "还冻着。今晚有客人。", "en": "Still frozen. We have guests tonight."},
		"bad": {"zh": "那就今晚吃吧。", "en": "Then we eat it tonight."}},
	HOUND: {"faction": &"hunters",
		"temper": {"zh": "要挨着食物。没挨着时，每走一步它自己挪一格；挪不动就叫，最近的猎手走近一步。", "en": "It wants food beside it. Without any, it shifts one cell each step. If it can't, it barks and the nearest hunter comes a step closer."},
		"good": {"zh": "它回头看了你一眼，然后跑了。", "en": "It looked back at you once, then ran."},
		"bad": {"zh": "它倒是挺喜欢你。", "en": "Well, it seems to like you."}},
	SEAL: {"faction": &"envoy",
		"temper": {"zh": "一路不能挪位置。每挪一次，封条裂一道。", "en": "It must stay where it is. Every move cracks the seal once."},
		"good": {"zh": "没有动过。好。", "en": "Not moved. Good."},
		"bad": {"zh": "你没打开。我看得出来，是颠的。", "en": "You didn't open it. I can tell. It was the road."}},
	BELL: {"faction": &"pantheon",
		"temper": {"zh": "放在背包最下一排时，超重多花的时间免掉一半。", "en": "In the lowest row of your bag, it waives half the extra time from being overweight."},
		"good": {"zh": "等你走远了，他们才敲。", "en": "They waited until you were far away before they rang it."},
		"bad": {}},
}


static func is_cargo(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and ROWS.has(inst.def.id) and String(inst.state.get(ItemInstance.ISSUED_KEY, "")) == LoanCase.CARGO


static func make(def: ItemDef, uid: int = ItemInstance.NONE) -> ItemInstance:
	var inst := LoanCase.make(def, uid)
	if inst != null:
		inst.state[ItemInstance.ISSUED_KEY] = LoanCase.CARGO
	return inst


static func faction_of(id: StringName) -> StringName:
	return ROWS[id]["faction"] if ROWS.has(id) else &""


static func temper_of(id: StringName) -> String:
	return UiText.pick(ROWS[id]["temper"]) if ROWS.has(id) else ""


## 这件货喜欢挨着什么：冻鱼挨着冰霜的不化，猎犬挨着食物不乱跑
static func likes(id: StringName, def: ItemDef) -> bool:
	return (id == FISH and icy(def)) or (id == HOUND and def.has_tag(&"food"))


## 挨着它的货不化：冰霜的东西
static func icy(def: ItemDef) -> bool:
	return def.has_tag(&"ice") or def.crystal_family == &"frost" \
		or def.applies.any(func(a: ElementApply) -> bool: return a != null and a.buff != null and a.buff.element == &"ice")


#region 坏了几档
static func hurt_of(inst: ItemInstance) -> int:
	return maxi(0, int(inst.state.get(HURT, 0))) if inst != null else 0


## 最多坏几下
static func most(id: StringName) -> int:
	return {EGGS: EGG_COUNT, FISH: ICE_COUNT, BELL: 0}.get(id, WORST)


## 完好 = 0，坏到底 = [constant WORST]。鸡蛋两颗一档，冰化过了三格以后一格一档，别的一下一档
static func tier_of(id: StringName, hurt: int) -> int:
	match id:
		EGGS:
			return clampi(ceili(hurt / 2.0), 0, WORST)
		FISH:
			return clampi(hurt - MELT_SPARE, 0, WORST)
		BELL:
			return 0
	return clampi(hurt, 0, WORST)


## 现在什么样：「6 颗」「2 道划痕」；没什么可说 = 空
static func state_text(id: StringName, hurt: int) -> String:
	match id:
		EGGS:
			return UiText.t("cargo.eggs_left") % (EGG_COUNT - hurt)
		FISH:
			return UiText.t("cargo.ice_left") % (ICE_COUNT - hurt)
		GLASS:
			return UiText.t("cargo.scratches") % hurt if hurt > 0 else ""
		HOUND:
			return UiText.t("cargo.barks") % hurt if hurt > 0 else ""
		SEAL:
			return UiText.t("cargo.cracks") % hurt if hurt > 0 else ""
	return ""


## 画在那件右下角的数：鸡蛋剩几颗、冰剩几格；别的不画
static func badge_of(inst: ItemInstance) -> String:
	if not is_cargo(inst) or not inst.def.id in [EGGS, FISH]:
		return ""
	return str(most(inst.def.id) - hurt_of(inst))


## 现在接这一方的货算第几档（0 起）
static func grade_of(meta: MetaState, faction: StringName) -> int:
	var rep := meta.commissions.rep_of(faction) if meta != null else 0
	var out := 0
	for i in GRADES.size():
		if rep >= GRADES[i]:
			out = i
	return out


## 坏一档少四分之一，坏到底还有四分之一
static func pay_of(tier: int, grade: int = 0) -> int:
	return roundi(PAYS[grade] * (4 - mini(tier, WORST)) / 4.0)


static func rep_for(tier: int, grade: int = 0) -> int:
	return REP_WORST if tier >= WORST else REPS[grade]


## 交货点那一句
static func line_of(id: StringName, tier: int) -> String:
	return UiText.pick(ROWS[id]["bad" if tier > 0 else "good"]) if ROWS.has(id) else ""
#endregion


#region 营地
## 现在的六件里能上栏的：那一方在营地
static func open_ids(meta: MetaState) -> Array[StringName]:
	var out: Array[StringName] = []
	if meta != null:
		var here := Commissions.here(meta.commissions)
		for id: StringName in ROWS:
			if here.has(faction_of(id)):
				out.append(id)
	return out


## 栏上现在这件 {"id", "chapter"}：接了的就是它；没接的按出征过几次定，和上一次不重样。[param maps] = 去得了的主图。没有 = 空
static func offer(meta: MetaState, maps: Array[StringName]) -> Dictionary:
	if taken(meta):
		return meta.cargo
	var ids := open_ids(meta)
	if ids.is_empty() or maps.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cargo_map:%d" % meta.runs)
	return {"id": String(_nth(ids, meta.runs)), "chapter": String(maps[rng.randi_range(0, maps.size() - 1)])}


## 第 [param n] 趟轮到哪件：几件洗成一轮，轮完再洗；两轮相接处也不重样
static func _nth(ids: Array[StringName], n: int) -> StringName:
	@warning_ignore("integer_division")
	var turn := n / ids.size()
	if ids.size() < 3:
		return ids[n % ids.size()]
	var order := _shuffled(ids, turn)
	if turn > 0 and _shuffled(ids, turn - 1)[-1] == order[0]:
		order.insert(1, order.pop_front())
	return order[n % ids.size()]


static func _shuffled(ids: Array[StringName], turn: int) -> Array[StringName]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("cargo:%d" % turn)
	var left := ids.duplicate()
	var out: Array[StringName] = []
	while not left.is_empty():
		out.append(left.pop_at(rng.randi_range(0, left.size() - 1)))
	return out


static func taken(meta: MetaState) -> bool:
	return meta != null and not meta.cargo.is_empty()


static func take(meta: MetaState, maps: Array[StringName]) -> bool:
	if meta == null or taken(meta):
		return false
	var got := offer(meta, maps)
	if got.is_empty():
		return false
	meta.cargo = got
	meta.changed.emit()
	return true


## 不带了：没有代价，栏上还是这一件
static func give_up(meta: MetaState) -> bool:
	if not taken(meta):
		return false
	meta.cargo = {}
	meta.changed.emit()
	return true


## 去 [param chapter] 这张图要带哪件（没接、不是这张图 = 空）
static func wanted(meta: MetaState, chapter: StringName) -> StringName:
	return StringName(String(meta.cargo["id"])) if taken(meta) and String(meta.cargo["chapter"]) == String(chapter) else &""


static func from_save(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not ROWS.has(StringName(String((raw as Dictionary).get("id", "")))) or String((raw as Dictionary).get("chapter", "")) == "":
		return {}
	return {"id": String(raw["id"]), "chapter": String(raw["chapter"])}


## 送到以后从这几样里挑：[{"id", "n"}]。那一方回礼里现在给得出的，取最值钱的几样抽三样，件数按这一方的档次加
static func choices(meta: MetaState, faction: StringName, items: ItemDatabase, run_seed: int) -> Array[Dictionary]:
	var f := Commissions.faction(faction)
	var best := {}
	for row: Dictionary in f.gift_rows if f != null else [] as Array[Dictionary]:
		var counts := {}
		for id: String in row.get("items", {}):
			counts[StringName(id)] = int(row["items"][id])
		for id in FactionGifts.choices(meta, row, items):
			counts[id] = maxi(int(counts.get(id, 0)), int(row.get("each", 1)))
		for id: StringName in counts:
			if FactionGifts.giveable(id, items):
				best[id] = maxi(int(best.get(id, 0)), counts[id])
	var ids := best.keys()
	var worth := func(id: StringName) -> int: return ItemValue.of(items.get_def(id)) * int(best[id])
	ids.sort_custom(func(a: StringName, b: StringName) -> bool:
		return worth.call(a) > worth.call(b) if worth.call(a) != worth.call(b) else String(a) < String(b))
	ids = ids.slice(0, POOL)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:cargo_reward" % run_seed)
	var more := GOODS[grade_of(meta, faction)]
	var out: Array[Dictionary] = []
	while out.size() < PICKS and not ids.is_empty():
		var id: StringName = ids.pop_at(rng.randi_range(0, ids.size() - 1))
		out.append({"id": String(id), "n": floori(int(best[id]) * more)})
	return out


## 一局结算：送到了加声望（战败也算）；带出去过的不管怎样都从手头去掉，栏上换下一件。
## 返回 {"id", "name", "end": delivered / returned / lost, "rep"}；这一局没带货 = 空
static func settle(meta: MetaState, run: RunState, extracted: bool, items: ItemDatabase) -> Dictionary:
	var mod := run.modules.get(CargoModule.ID) as CargoModule if run != null else null
	if meta == null or mod == null or mod.cargo == &"":
		return {}
	meta.cargo = {}
	var out := {"id": String(mod.cargo), "name": Names.of(items.get_def(mod.cargo)), "end": "delivered" if mod.delivered else ("returned" if extracted else "lost"), "rep": 0}
	if mod.delivered:
		out["rep"] = Commissions.move_rep(meta, faction_of(mod.cargo), rep_for(mod.tier, mod.grade), items)
	return out
#endregion
