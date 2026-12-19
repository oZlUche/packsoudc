## MOD-585：通用赠物牌（自然之神、非角色专属）在候选出现时有没有可发物品。只读：
## 候选资格照 LevelModule.eligible 的各条（逐条写原因，再和 eligible 本身对一遍）；
## 可抽集合照 NatureGifts.pool / _base / SearchSession.candidates / ItemDatabase.ids 的各条筛选（逐件写排除原因）；
## 抽中概率照 NatureGifts.roll 的算法现算（不抽随机数）；下一件预测用 rng_for 的同一个种子式，但不加 gift_n。
## 不改抽取、权重、牌库；不调 offer()（offer 在没摆牌时会抽牌、加 draws）。
class_name Mod585Pool
extends RefCounted

const IMMEDIATE := "即时赠物"
const LATER := "以后触发"
const NONE := "不给道具"

## 自然之神里和赠物有关的牌：kind = 赠物池；key = rng_for 的键；when = 什么时候给；also = 另有的持续作用
const CARDS := {
	&"god_nature_herb_sense": {"class": IMMEDIATE, "kind": &"herb", "key": "herb", "skip": false, "wide": false, "sense": true,
		"when": "拿牌当场给一件", "also": "以后再拿这张：第 r 档权重 ×（1 + gain × 之前拿过几张）^ r"},
	&"god_nature_food_sense": {"class": IMMEDIATE, "kind": &"ingredient", "key": "ingredient", "skip": false, "wide": false, "sense": true,
		"when": "拿牌当场给一件", "also": "以后再拿这张：第 r 档权重 ×（1 + gain × 之前拿过几张）^ r"},
	&"god_nature_sow": {"class": IMMEDIATE, "kind": &"seed", "key": "sow", "skip": true, "wide": false, "sense": false,
		"when": "拿牌当场给一件（只在有东西的几档里按比例分）", "also": ""},
	&"god_nature_harvest": {"class": LATER, "kind": &"nature", "key": "harvest", "skip": false, "wide": true, "sense": false,
		"when": "战后按新生层数给", "also": ""},
	&"god_nature_seed": {"class": LATER, "kind": &"nature", "key": "seed", "skip": false, "wide": false, "sense": false,
		"when": "攒点进阶后采摘 / 硕果给指定档（按档取，不按权重）", "also": "占质变位，阶段牌另行出", "by_tier": true},
	&"god_nature_talk": {"class": LATER, "kind": &"nature", "key": "talk", "skip": false, "wide": true, "sense": false,
		"when": "遇到野兽（首领除外）战前多一个「交谈」，不打改给一件", "also": ""},
	&"god_nature_breed": {"class": NONE, "kind": &"seed", "key": "", "skip": false, "wide": false, "sense": false,
		"when": "", "also": "背包里种子每走一步多长几步（要背包里有种子才出）"},
}


#region 可抽集合
## 这一类赠物的判别（和 NatureGifts.pool 的 match 一样）
static func of_kind(d: ItemDef, kind: StringName) -> bool:
	match kind:
		&"herb":
			return NatureGifts.is_herb(d)
		&"ingredient":
			return d.has_tag(&"ingredient")
		&"seed":
			return d.has_tag(NatureGifts.SEED_TAG)
		_:
			return d.has_tag(NatureGifts.NATURE)


## 一件道具为什么进不了赠物池（空 = 进得了）。按宿主筛选的先后：ItemDatabase.ids → SearchSession.candidates → NatureGifts.SKIP
static func why_out(run: RunState, d: ItemDef) -> String:
	if d.is_sealed() or d.is_keepsake() or d.is_blessed() or d.is_token() or d.is_signature() or d.is_commission():
		return "特殊道具（封存 / 随身 / 赐福 / 铸牌 / 专属 / 委托）"
	if run.items.is_locked(d.id):
		return "锁着（局外未解锁%s）" % ("：" + String(d.requires_unlock) if d.requires_unlock != &"" else "")
	if d.is_no_random_source() or d.is_unique() or d.is_lesser() or d.is_ticket():
		return "不进随机来源（只合成 / 唯一 / 劣化 / 券）"
	var sr := search_rules(run)
	if d.is_bag and not sr.include_bags:
		return "背包"
	if d.is_bullion():
		return "金银"
	for tg in sr.exclude_tags:
		if d.has_tag(tg):
			return "搜索排除（%s）" % String(tg)
	for tg in NatureGifts.SKIP:
		if d.has_tag(tg):
			return "赠物不给（%s）" % String(tg)
	return ""


