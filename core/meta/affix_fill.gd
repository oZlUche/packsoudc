## P05-5 补空槽（docs/collaboration/推进/P05-5-fill.md）：铁匠铺「补一条」页签选仓库里的一件，付费在词条末尾随机追加一条普通加工词条，直接生效、不能重选。
##
## - 容量：稀有度的 [method ItemAffixes.process_cap]；占用：现有永久 rolls 条数。slots / miss / why 留作出生记录不改（补后条数可以超过出生槽数）
## - 候选：普通加工池（[method ItemAffixes.pool] POOL_PROCESS），去掉现有每一条（锁住的那条也算），再按现有全部条过滤互斥、复杂度；
##   概率同刷新（[method AffixRefresh.odds]：类别权重 40 / 25，类内等权）。满槽报「已达槽位上限」，没满但没有候选报「没有可添加的词条」，都不收费
## - 零条件：没有词条数据的合法装备在首次成功时才建 {v, src, slots: 0, rolls}；src 有新品质标记（标准制作打出来的）记 dust，其余记 legacy。
##   报价、读档都不写回
## - 新条记加工来源 `src: process`；不建刷新锁，已有锁位（[constant AffixRefresh.LOCK_KEY]）原索引不动
## - 随机：和刷新共用 [member MetaState.process_ops]（防旧请求重放），按种类各算各的：补槽用第几次补槽（[member MetaState.fill_ops]），
##   刷新用 process_ops − fill_ops（老档 fill_ops 缺省 0，刷新种子不变）。fill_ops 大于 process_ops = 计数坏了，两种加工都拒绝
## - 提交：没有待选。报价指纹绑定实例、定义、现有词条和锁、容量、操作号、补槽次数、规则版本、候选权重与值、费用；
##   提交重算一致才抽取，扣费、追加、两个计数一次改完。刷新待选期间拒绝
## 这里只改内存；存盘与写失败回滚在 [method GameFlow.fill_affix]
class_name AffixFill
extends RefCounted

const KIND := "fill"
## 种子用的来源名（与掉落、制作、刷新的随机流都分开）
const SEED_SRC := "process_fill"


#region 费用
## 这一档每补一条的 {funds, dust}；缺行、不是正整数返回空表（调用方拒绝报价）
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
		if not (v is int or v is float) or float(v) != floorf(float(v)) or int(v) <= 0:
			return {}
		out[k] = int(v)
	return out


## 导入检查：有普通位的每一档（稀有度 1..4）都得有正整数费用；表里多出来的档位（不是 1..4）也报
static func fee_problems(r: Dictionary = ItemAffixes.rules()) -> Array[String]:
	var out: Array[String] = []
	for rarity in range(1, ItemAffixes.RED):
		if ItemAffixes.slot_range(rarity, r).y <= 0:
			continue
		if fee(rarity, r).is_empty():
			out.append("process.fill.%d：缺少或不是正整数 {funds, dust}" % rarity)
	var table: Variant = (r.get("process", {}) as Dictionary).get(KIND, null) if r.get("process", null) is Dictionary else null
	if table is Dictionary:
		for k in table:
			if not str(k).is_valid_int() or int(str(k)) < 1 or int(str(k)) >= ItemAffixes.RED:
				out.append("process.fill.%s：不是 1～4 的稀有度" % str(k))
	return out
#endregion


#region 计数与种子
## 加工计数关系对不对：补槽、转移次数非负，分项和不超过总次数（P05-6 起三种加工共用）
static func counts_ok(meta: MetaState) -> bool:
	return meta != null and meta.process_ops >= 0 and meta.fill_ops >= 0 and meta.transfer_ops >= 0 \
		and meta.fill_ops + meta.transfer_ops <= meta.process_ops


## 第 [param n] 次补槽的种子（只看补槽次数：预览、排序、切语言、取消、刷新都不推进它）
static func seed_of(n: int) -> int:
	return ItemAffixes.seed_of(0, SEED_SRC, 0, n, 0)
#endregion


