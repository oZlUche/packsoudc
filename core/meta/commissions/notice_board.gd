## 342 B2（报告 341 第三、十一节）：常规委托的告示栏 —— 钉位、到期、回营补位，纸条按阵营的数量模板现掷。
##
## - 栏上 [constant PINS] 个钉位；第一次有一方开放常规（[method Commissions.regular_open]）时贴 [constant FIRST_FILL] 张。
## - 没接的纸条贴出时带 [constant LIFE] 局；每结算一局减 1，到 0 撤下。接下之后不再到期，进「手头」（[constant Commissions.SLOTS] 份）。
## - 每局回营：先扣时限，再给每个空钉位掷一次（[constant REFILL_CHANCE]），补完栏上没接的少于 [constant FLOOR] 张就补到够。
## - 396 第九节（作者 11-26 00:08 选 A）：每次贴完，开放了常规的每一方栏上至少有一张自己的（没接的）纸条；钉位满了就顶掉一方多出来的那张里最快到期的（[method _floor_each]）。
## - 抽什么：开放了常规的几方轮着来（优先栏上还没有的那方）；目标取自这一方的 [member FactionDef.regular]，
##   再掷短 / 常规 / 长单（[constant BANDS]），数量在那一档里掷。酬金 = 件数 × 单份酬值 × 档系数（[constant BAND_MULT]），声望按这一方的 [member FactionDef.note_rep]（389 第八节）。
## - 449（作者 12-05「随着阵营等级提高，刷出来的委托要求的道具和最低难度要求也要增加」）：这一方声望从开放常规委托那一点起每满 [constant STEP_REP] 升一阶（[method step_of]），
##   每张纸条在「这一阶」和「低一阶」里掷一个（[method _roll_step]）。交货单按阶抬稀有度下限（`params.min`，到模板的 `cap` 为止）；
##   局里办的单按阶抬最低难度（`params.min_a`，到玩家已开放的最高进阶为止）。门槛到顶后，多出的阶每阶 +1 件。酬金跟着门槛涨（[method _funds_mult]）。
## - 全用「市场种子 + 第几局」定死：读档重进刷不出别的。
## 纸条存在 [member CommissionBook.notes]（id → 纸条），[method Commissions.def] 认它（[method def_of]）。
class_name NoticeBoard
extends RefCounted

const PINS := 6
const FIRST_FILL := 4
const LIFE := 3
const REFILL_CHANCE := 0.5
const FLOOR := 2
## 目标种类 → 三档的数量区间（短单 / 常规单 / 长单）
const BANDS := {
	&"defeat_enemies": [[1, 2], [3, 4], [5, 6]],
	&"hand_in": [[1, 2], [3, 5], [6, 8]],
	&"visit_nodes": [[1, 1], [2, 2], [3, 4]],
	&"visit_tracks": [[1, 1], [2, 2], [3, 3]],     # GUILD-01：到访足迹点
	&"near_beast": [[1, 1], [2, 2], [3, 3]],     # GUILD-02：野兽旁边的点
	&"watch_beast": [[1, 1], [1, 1], [2, 2]],     # GUILD-02：观察几头野兽
	&"altar_offer": [[1, 1], [2, 2], [3, 3]],     # 377：万神院
	&"faith_levels": [[3, 4], [5, 7], [8, 10]],
	&"carry_kinds": [[1, 1], [2, 2], [3, 3]],     # NOTE-01：带出几种 / 晶石计件
	&"visit_kinds": [[2, 2], [3, 3], [4, 4]],     # NOTE-01：到访几种
	&"nursery_harvest": [[1, 1], [2, 2], [3, 3]],     # NOTE-01：苗圃收获几次
	&"altar_visit": [[1, 1], [1, 1], [2, 2]],     # NOTE-01：到访几座神坛
	&"sell_found": [[1, 2], [3, 4], [5, 6]],     # ENVOY-01：卖出几件本局捡的
}
## NOTE-01：每方贴纸条时先试新模板（模板里 `"fresh": true` 的）的机会；其余照旧从老模板里抽
const FRESH_CHANCE := 0.3
const BAND_MULT := [1.0, 1.05, 1.10]
## 449：声望每满这么多升一阶
const STEP_REP := 25
## 449：交货单稀有度下限 → 酬金系数（普通 / 优良 / 稀有 / 史诗 / 传说）
const RARITY_MULT := [1.0, 1.6, 2.5, 4.0, 6.0]
## 449：局里办的单每高一级最低难度，酬金 +20%
const MIN_A_MULT := 0.2
## 449：最高进阶（ascension_1..12）
const MAX_A := 12
## 纸条 id 的前缀
const PREFIX := "note_"


