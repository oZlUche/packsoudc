## P05-4 单槽刷新（docs/collaboration/推进/P05-4-refresh.md）：铁匠铺「词条刷新」页签选仓库里的一件、选一条已有的普通永久词条，付费重抽这一位。
##
## - 费用：`affix_rules.json` 的 `process.refresh`，按稀有度一行 {funds, dust}；没有有效费率拒绝报价（不回落为免费）。不跟位置、次数、强度、来源走
## - 候选：普通加工池（[method ItemAffixes.pool] POOL_PROCESS），副本里去掉目标条，按其余条过滤重复、互斥、复杂度，再去掉与原条相同的；
##   概率同 [method ItemAffixes.roll]：先按类别权重抽类别，再在类内等权
## - 首次付费把这一位永久锁成加工位（词条数据的 [constant LOCK_KEY]）：以后只能刷这一位；跟着实例走（换编号、存读都整份复制 state），不复用玩家锁件
## - 随机：独立的 [member MetaState.process_ops]（与制作的 craft_ops 分开），种子只看第几次刷新（P05-6 起 = process_ops − fill_ops − transfer_ops）；预览、排序、切语言、取消都不推进它
## - 提交：扣费、锁位、操作号 +1、待选新旧快照、实付金额一次写进 [member MetaState.process_pending]，存盘成功才展示结果；
##   待选期间目标挂 [constant HOLD_KEY]（[method ItemInstance.is_locked_by_player] 认它：不卖、不炼、不拆、不当料、不带出，玩家解锁也解不开）
## - 选择：「保留原词条」或「换用新词条」，核验操作号、物品、快照后一次写入；留旧不退费、不解锁
## 这里只改内存；存盘与写失败回滚在 [method GameFlow.refresh_affix] / [method GameFlow.choose_refresh]
class_name AffixRefresh
extends RefCounted

## 报价指纹最后一段的前缀：这次读档的标识
const SID_TAG := "sid:"
## FACTION-05：用了【对照试验】的报价多这一段
const TWIN_TAG := "twin"
## LINE-01：用了一条词条线索的报价多这一段（后面跟词条编号）
const CLUE_TAG := "clue:"
## 词条数据里的加工锁位（稳定的位序号）
const LOCK_KEY := "lock"
## 换上来的那一条记加工来源（物品原始来源 `src` 不动）
const ROLL_SRC := "process"
## 待选期间目标实例 state 里的保护标记（值 = 操作号）
const HOLD_KEY := "process_hold"
## 读档时待选对不上身份：待选和报价里提到的件挂这个只防卖、不算凭据（[method hold_matches] 不认它），收尾时摘掉
const GUARD_KEY := "process_guard"
const KIND := "refresh"
## FACTION-05：待选记录里【对照试验】的第二条
const ALT := "alt"
## 种子用的来源名（与掉落、制作的随机流都分开）
const SEED_SRC := "process_refresh"


#region 费用
## 这一档每次刷新的 {funds, dust}；配置缺失或不合法返回空表（调用方拒绝报价）
static func fee(rarity: int, r: Dictionary = ItemAffixes.rules()) -> Dictionary:
	var proc: Variant = r.get("process", null)
	if not (proc is Dictionary):
		return {}
	var table: Variant = (proc as Dictionary).get(KIND, null)
	if not (table is Dictionary):
		return {}
	var row: Variant = (table as Dictionary).get(str(rarity), null)
	if not (row is Dictionary):
		return {}
	var out := {}
	for k in ["funds", "dust"]:
		var v: Variant = (row as Dictionary).get(k, null)
		if not (v is int or v is float) or float(v) != floorf(float(v)) or int(v) < 0:
			return {}
		out[k] = int(v)
	return out


## 导入检查：有普通位的每一档（稀有度 1..4）都得有合法费率。返回问题清单
static func fee_problems(r: Dictionary = ItemAffixes.rules()) -> Array[String]:
	var out: Array[String] = []
	for rarity in range(1, ItemAffixes.RED):
		if ItemAffixes.slot_range(rarity, r).y <= 0:
			continue
		if fee(rarity, r).is_empty():
			out.append("process.refresh.%d：缺少或不是非负整数 {funds, dust}" % rarity)
	return out