static func search_rules(run: RunState) -> SearchRules:
	if run.events != null and run.events.rules != null and run.events.rules.search != null:
		return run.events.rules.search
	return SearchRules.new()


## 这一类：可抽的（id、稀有度）与排除的（id、稀有度、原因），都按 id 排
static func items(run: RunState, kind: StringName) -> Dictionary:
	var ok: Array = []
	var out: Array = []
	var ids: Array = run.items.all_ids().map(func(x: Variant) -> String: return String(x))
	ids.sort()
	for id in ids:
		var d := run.items.get_def(StringName(id))
		if d == null or not of_kind(d, kind):
			continue
		var why := why_out(run, d)
		if why == "":
			ok.append({"id": String(d.id), "r": d.rarity})
		else:
			out.append({"id": String(d.id), "r": d.rarity, "why": why})
	var host: Array = []
	for d in NatureGifts.pool(run, kind):
		host.append(String(d.id))
	host.sort()
	var mine: Array = ok.map(func(e: Dictionary) -> String: return String(e["id"]))
	var extra: Array = mine.filter(func(id: String) -> bool: return not host.has(id))
	var miss: Array = host.filter(func(id: String) -> bool: return not mine.has(id))
	return {"ok": ok, "out": out, "host": host, "same": host == mine, "extra": extra, "missing": miss}
#endregion


#region 权重与概率（照 NatureGifts.roll 现算）
static func weights_for(lv: LevelModule, cid: StringName) -> Array[float]:
	var c: Dictionary = CARDS.get(cid, {})
	if bool(c.get("sense", false)):
		return NatureCyclePerk.sense_weights(lv, cid)
	return NatureGifts.weights_of(lv, cid, NatureGifts.WEIGHTS_WIDE if bool(c.get("wide", false)) else NatureGifts.WEIGHTS)


## 各档：有几件、权重、先抽到这一档的概率、最后落到哪一档；每件的概率。total = 0 → 宿主按 floor 兜底（往下、再往上找有的一档）
static func dist(defs: Array[ItemDef], weights: Array[float], floor_r: int = 0, skip: bool = false) -> Dictionary:
	var by := {}
	for d in defs:
		var r := clampi(d.rarity, 0, 4)
		if not by.has(r):
			by[r] = []
		(by[r] as Array).append(String(d.id))
	var w: Array[float] = []
	var total := 0.0
	for r in 5:
		var x := weights[r] if r < weights.size() else 0.0
		if r < floor_r or (skip and not by.has(r)):
			x = 0.0
		w.append(maxf(0.0, x))
		total += w[r]
	var want_p: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	if total > 0.0:
		for r in 5:
			want_p[r] = w[r] / total
	else:
		want_p[clampi(floor_r, 0, 4)] = 1.0
	var got_p: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
	var lands := {}
	for want in 5:
		var got := _land(by, want)
		lands[want] = got
		if got >= 0:
			got_p[got] += want_p[want]
	var p := {}
	for r in by:
		for id in by[r]:
			p[id] = got_p[r] / float((by[r] as Array).size())
	var zero: Array = []
	for id in p:
		if p[id] <= 0.0:
			zero.append(id)
	zero.sort()
	return {"tiers": by, "w": w, "total": total, "fallback": total <= 0.0 and not by.is_empty(), "want_p": want_p, "got_p": got_p,
		"lands": lands, "p": p, "zero": zero, "empty": by.is_empty()}


static func _land(by: Dictionary, want: int) -> int:
	for r in range(want, -1, -1):
		if by.has(r):
			return r
	for r in range(want + 1, 5):
		if by.has(r):
			return r
	return -1


## 结论：空池 / 权重不足（总权重 0，宿主兜底）/ 有够不到的（某些件概率 0）/ 可发
static func verdict(dd: Dictionary) -> String:
	if bool(dd["empty"]):
		return "空池"
	if bool(dd["fallback"]):
		return "权重不足"
	if not (dd["zero"] as Array).is_empty():
		return "可发（部分够不到）"
	return "可发"