#region 资格与候选
## 这件补上的词条按哪个来源算主属性：有词条数据照它的 src；没有的，标准制作打出来的（新品质标记）记 dust，其余记 legacy
static func src_of(inst: ItemInstance) -> String:
	var data := ItemAffixes.of(inst)
	if not data.is_empty():
		return String(data.get("src", ""))
	return ItemAffixes.SRC_DUST if inst.state.has(ItemInstance.QUALITY_V_KEY) else ItemAffixes.SRC_LEGACY


## 这件能不能进「补一条」的列表（品类能做普通加工）；不看满没满、有没有候选
static func listed(inst: ItemInstance, r: Dictionary = ItemAffixes.rules()) -> bool:
	return inst != null and inst.def != null and ItemAffixes.process_cap(inst.def, r) > 0 \
		and ItemAffixes.exclusion_for(inst.def, ItemAffixes.SRC_REAL, r).is_empty()


## 现有条（锁住的也算）之后再追加的候选（按规则表里的顺序）
static func candidates(def: ItemDef, data: Dictionary, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> Array[StringName]:
	var out: Array[StringName] = []
	var have: Array[String] = []
	for raw in data.get("rolls", []):
		have.append(String((raw as Dictionary).get("id", "")))
	var table: Dictionary = r.get("candidates", {})
	var cap := ItemAffixes.complex_cap(def.rarity, r)
	for raw in ItemAffixes.pool(def, ItemAffixes.POOL_PROCESS, db, r)["ok"]:
		var id := String(raw)
		if have.has(id):
			continue
		var trial := have.duplicate()
		trial.append(id)
		if AffixRefresh._legal(trial, table, cap):
			out.append(StringName(id))
	return out


## 锁位要么没有，要么是范围内的整数（0.5 这种不截断、不当第 1 位）
static func _lock_ok(data: Dictionary) -> bool:
	if not data.has(AffixRefresh.LOCK_KEY):
		return true
	var v: Variant = data[AffixRefresh.LOCK_KEY]
	return AffixRefresh._is_int(v) and int(v) >= 0 and int(v) < (data.get("rolls", []) as Array).size()


## 这件整件能不能补（不看钱、尘、候选）；能返回空串，否则是 UiText 的原因
static func item_why(meta: MetaState, inst: ItemInstance, r: Dictionary = ItemAffixes.rules()) -> String:
	if meta == null or inst == null or inst.def == null or meta.warehouse.get_item(inst.uid) != inst:
		return UiText.t("refresh.no_item")
	if not listed(inst, r):
		return UiText.t("refresh.cant")
	if inst.legacy_quality():
		return UiText.t("refresh.legacy")
	if inst.state.has(ItemAffixes.KEY) and (not ItemAffixes.malformed(inst.state[ItemAffixes.KEY]).is_empty() or not _lock_ok(ItemAffixes.of(inst))):
		return UiText.t("refresh.bad_data")
	if AffixRefresh.held(inst):
		return UiText.t("fill.held")
	if inst.is_locked_by_player():
		return UiText.t("fill.locked")
	if ItemValue.damaged(inst) or inst.is_broken():
		return UiText.t("fill.broken")
	return ""


## 报价（预览）：只算不写。返回
## {why（空 = 能提交）, op（下一操作号）, n（下一次补槽）, uid, def, src, have（现有条数）, cap, cands, odds, values, fee, key（指纹）}
static func plan(meta: MetaState, uid: int, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> Dictionary:
	var out := {"why": "", "op": (meta.process_ops + 1) if meta != null else 1, "n": (meta.fill_ops + 1) if meta != null else 1,
		"uid": uid, "def": "", "src": "", "have": 0, "cap": 0, "cands": [] as Array[StringName], "odds": {}, "values": {}, "fee": {}, "key": "",
		"sid": meta.session_id() if meta != null else ""}
	if not ItemAffixes.process_open(KIND, r):     # P05-7 回退：这项加工关了，不报价、不提交（刷新待选照样能结清）
		out["why"] = UiText.t("process.closed")
		return out
	if meta != null and not meta.process_pending.is_empty():
		out["why"] = UiText.t("fill.pending")
		return out
	if not counts_ok(meta):
		out["why"] = UiText.t("process.count_bad")
		return out
	var inst: ItemInstance = meta.warehouse.get_item(uid)
	var why := item_why(meta, inst, r)
	if why != "":
		out["why"] = why
		return out
	var data := ItemAffixes.of(inst)
	var src := src_of(inst)
	out["def"] = String(inst.def.id)
	out["src"] = src
	# QA-Fill-Source：来源不认识（改坏、旧夹具）时主属性为空，补上的值会是 0 —— 预览、提交都拦下
	if ItemAffixes.stat_for(inst.def, src, r) == &"" or (ItemAffixes.has_sources(r) and ItemAffixes.source_row(src, r).is_empty()):
		out["why"] = UiText.t("fill.src_bad")
		return out
	out["have"] = (data.get("rolls", []) as Array).size()
	out["cap"] = ItemAffixes.process_cap(inst.def, r)
	var f := fee(inst.def.rarity, r)
	out["fee"] = f
	if int(out["have"]) >= int(out["cap"]):
		out["why"] = UiText.t("fill.full")
		out["key"] = quote_key(out, data)
		return out
	var cands := candidates(inst.def, data, db, r)
	out["cands"] = cands
	out["odds"] = AffixRefresh.odds(cands, r)
	var stat := ItemAffixes.stat_for(inst.def, src, r)
	var values := {}
	for id in cands:
		values[id] = ItemAffixes.value_of(id, inst.def, r, stat)
	out["values"] = values
	if cands.is_empty():
		out["why"] = UiText.t("fill.empty")
	elif f.is_empty():
		out["why"] = UiText.t("fill.fee_bad")
	elif meta.funds < int(f["funds"]):
		out["why"] = UiText.t("refresh.no_funds")
	elif meta.dust < int(f["dust"]):
		out["why"] = UiText.t("refresh.no_dust")
	out["key"] = quote_key(out, data)
	return out


## 报价指纹：种类、操作号、补槽次数、物品身份、来源、现有词条快照（含锁）、容量、规则版本、费用、候选及权重与值
static func quote_key(p: Dictionary, data: Dictionary) -> String:
	var f: Dictionary = p["fee"]
	var parts: Array[String] = [KIND, str(int(p["op"])), str(int(p["n"])), str(int(p["uid"])), String(p["def"]), String(p["src"]),
		AffixRefresh.canon(data), str(int(p["cap"])), str(ItemAffixes.RULES_VERSION), str(int(f.get("funds", -1))), str(int(f.get("dust", -1)))]
	var odds_: Dictionary = p["odds"]
	for id in p["cands"]:
		parts.append("%s:%.6f:%d" % [id, float(odds_.get(id, 0.0)), int((p["values"] as Dictionary).get(id, 0))])
	parts.append(AffixRefresh.SID_TAG + String(p.get("sid", "")))     # QA-Process-Session：这次读档的标识，最后一段
	return "|".join(parts)


## 指纹里的操作号（不是补槽指纹 = -1）
static func quote_op(quote: String) -> int:
	var parts := quote.split("|")
	return int(parts[1]) if parts.size() > 2 and parts[0] == KIND and parts[1].is_valid_int() else -1


## 这份补槽报价对应的那次补槽确实落在那件实物上：计数都走过了；那件还在、定义一样；
## 现在的词条 = 报价时的快照 + 末尾多一条加工来源的词条
static func done_on_item(meta: MetaState, quote: String) -> bool:
	var parts := quote.split("|")
	if meta == null or parts.size() < 8 or parts[0] != KIND or not parts[3].is_valid_int():
		return false
	var op := quote_op(quote)
	var qn := quote_n(quote)
	if op <= 0 or op > meta.process_ops or qn <= 0 or qn > meta.fill_ops:
		return false
	var inst := meta.warehouse.get_item(int(parts[3]))
	if inst == null or inst.def == null or String(inst.def.id) != parts[4]:
		return false
	var snap: Variant = JSON.parse_string(parts[6])
	if not (snap is Dictionary):
		return false
	var before: Array = (snap as Dictionary).get("rolls", [])
	var now: Array = ItemAffixes.of(inst).get("rolls", [])
	if now.size() != before.size() + 1 or String((now[now.size() - 1] as Dictionary).get("src", "")) != AffixRefresh.ROLL_SRC:
		return false
	return AffixRefresh.canon(now.slice(0, before.size())) == AffixRefresh.canon(before)


## 指纹里的补槽次数（第 3 段；不是补槽指纹 = -1）
static func quote_n(quote: String) -> int:
	var parts := quote.split("|")
	return int(parts[2]) if parts.size() > 3 and parts[0] == KIND and parts[2].is_valid_int() else -1
#endregion


#region 提交（只改内存）
## 提交：重算报价，指纹对得上才抽取、扣费、追加、操作号与补槽次数各 +1。
## 返回 {why（空 = 做了）, roll {id, value, src}, at（追加在第几位）}；不成什么也没动
static func submit(meta: MetaState, uid: int, quote: String, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> Dictionary:
	var p := plan(meta, uid, db, r)
	if String(p["why"]) != "":
		return {"why": String(p["why"])}
	if quote != String(p["key"]):
		# QA-Fill-Stale：只凭两个全局计数说不清是不是这件补过（别的件补了也会走计数）。要那件实物能印证：
		# 报价时的词条快照 + 末尾多了一条加工来源的词条，计数也都走过了，才说「做过了」；否则一律中性的「情况变了」
		# QA-Process-Session：别的存档或读档前的报价（不是已落在这件上的那次）→ 过期，扣款前拒绝
		if done_on_item(meta, quote):
			return {"why": UiText.t("fill.stale")}
		return {"why": UiText.t("process.expired" if AffixRefresh.foreign(meta, quote) else "refresh.quote_changed")}
	var n := int(p["n"])
	var new_id := AffixRefresh.draw(p["cands"], seed_of(n), r)
	if new_id == &"":
		return {"why": UiText.t("fill.empty")}
	var inst := meta.warehouse.get_item(uid)
	if not inst.state.has(ItemAffixes.KEY):
		inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": String(p["src"]), "slots": 0, "rolls": []}
	var data := ItemAffixes.of(inst)
	var roll := {"id": String(new_id), "value": int((p["values"] as Dictionary)[new_id]), "src": AffixRefresh.ROLL_SRC}
	var f: Dictionary = p["fee"]
	meta.funds -= int(f["funds"])
	meta.dust -= int(f["dust"])
	(data["rolls"] as Array).append(roll)
	meta.process_ops = int(p["op"])
	meta.fill_ops = n
	meta.changed.emit()
	return {"why": "", "roll": roll.duplicate(), "at": (data["rolls"] as Array).size() - 1}
#endregion


#region GATE-01：白送一条（学徒）。不收费、不走加工计数，资格和候选跟付费的一样
static func can_gift(inst: ItemInstance, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> bool:
	if not listed(inst, r) or inst.legacy_quality() or AffixRefresh.held(inst) or ItemValue.damaged(inst) or inst.is_broken():
		return false
	var data := ItemAffixes.of(inst)
	if inst.state.has(ItemAffixes.KEY) and (not ItemAffixes.malformed(inst.state[ItemAffixes.KEY]).is_empty() or not _lock_ok(data)):
		return false
	return (data.get("rolls", []) as Array).size() < ItemAffixes.process_cap(inst.def, r) and ItemAffixes.stat_for(inst.def, src_of(inst), r) != &"" \
		and not candidates(inst.def, data, db, r).is_empty()


static func gift(inst: ItemInstance, seed_value: int, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> bool:
	if not can_gift(inst, db, r):
		return false
	var src := src_of(inst)
	var id := AffixRefresh.draw(candidates(inst.def, ItemAffixes.of(inst), db, r), seed_value, r)
	if id == &"":
		return false
	if not inst.state.has(ItemAffixes.KEY):
		inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": src, "slots": 0, "rolls": []}
	(ItemAffixes.of(inst)["rolls"] as Array).append({"id": String(id), "value": ItemAffixes.value_of(id, inst.def, r, ItemAffixes.stat_for(inst.def, src, r)), "src": AffixRefresh.ROLL_SRC})
	return true
#endregion