#endregion


#region 候选
## 刷新第 [param slot] 位的候选（按规则表里的顺序），去掉原条和与其余条冲突的。[param data] 是这件现在的词条
static func candidates(def: ItemDef, data: Dictionary, slot: int, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> Array[StringName]:
	var out: Array[StringName] = []
	var rolls: Array = data.get("rolls", [])
	if slot < 0 or slot >= rolls.size():
		return out
	var orig := String((rolls[slot] as Dictionary).get("id", ""))
	var others: Array[String] = []
	for i in rolls.size():
		if i != slot:
			others.append(String((rolls[i] as Dictionary).get("id", "")))
	var table: Dictionary = r.get("candidates", {})
	var cap := ItemAffixes.complex_cap(def.rarity, r)
	for raw in ItemAffixes.pool(def, ItemAffixes.POOL_PROCESS, db, r)["ok"]:
		var id := String(raw)
		if id == orig or others.has(id):
			continue
		var trial := others.duplicate()
		trial.append(id)
		if _legal(trial, table, cap):
			out.append(StringName(id))
	return out


static func _legal(ids: Array, table: Dictionary, cap: int) -> bool:
	var complex := 0
	for id in ids:
		var row: Dictionary = table.get(String(id), {})
		if bool(row.get("complex", false)):
			complex += 1
		for other in row.get("excludes", []):
			if ids.has(String(other)):
				return false
	return complex <= cap


## 候选的概率（同 [method ItemAffixes.roll]：先按类别权重抽类别，再类内等权）：id → 概率
static func odds(cands: Array[StringName], r: Dictionary = ItemAffixes.rules()) -> Dictionary:
	var by_cat := _by_category(cands, r)
	var weights: Dictionary = r.get("category_weights", {})
	var total := 0.0
	for cat in by_cat:
		total += maxf(0.0, float(weights.get(cat, 0)))
	var out := {}
	for cat in by_cat:
		var share := 0.0 if total <= 0.0 else maxf(0.0, float(weights.get(cat, 0))) / total
		var sum := 0.0
		for id in by_cat[cat]:
			sum += ItemAffixes.weight_in(id, r)
		for id in by_cat[cat]:
			out[id] = share * ItemAffixes.weight_in(id, r) / sum if sum > 0.0 else 0.0
	return out


## 真抽得到的有几条（类别权重大于零）
static func drawable(cands: Array[StringName], r: Dictionary = ItemAffixes.rules()) -> int:
	return odds(cands, r).values().filter(func(v: float) -> bool: return v > 0.0).size()


static func _by_category(cands: Array[StringName], r: Dictionary) -> Dictionary:
	var table: Dictionary = r.get("candidates", {})
	var by_cat := {}
	for id in cands:
		var cat := String((table.get(String(id), {}) as Dictionary).get("category", ""))
		if not by_cat.has(cat):
			by_cat[cat] = []
		(by_cat[cat] as Array).append(id)
	return by_cat


## 第 [param op] 次加工的种子（只看操作号）
static func seed_of(op: int) -> int:
	return ItemAffixes.seed_of(0, SEED_SRC, 0, op, 0)


## 按种子从候选里抽一条（类别按权重、类内等权；类别按名字排序，同 [method ItemAffixes.roll]）
static func draw(cands: Array[StringName], seed_value: int, r: Dictionary = ItemAffixes.rules()) -> StringName:
	var by_cat := _by_category(cands, r)
	var weights: Dictionary = r.get("category_weights", {})
	var cats: Array = by_cat.keys()
	cats.sort()
	var total := 0.0
	for cat in cats:
		total += maxf(0.0, float(weights.get(cat, 0)))
	if cats.is_empty() or total <= 0.0:
		return &""
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var pick := rng.randf() * total
	var chosen := String(cats[cats.size() - 1])
	for cat in cats:
		pick -= maxf(0.0, float(weights.get(cat, 0)))
		if pick < 0.0:
			chosen = String(cat)
			break
	return ItemAffixes.pick_in(by_cat[chosen], rng, r)
#endregion


#region 显示
## 一条词条给人看的效果（同建筑提示的写法，[code]build.*[/code]）
static func line_text(def: ItemDef, src: String, id: String, value: int, r: Dictionary = ItemAffixes.rules()) -> String:
	var stat := ItemAffixes.stat_for(def, src, r)
	var word := Glossary.stat_name(ItemAffixes.STATS.get(stat, stat))
	match StringName(id):
		ItemAffixes.FLAT:
			return UiText.t("build.flat") % [word, value]
		ItemAffixes.PCT:
			return UiText.t("build.pct") % [word, value]
		ItemAffixes.EDGE:
			return UiText.t("build.edge") % [word, value]
		ItemAffixes.ROOM:
			return UiText.t("build.room") % [word, value]
	if AffixKinds.ALL.has(StringName(id)):
		return AffixKinds.text(StringName(id), def, value, word, r)
	return id


## 条件词条的生效条件（布局暂不满足只是休眠）；无条件的返回空串
static func need_text(id: String, r: Dictionary = ItemAffixes.rules()) -> String:
	match StringName(id):
		ItemAffixes.EDGE:
			return UiText.t("build.edge_need")
		ItemAffixes.ROOM:
			return UiText.t("build.room_need") % int(((r.get("candidates", {}) as Dictionary).get(String(ItemAffixes.ROOM), {}) as Dictionary).get("min_free", 2))
	return AffixKinds.need(StringName(id))
#endregion


#region 报价
## 这件整件能不能进刷新（不看选哪一位）；能返回空串，否则是 UiText 的原因
static func item_why(meta: MetaState, inst: ItemInstance, _db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> String:
	if meta == null or inst == null or inst.def == null or meta.warehouse.get_item(inst.uid) != inst:
		return UiText.t("refresh.no_item")
	if inst.is_bonded():
		return UiText.t("exhibit.pledged")     # ENVOY-02
	var data := ItemAffixes.of(inst)
	if data.is_empty() or (data.get("rolls", []) as Array).is_empty():
		return UiText.t("refresh.no_affix")
	if not ItemAffixes.exclusion_for(inst.def, ItemAffixes.SRC_REAL, r).is_empty() or ItemAffixes.process_cap(inst.def, r) <= 0:
		return UiText.t("refresh.cant")
	if inst.legacy_quality():
		return UiText.t("refresh.legacy")
	if ItemValue.damaged(inst) or inst.is_broken():
		return UiText.t("refresh.broken")
	if not ItemAffixes.malformed(data).is_empty() or not _lock_ok(data):
		return UiText.t("refresh.bad_data")
	return ""


static func _lock_ok(data: Dictionary) -> bool:
	if not data.has(LOCK_KEY):
		return true
	var v: Variant = data[LOCK_KEY]
	return (v is int or v is float) and int(v) >= 0 and int(v) < (data.get("rolls", []) as Array).size()


## 加工锁位；没锁 -1
static func lock_of(inst: ItemInstance) -> int:
	var data := ItemAffixes.of(inst)
	return int(data[LOCK_KEY]) if data.has(LOCK_KEY) and _lock_ok(data) else -1


## 报价（预览）：只算不写。返回
## [param twin] = 用上【对照试验】（[TwinTrial]：抽两条不同的，费用 150%）。
## {why（空 = 能提交）, op（下一操作号）, uid, def, slot, lock, orig {id, value}, cands [id...], odds {id: 概率}, values {id: 值}, fee {funds, dust}, key（指纹）}
static func plan(meta: MetaState, uid: int, slot: int, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules(), twin := false, clue := "") -> Dictionary:
	var out := {"why": "", "op": (meta.process_ops + 1) if meta != null else 1, "uid": uid, "def": "", "slot": slot, "lock": -1,
		"orig": {}, "cands": [] as Array[StringName], "odds": {}, "values": {}, "fee": {}, "key": "", "twin": twin, "clue": clue, "sid": meta.session_id() if meta != null else ""}
	var inst: ItemInstance = meta.warehouse.get_item(uid) if meta != null else null
	if not ItemAffixes.process_open(KIND, r):     # P05-7 回退：这项加工关了，不报价、不提交（刷新待选照样能结清）
		out["why"] = UiText.t("process.closed")
		return out
	if meta != null and not meta.process_pending.is_empty():
		out["why"] = UiText.t("refresh.pending")
		return out
	if meta != null and not AffixFill.counts_ok(meta):     # P05-5 / P05-6：补槽、转移计数为负或分项和超过总次数 = 记录坏了，种子没法还原
		out["why"] = UiText.t("process.count_bad")
		return out
	var why := item_why(meta, inst, db, r)
	if why != "":
		out["why"] = why
		return out
	var data := ItemAffixes.of(inst)
	var rolls: Array = data["rolls"]
	out["def"] = String(inst.def.id)
	out["lock"] = lock_of(inst)
	if slot < 0 or slot >= rolls.size():
		out["why"] = UiText.t("refresh.bad_slot")
		return out
	var orig: Dictionary = rolls[slot]
	out["orig"] = {"id": String(orig.get("id", "")), "value": int(orig.get("value", 0))}
	if int(out["lock"]) >= 0 and int(out["lock"]) != slot:
		out["why"] = UiText.t("refresh.locked_other") % (int(out["lock"]) + 1)
		return out
	if not (ItemAffixes.pool(inst.def, ItemAffixes.POOL_PROCESS, db, r)["ok"] as Array).has(StringName(String(orig.get("id", "")))):
		out["why"] = UiText.t("refresh.special")     # 限定条、来源独占：普通加工不碰
		return out
	var f := fee(inst.def.rarity, r)
	if twin:
		f = TwinTrial.fee(f)
	out["fee"] = f
	var cands := candidates(inst.def, data, slot, db, r)
	out["cands"] = cands
	out["odds"] = odds(cands, r)
	var stat := ItemAffixes.stat_for(inst.def, String(data.get("src", "")), r)
	var values := {}
	for id in cands:
		values[id] = ItemAffixes.value_of(id, inst.def, r, stat)
	out["values"] = values
	if f.is_empty():
		out["why"] = UiText.t("refresh.fee_bad")
	elif cands.is_empty():
		out["why"] = UiText.t("refresh.empty")
	elif twin and not (TwinTrial.ready(meta) and drawable(cands, r) >= 2):
		out["why"] = UiText.t("refresh.twin_off")
	elif clue != "" and (twin or not AffixClues.usable(meta, cands).has(clue) or drawable(cands, r) < 2):
		out["why"] = UiText.t("refresh.clue_off")
	elif meta.funds < int(f["funds"]):
		out["why"] = UiText.t("refresh.no_funds")
	elif meta.dust < int(f["dust"]):
		out["why"] = UiText.t("refresh.no_dust")
	out["key"] = quote_key(out, data)
	return out


## 报价指纹：物品身份、当前词条快照、选位、锁位、候选及权重、规则版本、费用、下一操作号
static func quote_key(p: Dictionary, data: Dictionary) -> String:
	var parts: Array[String] = [str(int(p["op"])), str(int(p["uid"])), String(p["def"]), str(int(p["slot"])), str(int(p["lock"])),
		canon(data), str(ItemAffixes.RULES_VERSION), str(int((p["fee"] as Dictionary).get("funds", -1))), str(int((p["fee"] as Dictionary).get("dust", -1)))]
	var odds_: Dictionary = p["odds"]
	for id in p["cands"]:
		parts.append("%s:%.6f:%d" % [id, float(odds_.get(id, 0.0)), int((p["values"] as Dictionary).get(id, 0))])
	if bool(p.get("twin", false)):
		parts.append(TWIN_TAG)
	if String(p.get("clue", "")) != "":
		parts.append(CLUE_TAG + String(p["clue"]))
	parts.append(SID_TAG + String(p.get("sid", "")))     # QA-Process-Session：这次读档的标识，最后一段
	return "|".join(parts)


## 报价指纹里的读档标识（最后一段 sid:…；没有 = 空）。刷新、补槽共用
static func quote_session(quote: String) -> String:
	var parts := quote.split("|")
	var last := parts[parts.size() - 1] if parts.size() > 0 else ""
	return last.substr(SID_TAG.length()) if last.begins_with(SID_TAG) else ""


## 报价是不是这次读档里给的（换档、重读之后旧报价都不是）
static func same_session(meta: MetaState, quote: String) -> bool:
	return meta != null and quote_session(quote) == meta.session_id()


## 报价带着读档标识、但不是这次读档的（别的存档或读档前拿到的）。不带标识的乱码不算，按「情况变了」处理
static func foreign(meta: MetaState, quote: String) -> bool:
	return quote_session(quote) != "" and not same_session(meta, quote)


## 比对用的规范文本：整数值的浮点（读档回来的）当整数，键排序
static func canon(v: Variant) -> String:
	return JSON.stringify(ints(v), "", true)


static func ints(v: Variant) -> Variant:
	if v is float and float(v) == floorf(float(v)):
		return int(v)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[String(k)] = ints(v[k])
		return d
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return ints(x))
	return v
#endregion


#region 提交与选择（只改内存）
## 提交：重算报价，指纹对得上才扣费、锁位、操作号 +1、抽新条、记待选、挂保护。返回空串 = 做了；否则原因（什么也没动）
static func submit(meta: MetaState, uid: int, slot: int, quote: String, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules(), twin := false, clue := "") -> String:
	var p := plan(meta, uid, slot, db, r, twin, clue)
	if String(p["why"]) != "":
		return String(p["why"])
	# QA-Process-Session：别的存档或读档前拿到的报价，扣款前就拒绝
	if foreign(meta, quote):
		return UiText.t("process.expired")
	if quote != String(p["key"]):
		return UiText.t("refresh.quote_changed")
	var inst := meta.warehouse.get_item(uid)
	var data := ItemAffixes.of(inst)
	var op := int(p["op"])
	var seed_value := seed_of(op - meta.fill_ops - meta.transfer_ops)
	var pool := p["cands"] as Array[StringName]
	if clue != "":     # LINE-01：线索那条稳拿，抽的从剩下的里来
		pool = pool.filter(func(c: StringName) -> bool: return String(c) != clue)
	var new_id := draw(pool, seed_value, r)     # P05-5 / P05-6：第几次刷新 = 总次数 − 补槽次数 − 转移次数（老档两项为 0，种子不变）
	if new_id == &"":
		return UiText.t("refresh.empty")
	var alt_id := &""
	if twin:     # FACTION-05：第一条和平常抽到的一样，第二条从剩下的里再抽
		var rest: Array[StringName] = (p["cands"] as Array[StringName]).filter(func(c: StringName) -> bool: return c != new_id)
		alt_id = draw(rest, hash("%d:twin" % seed_value), r)
		if alt_id == &"":
			return UiText.t("refresh.twin_off")
	elif clue != "":
		alt_id = StringName(clue)
	var f: Dictionary = p["fee"]
	meta.funds -= int(f["funds"])
	meta.dust -= int(f["dust"])
	data[LOCK_KEY] = slot
	meta.process_ops = op
	inst.state[HOLD_KEY] = {"op": op, "key": quote}     # 付费凭据绑在这件上（QA-Refresh-Pending：同快照的两件靠它区分）
	var old: Dictionary = (data["rolls"] as Array)[slot]
	meta.process_pending = {"op": op, "kind": KIND, "uid": uid, "def": String(inst.def.id), "slot": slot,
		"before": ints(data.duplicate(true)), "old": ints(old.duplicate(true)),
		"new": {"id": String(new_id), "value": int((p["values"] as Dictionary)[new_id]), "src": ROLL_SRC},
		"paid": {"funds": int(f["funds"]), "dust": int(f["dust"])}, "key": quote}
	if alt_id != &"":
		meta.process_pending[ALT] = {"id": String(alt_id), "value": int((p["values"] as Dictionary)[alt_id]), "src": ROLL_SRC}
	if twin:
		TwinTrial.spend(meta)
	elif clue != "":
		AffixClues.spend(meta, clue)
	meta.changed.emit()
	return ""


## 待选的目标（在仓库里、编号与定义对得上）；找不到 null
static func pending_target(meta: MetaState) -> ItemInstance:
	if meta == null or meta.process_pending.is_empty():
		return null
	var pend := meta.process_pending
	var inst := meta.warehouse.get_item(int(pend.get("uid", -1)))
	if inst == null or inst.def == null or String(inst.def.id) != String(pend.get("def", "")):
		return null
	return inst


## 待选记录还对不对得上（物品在、快照没变）；对得上返回空串
static func pending_why(meta: MetaState, db: ItemDatabase = null) -> String:
	if meta == null or meta.process_pending.is_empty():
		return UiText.t("refresh.no_pending")
	var inst := pending_target(meta)
	if inst == null:
		return UiText.t("refresh.pending_lost")
	if canon(ItemAffixes.of(inst)) != canon(meta.process_pending.get("before", {})):
		return UiText.t("refresh.pending_lost")
	if not hold_matches(inst, meta.process_pending, meta):
		return UiText.t("refresh.pending_bad")
	# 早期开发版（a358653f7）付款时不存完整报价：只有原件身上的整数凭据唯一、与待选操作号一致（上面已核），
	# 且快照、选位、新旧条对得上（下面核）时认它；完整报价路径照旧逐项核对（裁决 2026-12-15 QA-Refresh-Legacy）
	if not ((_legacy_no_key(inst, meta.process_pending) and _legacy_proven(meta, inst)) or key_matches(inst, meta.process_pending)):
		return UiText.t("refresh.pending_bad")
	if not pending_consistent(meta, inst, db):
		return UiText.t("refresh.pending_bad")
	return ""


## QA-Refresh-Pending：待选记录自身对得上（存档被改坏时不能换新）—— 种类、操作号、选位 = 快照锁位且在范围内、旧条 = 快照那一位、
## 新条在快照的候选里且不同于旧条、值按规则重算一致、来源是加工
static func pending_consistent(meta: MetaState, inst: ItemInstance, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> bool:
	var pend := meta.process_pending
	if String(pend.get("kind", "")) != KIND or not _is_int(pend.get("op")) or int(pend["op"]) != meta.process_ops:
		return false
	var before: Variant = pend.get("before", null)
	var old: Variant = pend.get("old", null)
	var neu: Variant = pend.get("new", null)
	if not (before is Dictionary and old is Dictionary and neu is Dictionary) or not _is_int(pend.get("slot")):
		return false
	var rolls: Variant = (before as Dictionary).get("rolls", null)
	var slot := int(pend["slot"])
	if not (rolls is Array) or slot < 0 or slot >= (rolls as Array).size():
		return false
	if not _is_int((before as Dictionary).get(LOCK_KEY)) or int((before as Dictionary)[LOCK_KEY]) != slot:
		return false
	if canon(old) != canon((rolls as Array)[slot]):
		return false
	var cands := candidates(inst.def, before, slot, db, r)
	var stat := ItemAffixes.stat_for(inst.def, String((before as Dictionary).get("src", "")), r)
	if not _roll_ok(neu, old, cands, inst.def, stat, r):
		return false
	var parts := Array(String(pend.get("key", "")).split("|"))
	var clues := parts.filter(func(s: String) -> bool: return s.begins_with(CLUE_TAG))
	var two := parts.has(TWIN_TAG) or not clues.is_empty()
	if two != pend.has(ALT) or (not clues.is_empty() and pend[ALT] is Dictionary and String(pend[ALT].get("id", "")) != String(clues[0]).substr(CLUE_TAG.length())):
		return false
	return not two or (_roll_ok(pend[ALT], old, cands, inst.def, stat, r) and String(pend[ALT]["id"]) != String((neu as Dictionary)["id"]))


## 待选的一条新词条：在候选里、不同于旧条、来源是加工、值和规则算的一样
static func _roll_ok(roll: Variant, old: Dictionary, cands: Array[StringName], def: ItemDef, stat: StringName, r: Dictionary) -> bool:
	if not (roll is Dictionary):
		return false
	var id := String((roll as Dictionary).get("id", ""))
	if id == "" or id == String(old.get("id", "")) or String(roll.get("src", "")) != ROLL_SRC or not cands.has(StringName(id)):
		return false
	return _is_int(roll.get("value")) and int(roll["value"]) == ItemAffixes.value_of(StringName(id), def, r, stat)


## 付费报价自身写着的操作号、编号、定义、选位（[method quote_key] 前四段）和待选记录、这件实物逐项一致
static func key_matches(inst: ItemInstance, pend: Dictionary) -> bool:
	var f := key_fields(String(pend.get("key", "")))
	if f.is_empty() or inst == null or inst.def == null:
		return false
	return _is_int(pend.get("op")) and int(f["op"]) == int(pend["op"]) \
		and _is_int(pend.get("uid")) and int(f["uid"]) == int(pend["uid"]) and int(f["uid"]) == inst.uid \
		and String(f["def"]) == String(pend.get("def", "")) and String(f["def"]) == String(inst.def.id) \
		and _is_int(pend.get("slot")) and int(f["slot"]) == int(pend["slot"])


## 早期无报价旧档：待选里根本没有 key，凭据是整数（字典凭据一定带 key，不走这条）
static func _legacy_no_key(inst: ItemInstance, pend: Dictionary) -> bool:
	return not pend.has("key") and inst != null and _is_int(inst.state.get(HOLD_KEY)) and not (inst.state.get(HOLD_KEY) is bool)


## 早期无报价旧档的独立证据（裁决 2026-12-15 QA-Refresh-Legacy 复测退回）：整数凭据 = 待选操作号 = 存档加工总数且为正；
## 不看凭据、不看待选编号，按定义 + 完整付费后快照（来源、锁位、词条）在仓库里筛，只能筛出一件，且就是待选那件（编号在仓库里也唯一）；
## 已付记录本身成立（整数、不为负、不全为零）。不按现价重算
static func _legacy_proven(meta: MetaState, inst: ItemInstance) -> bool:
	var pend := meta.process_pending
	if not _is_int(pend.get("op")) or int(pend["op"]) <= 0 or int(pend["op"]) != meta.process_ops or int(inst.state[HOLD_KEY]) != int(pend["op"]):
		return false
	var paid: Variant = pend.get("paid", null)
	if not (paid is Dictionary) or not _is_int((paid as Dictionary).get("funds")) or not _is_int((paid as Dictionary).get("dust")):
		return false
	var pf := int(paid["funds"])
	var pd := int(paid["dust"])
	if pf < 0 or pd < 0 or pf + pd <= 0:
		return false
	var want := canon(pend.get("before", {}))
	var hits := 0
	var same_uid := 0
	for raw in meta.warehouse.items():
		var it := raw as ItemInstance
		if it == null:
			continue
		if it.uid == inst.uid:
			same_uid += 1
		if it.def != null and it.def == inst.def and canon(ItemAffixes.of(it)) == want:
			hits += 1
			if it != inst:
				return false
	# 复测退回：棋盘、待领、食堂里也不能有同编号的另一件（跨容器归属不明 → 只许留旧）
	return hits == 1 and same_uid == 1 and meta.uid_count(inst.uid) == 1 and _is_int(pend.get("uid")) and int(pend["uid"]) == inst.uid


## 报价前四段：{op, uid, def, slot}；不是完整报价返回空
static func key_fields(key: String) -> Dictionary:
	var parts := key.split("|")
	if parts.size() < 9 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or parts[2] == "" or not parts[3].is_valid_int():
		return {}
	return {"op": parts[0].to_int(), "uid": parts[1].to_int(), "def": parts[2], "slot": parts[3].to_int()}


## 这件身上的付费凭据和待选记录一致：{op, key} 两项都相同。
## 兼容 4e677a130 付费的旧档（凭据是整数操作号）：整数 = 待选操作号，且全仓库只有这一件挂着保护，才算这件的（不从待选编号补挂）
static func hold_matches(inst: ItemInstance, pend: Dictionary, meta: MetaState = null) -> bool:
	if inst == null or not inst.state.has(HOLD_KEY) or not _is_int(pend.get("op")):
		return false
	var h: Variant = inst.state[HOLD_KEY]
	if h is Dictionary:
		return _is_int((h as Dictionary).get("op")) and int(h["op"]) == int(pend["op"]) \
			and (h as Dictionary).get("key") is String and String(h["key"]) != "" and String(h["key"]) == String(pend.get("key", ""))
	if not _is_int(h) or int(h) != int(pend["op"]) or meta == null:
		return false
	for raw in meta.warehouse.items():
		var it := raw as ItemInstance
		if it != null and it != inst and it.state.has(HOLD_KEY):
			return false
	return true


## 整数（读档回来的整数是浮点）
static func _is_int(v: Variant) -> bool:
	return v is int or (v is float and float(v) == floorf(float(v)))


## 选择：[param take_new] = 换用新词条，否则保留原词条。核验操作号、物品、快照；对不上什么也不动。
## 目标已经不在（异常记录）只许「保留原词条」把记录收掉：不重抽、不删件、不退费不重收
## FACTION-05：[param alt] = 换用【对照试验】的第二条
static func choose(meta: MetaState, op: int, take_new: bool, db: ItemDatabase = null, alt := false) -> String:
	if meta == null or meta.process_pending.is_empty():
		return UiText.t("refresh.no_pending")
	var pend := meta.process_pending
	if int(pend.get("op", -1)) != op:
		return UiText.t("refresh.stale_op")
	var why := pending_why(meta, db)
	# 目标不见了 / 快照变了 / 记录自身对不上：只许「保留原词条」收尾（清待选、摘保护、不退费、不重抽、不再扣）
	var keep_only := why == UiText.t("refresh.pending_lost") or why == UiText.t("refresh.pending_bad")
	if why != "" and (take_new or not keep_only):
		return why
	if take_new and alt and not pend.has(ALT):
		return UiText.t("refresh.pending_bad")
	var inst := pending_target(meta)
	if inst != null and take_new and why == "":
		var data := ItemAffixes.of(inst)
		(data["rolls"] as Array)[int(pend["slot"])] = (pend[ALT if alt else "new"] as Dictionary).duplicate(true)
	# 结清：摘掉所有件上的待选保护（一份存档同时只有一笔待选；冲突时凭据可能在别的件上、操作号也可能被改过）
	for raw in meta.warehouse.items():
		var it := raw as ItemInstance
		if it != null:
			it.state.erase(HOLD_KEY)
			it.state.erase(GUARD_KEY)
	meta.process_pending = {}
	meta.changed.emit()
	return ""


## 这一件正被待选保护着
static func held(inst: ItemInstance) -> bool:
	return inst != null and (inst.state.has(HOLD_KEY) or inst.state.has(GUARD_KEY) or inst.is_bonded())     # ENVOY-02：押在借展厅的一样


## 读档后对账：没有待选时摘掉所有保护（残留）。有待选时不动凭据 —— 不补挂、不挪、不摘：先核身份（[method pending_why]），
## 对不上只许留旧收尾。待选和报价里提到的件（可能是真正付费的那件）身上没凭据的，挂只防卖的 [constant GUARD_KEY]（QA-Refresh-Pending）
static func reconcile(meta: MetaState) -> void:
	if meta == null:
		return
	var pend := meta.process_pending
	if pend.is_empty():
		for raw in meta.warehouse.items():
			var it := raw as ItemInstance
			if it != null:
				it.state.erase(HOLD_KEY)
				it.state.erase(GUARD_KEY)
		return
	var named := {}
	if _is_int(pend.get("uid")):
		named[int(pend["uid"])] = true
	var f := key_fields(String(pend.get("key", "")))
	if not f.is_empty():
		named[int(f["uid"])] = true
	for uid in named:
		var it := meta.warehouse.get_item(int(uid))
		if it != null and not it.state.has(HOLD_KEY):
			it.state[GUARD_KEY] = true


#endregion