## 下一次给的那一件（和 rng_for 同一个种子式，但不加 gift_n；sow 以外 floor 0）
static func predict(run: RunState, lv: LevelModule, cid: StringName) -> String:
	var c: Dictionary = CARDS.get(cid, {})
	if c.is_empty() or String(c["key"]) == "":
		return ""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:nature:%s:%d" % [run.run_seed, String(c["key"]), int(lv.god_state.get("gift_n", 0))])
	var d := NatureGifts.roll(NatureGifts.pool(run, StringName(c["kind"])), weights_for(lv, cid), rng, 0, bool(c["skip"]))
	return String(d.id) if d != null else ""
#endregion


#region 候选资格（照 eligible 逐条）
static func why_not(lv: LevelModule, cid: StringName) -> Array:
	var out: Array = []
	var r := lv.rules()
	var row := r.card(cid)
	var run := lv.run_state()
	if row.is_empty():
		return ["牌表里没有"]
	if lv.removed.has(String(cid)):
		out.append("已删除")
	if bool(row.get("hidden", false)):
		out.append("隐藏牌")
	if run != null and not run.buff_defs.is_empty() and not run.buff_defs.has(cid):
		out.append("未启用（buff_defs 里没有）")
	if (bool(row.get("once", false)) or r.is_qual(cid)) and lv.count_of(cid) > 0:
		out.append("只拿一次，已拿")
	if int(row.get("max", 0)) > 0 and lv.count_of(cid) >= int(row["max"]):
		out.append("叠满")
	var g := r.god_of(cid)
	if g != &"" and g != lv.god():
		out.append("不是这位神（奉 %s）" % String(lv.god()))
	var after := String(row.get("after", ""))
	if after != "" and lv.count_of(StringName(after)) <= 0:
		out.append("要先拿 %s" % after)
	var up := String(row.get("upgrade_of", ""))
	if up != "" and lv.count_of(StringName(up)) <= 0:
		out.append("升级牌，要先拿 %s" % up)
	for x in row.get("excludes", []):
		if lv.count_of(StringName(String(x))) > 0:
			out.append("和 %s 互斥" % String(x))
	if lv.call("_removed_by_taken", cid):
		out.append("被已拿的牌移出")
	if lv.solo_card() != &"" and r.is_qual(cid):
		out.append("独占质变已拿")
	if not lv.call("_when_met", String(row.get("when", ""))):
		out.append("条件未满足（%s）" % String(row.get("when", "")))
	if not lv.call("_requires_met", StringName(String(row.get("requires", "")))):
		out.append("背包里没有 %s" % String(row.get("requires", "")))
	return out
#endregion


#region 一次只读核对
## 读档指纹：选牌抽签数、赠物计数、摆着的牌、存档文本
static func fingerprint(run: RunState) -> Dictionary:
	var lv := LevelModule.of(run)
	return {"draws": lv.draws if lv != null else -1, "gift_n": int(lv.god_state.get("gift_n", 0)) if lv != null else -1,
		"offer": (lv.offer_ids.duplicate() if lv != null else []), "ground": run.storage.items().size(), "board": run.board.items().size(),
		"save": RunSave.to_text(run).hash()}


## 全部赠物牌：资格（自己算的原因 + eligible 本身）、池子、概率、结论、完整效果、下一件预测
static func audit(run: RunState) -> Dictionary:
	var lv := LevelModule.of(run)
	var out := {}
	for cid in CARDS:
		var c: Dictionary = CARDS[cid]
		var why := why_not(lv, cid)
		var el := lv.eligible(cid)
		var pool: Array[ItemDef] = NatureGifts.pool(run, StringName(c["kind"]))
		var floor_r := roundi(lv.card_value(cid, "floor", 0.0)) if cid == &"god_nature_harvest" else 0
		var dd := dist(pool, weights_for(lv, cid), floor_r, bool(c["skip"]))
		var v := "—"
		if String(c["class"]) != NONE:
			v = verdict(dd) if not bool(c.get("by_tier", false)) else ("空池" if pool.is_empty() else "可发（按档）")
		out[cid] = {"class": c["class"], "kind": String(c["kind"]), "eligible": el, "why": why, "agree": el == why.is_empty(),
			"pool": pool.size(), "verdict": v, "dist": dd, "by_tier": bool(c.get("by_tier", false)),
			"next": predict(run, lv, cid) if String(c["class"]) == IMMEDIATE else "", "text": lv.card_text(cid), "name": Names.of(lv.card_def(cid)) if lv.card_def(cid) != null else String(cid),
			"when": c["when"], "also": c["also"]}
	return out
#endregion