## 纸条 → 委托定义（模板、一步、营地或现场按目标定）
static func def_of(id: String, note: Dictionary) -> CommissionDef:
	var d := CommissionDef.new()
	d.id = StringName(id)
	d.faction = StringName(String(note.get("faction", "")))
	d.tier = CommissionDef.TEMPLATE
	d.min_rep = 0
	var f := Commissions.faction(d.faction)
	d.reputation = maxi(1, f.note_rep) if f != null else 1
	if JointNotes.is_joint(note):     # JOINT-01
		d.partner = StringName(String(note["partner"]))
		d.reputation = JointNotes.REP
	d.funds = int(note.get("funds", 0))
	var band := clampi(int(note.get("band", 0)), 0, 2)
	var nm := Names.pick(note.get("names", {}) if note.get("names", null) is Dictionary else {}, String(note.get("name", "")))
	d.display_name = nm if d.partner != &"" else UiText.t("commission.band_%d" % band) + " · " + nm
	var st := CommissionStage.new()
	st.goal = StringName(String(note.get("goal", "")))
	st.count = maxi(1, int(note.get("count", 1)))
	st.params = (note.get("params", {}) as Dictionary).duplicate(true) if note.get("params", null) is Dictionary else {}
	st.where = (Commissions.GOALS.get(st.goal, [CommissionStage.FIELD]) as Array)[0]
	st.text = Names.pick(note.get("texts", {}) if note.get("texts", null) is Dictionary else {}, String(note.get("text", ""))).replace("{n}", str(st.count))
	st.text += _gate_text(st.params) + JointNotes.tried_text(st.params)
	d.stages = [st] as Array[CommissionStage]
	return d


static func is_note(id: StringName) -> bool:
	return String(id).begins_with(PREFIX)


## 栏上没接的纸条 id（按钉位）
static func posted(book: CommissionBook) -> Array[String]:
	var out: Array[String] = []
	for nid in book.pins:
		if String(nid) != "" and book.state_of(StringName(String(nid))) == "":
			out.append(String(nid))
	return out


## 能贴纸条的几方
static func open_factions(book: CommissionBook) -> Array[FactionDef]:
	return Commissions.listed_factions().filter(func(f: FactionDef) -> bool: return Commissions.regular_open(book, f) and not f.regular.is_empty())


static func _rng(meta: MetaState, salt: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([meta.market_seed, meta.runs, "board", salt])
	return r


static func _ensure_pins(book: CommissionBook) -> void:
	while book.pins.size() < PINS:
		book.pins.append("")


## 第一次有一方开放：贴满 [constant FIRST_FILL] 张。返回贴了几张
static func first_fill(meta: MetaState, items: ItemDatabase = null) -> int:
	var book := meta.commissions
	if book.board_init or open_factions(book).is_empty():
		return 0
	book.board_init = true
	_ensure_pins(book)
	var rng := _rng(meta, "first")
	var n := 0
	for _i in FIRST_FILL:
		if _post(book, rng, null, max_open_a(meta)):
			n += 1
	n += _floor_each(book, rng, max_open_a(meta))
	SecondNotes.offer(meta, 0, items)     # NOTE-02
	return n


## 一局结算后：扣时限、撤下到期的、补位、保底。返回 {"expired": 撤下几张, "posted": 补了几张}
static func refresh(meta: MetaState, items: ItemDatabase = null) -> Dictionary:
	var out := {"expired": 0, "posted": 0}
	var book := meta.commissions
	var since := book.note_seq
	for nid in book.notes.keys():     # 上一局以前办成的纸条清掉（这一局办成的留给结算屏写名字）
		var done_run := int((book.notes[nid] as Dictionary).get("done_run", -1))
		if done_run >= 0 and done_run < meta.runs:
			discard(book, StringName(String(nid)))
	if not book.board_init:
		out["posted"] = first_fill(meta, items)
		return out
	_ensure_pins(book)
	for i in book.pins.size():
		var nid := String(book.pins[i])
		if nid == "" or book.state_of(StringName(nid)) != "":
			continue
		var note: Dictionary = book.notes.get(nid, {})
		note["left"] = int(note.get("left", LIFE)) - 1
		if int(note["left"]) <= 0:
			book.notes.erase(nid)
			book.pins[i] = ""
			out["expired"] = int(out["expired"]) + 1
	var rng := _rng(meta, "refill")
	var open_a := max_open_a(meta)
	for i in book.pins.size():
		if String(book.pins[i]) == "" and rng.randf() < REFILL_CHANCE and _post(book, rng, null, open_a):
			out["posted"] = int(out["posted"]) + 1
	while posted(book).size() < FLOOR and book.pins.has("") and _post(book, rng, null, open_a):
		out["posted"] = int(out["posted"]) + 1
	out["posted"] = int(out["posted"]) + _floor_each(book, rng, open_a)
	SecondNotes.offer(meta, since, items)     # NOTE-02：这一轮的左列新条，有机会换成右列那条
	JointNotes.offer(meta, since)     # JOINT-01：有机会把没接的换一张
	return out


## 396 第九节：每一方保底一张。栏上没有这一方没接的纸条就给它贴一张；钉位满了，顶掉栏上纸条最多的那方最快到期的一张。返回贴了几张
static func _floor_each(book: CommissionBook, rng: RandomNumberGenerator, open_a: int = 0) -> int:
	var n := 0
	for f in open_factions(book):
		var mine := posted(book).filter(func(nid: String) -> bool: return JointNotes.belongs(book.notes.get(nid, {}), String(f.id)))
		if not mine.is_empty():
			continue
		if not book.pins.has(""):
			var spare := _spare_pin(book)
			if spare < 0:
				continue
			book.notes.erase(String(book.pins[spare]))
			book.pins[spare] = ""
		if _post(book, rng, f, open_a):
			n += 1
	return n


static func _faction_of(book: CommissionBook, nid: String) -> String:
	return String((book.notes.get(nid, {}) as Dictionary).get("faction", ""))


## 钉位满时能顶掉的一张：栏上没接的纸条里，那一方在栏上多于一张的，挑剩下局数最少的。没有 = -1
static func _spare_pin(book: CommissionBook) -> int:
	var count := {}
	for nid in posted(book):
		count[_faction_of(book, nid)] = int(count.get(_faction_of(book, nid), 0)) + 1
		var partner := String((book.notes.get(nid, {}) as Dictionary).get("partner", ""))
		if partner != "":
			count[partner] = int(count.get(partner, 0)) + 1
	var best := -1
	var best_left := 1 << 30
	for i in book.pins.size():
		var nid := String(book.pins[i])
		if nid == "" or book.state_of(StringName(nid)) != "" or int(count.get(_faction_of(book, nid), 0)) < 2 \
				or JointNotes.is_joint(book.notes.get(nid, {})):
			continue
		var left := int((book.notes.get(nid, {}) as Dictionary).get("left", LIFE))
		if left < best_left:
			best_left = left
			best = i
	return best


## 贴一张到第一个空钉位（[param only] 给了就只贴这一方的）。没有空位、没有能贴的阵营 / 目标 = false
static func _post(book: CommissionBook, rng: RandomNumberGenerator, only: FactionDef = null, open_a: int = 0) -> bool:
	var slot := book.pins.find("")
	var factions := open_factions(book)
	if only != null:
		factions = factions.filter(func(x: FactionDef) -> bool: return x == only)
	if slot < 0 or factions.is_empty():
		return false
	var on_board := {}
	for nid in book.pins:
		if String(nid) != "":
			on_board[String((book.notes.get(String(nid), {}) as Dictionary).get("faction", ""))] = true
	var fresh := factions.filter(func(x: FactionDef) -> bool: return not on_board.has(String(x.id)))
	var pool: Array = fresh if not fresh.is_empty() else factions
	var f: FactionDef = pool[rng.randi_range(0, pool.size() - 1)]
	var usable := f.regular.filter(func(x: Dictionary) -> bool: return template_ok(book, x))
	var fresh_tpls := usable.filter(func(x: Dictionary) -> bool: return bool(x.get("fresh", false)))
	var old_tpls := usable.filter(func(x: Dictionary) -> bool: return not bool(x.get("fresh", false)))
	var tries: Array = []
	if not fresh_tpls.is_empty() and (old_tpls.is_empty() or rng.randf() < FRESH_CHANCE):
		tries.append(fresh_tpls)
	if not old_tpls.is_empty():
		tries.append(old_tpls)
	for tpls: Array in tries:
		if _post_from(book, rng, f, tpls, slot, open_a):
			return true
	return false


## NOTE-01：这张模板现在能不能贴（`needs` 里写的设施开了没有：苗圃没开不贴收获单）
static func template_ok(book: CommissionBook, tpl: Dictionary) -> bool:
	for need in tpl.get("needs", []):
		if book.gated and not book.grants.has(String(need)):
			return false
	return true


static func _post_from(book: CommissionBook, rng: RandomNumberGenerator, f: FactionDef, tpls: Array, slot: int, open_a: int) -> bool:
	for _try in 6:
		var tpl: Dictionary = tpls[rng.randi_range(0, tpls.size() - 1)]
		var goal := StringName(String(tpl.get("goal", "")))
		if not BANDS.has(goal):
			continue
		var band := rng.randi_range(0, 2)
		var span: Array = tpl.get("bands", BANDS[goal])[band]     # ENVOY-01：模板可以自己写三档
		var count := rng.randi_range(int(span[0]), int(span[1]))
		var params := (tpl.get("params", {}) as Dictionary).duplicate(true)
		count += apply_step(goal, params, _roll_step(step_of(book, f), rng), int(tpl.get("cap", 0)), open_a)     # 449
		var note := {"faction": String(f.id), "goal": String(goal), "params": params,
			"count": count, "band": band, "left": LIFE, "name": String(tpl.get("name", "")), "text": String(tpl.get("text", "")),
			"names": (tpl.get("names", {}) as Dictionary).duplicate(), "texts": (tpl.get("texts", {}) as Dictionary).duplicate(),
			"funds": int(round(count * int(tpl.get("u", 10)) * float(BAND_MULT[band]) * _funds_mult(params)))}
		if _dupe(book, note):
			continue
		book.note_seq += 1
		var nid := PREFIX + str(book.note_seq)
		book.notes[nid] = note
		book.pins[slot] = nid
		return true
	return false


## 449：这一方现在第几阶：从开放常规委托那一点声望算起，每满 [constant STEP_REP] 一阶（刚开放 = 0 阶）
static func step_of(book: CommissionBook, f: FactionDef) -> int:
	if f == null:
		return 0
	var base := Commissions.effect_rep(f, Commissions.EFFECT_REGULAR, Commissions.effect_rep(f, Commissions.EFFECT_FINALE, 0))
	@warning_ignore("integer_division")
	return maxi(0, book.rep_of(f.id) - maxi(0, base)) / STEP_REP


## 449：这张纸条按第几阶出：这一阶或低一阶，各一半（0 阶不掷，不动原来的随机序列）
static func _roll_step(step: int, rng: RandomNumberGenerator) -> int:
	return 0 if step <= 0 else step - rng.randi_range(0, 1)


## 449：玩家已开放的最高进阶（没开 = 0）
static func max_open_a(meta: MetaState) -> int:
	var best := 0
	if meta == null:
		return best
	for a in range(1, MAX_A + 1):
		if meta.has_unlock(StringName("ascension_%d" % a)):
			best = a
	return best


## 449：按阶把门槛写进 [param params]，返回门槛到顶后多出的阶数（每阶 +1 件）。[param cap] = 模板的稀有度上限（交货单）
static func apply_step(goal: StringName, params: Dictionary, k: int, cap: int, open_a: int) -> int:
	if k <= 0:
		return 0
	if (Commissions.GOALS.get(goal, [CommissionStage.FIELD]) as Array)[0] == CommissionStage.CAMP and goal != &"hand_in":
		return 0     # NOTE-01：营地里办的（苗圃收获）没有难度门槛可抬，件数照档位
	if goal == &"hand_in":
		var lim := clampi(cap, 0, RARITY_MULT.size() - 1)
		var r := mini(k, lim)
		if r > 0:
			params["min"] = r
		return k - r
	var a := mini(k, clampi(open_a, 0, MAX_A))
	if a > 0:
		params["min_a"] = a
	return k - a


## 449：门槛对应的酬金系数
static func _funds_mult(params: Dictionary) -> float:
	var r := clampi(int(params.get("min", 0)), 0, RARITY_MULT.size() - 1)
	return float(RARITY_MULT[r]) * (1.0 + MIN_A_MULT * maxi(0, int(params.get("min_a", 0))))


## 449：任务说明后面补的门槛（稀有度下限 / 最低难度）；没有门槛 = 空
static func _gate_text(params: Dictionary) -> String:
	var out := ""
	var r := int(params.get("min", 0))
	if r > 0:
		out += UiText.t("commission.min_rarity") % UiText.t("tip.rarity_%d" % r)
	var a := int(params.get("min_a", 0))
	if a > 0:
		out += UiText.t("commission.min_a") % a_name(a)
	return out


## 449：第 [param a] 级进阶的名字（「进阶三」）；找不到定义就写 A[param a]
static func a_name(a: int) -> String:
	var d := ContentPaths.load_asset("difficulties", "ascension_%d" % a) as DifficultyDef
	return Names.of(d) if d != null else "A%d" % a


## 同一方、同一目标、同样件数的已经在栏上或手头
static func _dupe(book: CommissionBook, note: Dictionary) -> bool:
	for k in book.notes:
		var o: Dictionary = book.notes[k]
		if o.has("done_run"):
			continue
		if String(o.get("faction", "")) == String(note["faction"]) and String(o.get("goal", "")) == String(note["goal"]) \
				and JSON.stringify(o.get("params", {})) == JSON.stringify(note["params"]) and int(o.get("count", 0)) == int(note["count"]):
			return true
	return false


## 接下：纸条从钉位挪到手头（钉位空出来）
static func on_taken(book: CommissionBook, id: StringName) -> void:
	var i := book.pins.find(String(id))
	if i >= 0:
		book.pins[i] = ""


## 办成或放弃：纸条用掉（放弃的不回栏上）
static func discard(book: CommissionBook, id: StringName) -> void:
	book.notes.erase(String(id))
	book.entries.erase(String(id))
	var i := book.pins.find(String(id))
	if i >= 0:
		book.pins[i] = ""
