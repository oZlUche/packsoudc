## P05-6 词条转移（docs/collaboration/推进/P05-6-transfer.md）：铁匠铺「词条转移」页签。玩家先选要保留的装备（目标）和它的一个位置，
## 再亲自选一件会整件消失的装备（来源）上的一条，付费把那一条（id 与实值）原位换进目标的那一位。确定结果，不抽取，直接生效。
##
## - 目标：沿用刷新的加工位锁（[constant AffixRefresh.LOCK_KEY]）—— 已锁只许那一位；没锁时付款成功才锁成所选位
## - 配对：两件都在本存档仓库、是不同的单件实物；同稀有度（绿～金）、规则表 categories 的首个命中品类相同、各自来源解析出的主属性相同；
##   双方来源都在白名单且适用于该定义（未知来源、主属性为空不回退成普通池默认值）
## - 选位：两侧都是已有永久条、索引为范围内整数；目标旧条与转入条都得在两件的普通加工池里（限定、独占的不能选）；
##   转入后的目标不得重复、互斥、超复杂度；转入条的值必须正是目标主属性下的规则值（不改值凑兼容）；同 id 同值 = 空耗，拒绝
## - 费用：`process.transfer` 按稀有度 {funds, dust}（正整数），另消耗整件来源（不入回购、不产金尘、不转回收额度）
## - 计数：共用 [member MetaState.process_ops] 防重放，另记 [member MetaState.transfer_ops]；刷新次数 = process_ops − fill_ops − transfer_ops
## 这里只改内存；存盘与写失败回滚在 [method GameFlow.transfer_affix]
class_name AffixTransfer
extends RefCounted

## 报价最后一段的存档标识前缀
const SID_TAG := "sid:"
const KIND := "transfer"


#region 费用
## 这一档每次转移的 {funds, dust}；缺行、不是正整数返回空表（调用方拒绝报价）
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


## 导入检查：有普通位的每一档都得有正整数费用；多出来的档位也报
static func fee_problems(r: Dictionary = ItemAffixes.rules()) -> Array[String]:
	var out: Array[String] = []
	for rarity in range(1, ItemAffixes.RED):
		if ItemAffixes.slot_range(rarity, r).y <= 0:
			continue
		if fee(rarity, r).is_empty():
			out.append("process.transfer.%d：缺少或不是正整数 {funds, dust}" % rarity)
	var table: Variant = (r.get("process", {}) as Dictionary).get(KIND, null) if r.get("process", null) is Dictionary else null
	if table is Dictionary:
		for k in table:
			if not str(k).is_valid_int() or int(str(k)) < 1 or int(str(k)) >= ItemAffixes.RED:
				out.append("process.transfer.%s：不是 1～4 的稀有度" % str(k))
	return out
#endregion


#region 资格
## 规则表 categories 里这件首个命中的品类标签（盾、甲、武器分开）；都不中返回空串
static func category_of(def: ItemDef, r: Dictionary = ItemAffixes.rules()) -> String:
	var cats: Variant = r.get("categories", [])
	if def == null or not (cats is Array):
		return ""
	for row in cats:
		if row is Array and (row as Array).size() == 2 and def.tags.has(StringName(String(row[0]))):
			return String(row[0])
	return ""


## 这件的来源解析出的主属性：来源须在白名单且适用于该定义；不适用返回空（不回退成普通池默认值）
static func stat_of(inst: ItemInstance, r: Dictionary = ItemAffixes.rules()) -> StringName:
	var src := String(ItemAffixes.of(inst).get("src", ""))
	if not ItemAffixes.has_sources(r) or ItemAffixes.source_row(src, r).is_empty():
		return &""
	if not ItemAffixes.exclusion_for(inst.def, src, r).is_empty():
		return &""
	var stat := ItemAffixes.stat_for(inst.def, src, r)
	return stat if ItemAffixes.STATS.has(stat) else &""


## 单件能不能参与（目标或来源都要过）；能返回空串，否则 UiText 原因
static func item_why(meta: MetaState, inst: ItemInstance, r: Dictionary = ItemAffixes.rules()) -> String:
	if meta == null or inst == null or inst.def == null or meta.warehouse.get_item(inst.uid) != inst:
		return UiText.t("refresh.no_item")
	if not AffixFill.listed(inst, r):
		return UiText.t("refresh.cant")
	if inst.def.stackable and inst.stack_count() > 1:
		return UiText.t("transfer.stack")
	if inst.legacy_quality():
		return UiText.t("refresh.legacy")
	if not ItemAffixes.malformed(inst.state.get(ItemAffixes.KEY, null)).is_empty() or not AffixFill._lock_ok(ItemAffixes.of(inst)):
		return UiText.t("refresh.bad_data") if inst.state.has(ItemAffixes.KEY) else UiText.t("transfer.no_affix")
	if (ItemAffixes.of(inst).get("rolls", []) as Array).is_empty():
		return UiText.t("transfer.no_affix")
	if AffixRefresh.held(inst):
		return UiText.t("fill.held")
	if inst.is_locked_by_player():
		return UiText.t("fill.locked")
	if ItemValue.damaged(inst) or inst.is_broken():
		return UiText.t("transfer.broken")
	if stat_of(inst, r) == &"":
		return UiText.t("transfer.bad_source")
	return ""


## 两件能不能配成一对（不看选位）；能返回空串
static func pair_why(meta: MetaState, target: ItemInstance, source: ItemInstance, r: Dictionary = ItemAffixes.rules()) -> String:
	var why := item_why(meta, target, r)
	if why != "":
		return why
	if source == null or source == target or source.uid == target.uid:
		return UiText.t("transfer.same")
	why = item_why(meta, source, r)
	if why != "":
		return UiText.t("transfer.source_bad") % why
	# QA-Transfer-Owner：两件各自只有一个归属（仓库各页、局外棋盘、待领奖励、食堂里都只有这一件这个编号）
	if meta.uid_count(target.uid) != 1 or meta.uid_count(source.uid) != 1:
		return UiText.t("transfer.owner")
	if source.def.rarity != target.def.rarity:
		return UiText.t("transfer.rarity")
	if category_of(source.def, r) != category_of(target.def, r) or category_of(target.def, r) == "":
		return UiText.t("transfer.category")
	if stat_of(source, r) != stat_of(target, r):
		return UiText.t("transfer.stat")
	return ""
#endregion


#region 报价
## 报价（预览）：只算不写。[param t] = 目标位、[param s] = 来源位。返回
## {why, op, n, target, source, t, s, lock, old {id, value}, new {id, value}, loss {rolls, enchant, funds, dust}, fee, key}
static func plan(meta: MetaState, target_uid: int, t: int, source_uid: int, s: int, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> Dictionary:
	var out := {"why": "", "op": (meta.process_ops + 1) if meta != null else 1, "n": (meta.transfer_ops + 1) if meta != null else 1,
		"target": target_uid, "source": source_uid, "t": t, "s": s, "lock": -1, "old": {}, "new": {}, "loss": {}, "fee": {}, "key": "",
		"sid": meta.session_id() if meta != null else ""}
	if not ItemAffixes.process_open(KIND, r):     # P05-7 回退：这项加工关了，不报价、不提交（刷新待选照样能结清）
		out["why"] = UiText.t("process.closed")
		return out
	if meta != null and not meta.process_pending.is_empty():
		out["why"] = UiText.t("fill.pending")
		return out
	if not AffixFill.counts_ok(meta):
		out["why"] = UiText.t("process.count_bad")
		return out
	var target := meta.warehouse.get_item(target_uid)
	var source := meta.warehouse.get_item(source_uid) if source_uid != target_uid else null
	if source_uid == target_uid:
		out["why"] = UiText.t("transfer.same")
		return out
	var why := pair_why(meta, target, source, r)
	if why != "":
		out["why"] = why
		return out
	var td := ItemAffixes.of(target)
	var sd := ItemAffixes.of(source)
	var trolls: Array = td["rolls"]
	var srolls: Array = sd["rolls"]
	out["lock"] = AffixRefresh.lock_of(target)
	if t < 0 or t >= trolls.size() or s < 0 or s >= srolls.size():
		out["why"] = UiText.t("refresh.bad_slot")
		return out
	if int(out["lock"]) >= 0 and int(out["lock"]) != t:
		out["why"] = UiText.t("refresh.locked_other") % (int(out["lock"]) + 1)
		return out
	var old: Dictionary = trolls[t]
	var neu: Dictionary = srolls[s]
	out["old"] = {"id": String(old.get("id", "")), "value": int(old.get("value", 0))}
	out["new"] = {"id": String(neu.get("id", "")), "value": int(neu.get("value", 0))}
	out["loss"] = loss_of(meta, source, s, db)
	out["fee"] = fee(target.def.rarity, r)
	why = _slot_why(target, td, t, source, neu, db, r)
	if why == "" and (out["fee"] as Dictionary).is_empty():
		why = UiText.t("transfer.fee_bad")
	elif why == "" and meta.funds < int(out["fee"]["funds"]):
		why = UiText.t("refresh.no_funds")
	elif why == "" and meta.dust < int(out["fee"]["dust"]):
		why = UiText.t("refresh.no_dust")
	out["why"] = why
	out["key"] = quote_key(out, _where(meta, target), _where(meta, source))
	return out


## 指纹里的一件：定义、仓库页与位置、朝向、完整状态（换件、挪位、改状态都让旧报价失效）
static func _where(meta: MetaState, inst: ItemInstance) -> Dictionary:
	return {"def": String(inst.def.id), "page": meta.warehouse.page_of(inst.uid), "at": [inst.origin.x, inst.origin.y],
		"rot": inst.rotation, "state": inst.state}


## 选好的两条能不能换：两条都在两件的普通加工池里、值合规、换后不重复不互斥不超复杂度、不是空耗
static func _slot_why(target: ItemInstance, td: Dictionary, t: int, source: ItemInstance, neu: Dictionary, db: ItemDatabase, r: Dictionary) -> String:
	var t_pool: Array = ItemAffixes.pool(target.def, ItemAffixes.POOL_PROCESS, db, r)["ok"]
	var s_pool: Array = ItemAffixes.pool(source.def, ItemAffixes.POOL_PROCESS, db, r)["ok"]
	var trolls: Array = td["rolls"]
	var old_id := StringName(String((trolls[t] as Dictionary).get("id", "")))
	if not t_pool.has(old_id):
		return UiText.t("refresh.special")
	var stat := stat_of(target, r)
	# QA-Transfer-Data：消耗来源之前先核目标本身 —— 被换掉的原条实值、条数不超容量、其余加工池条的值、没有重复
	if target_why(target, trolls, t_pool, stat, r) != "":
		return UiText.t("transfer.target_bad")
	var id := StringName(String(neu.get("id", "")))
	if not t_pool.has(id) or not s_pool.has(id):
		return UiText.t("transfer.special")
	if not AffixRefresh._is_int(neu.get("value")) or int(neu["value"]) != ItemAffixes.value_of(id, target.def, r, stat) \
			or int(neu["value"]) != ItemAffixes.value_of(id, source.def, r, stat_of(source, r)):
		return UiText.t("transfer.bad_value")
	# 复测退回：来源整件也要合规（未选中的条同样核：未知、重复、值、条数）—— 整件消耗前不能放过坏数据
	if target_why(source, ItemAffixes.of(source).get("rolls", []), s_pool, stat_of(source, r), r) != "":
		return UiText.t("transfer.source_data")
	if id == old_id and int(neu["value"]) == int((trolls[t] as Dictionary).get("value", 0)):
		return UiText.t("transfer.no_change")
	var others: Array[String] = []
	for i in trolls.size():
		if i != t:
			others.append(String((trolls[i] as Dictionary).get("id", "")))
	if others.has(String(id)):
		return UiText.t("transfer.dup")
	var trial := others.duplicate()
	trial.append(String(id))
	if not AffixRefresh._legal(trial, r.get("candidates", {}), ItemAffixes.complex_cap(target.def.rarity, r)):
		return UiText.t("transfer.clash")
	return ""


## 一件现有词条自身合规（目标、来源都用）：条数 ≤ 加工容量、编号是规则表里认识的且不重复、加工池里的条值 = 规则值
## （池外的合法专属条只认编号，不核值）。合规返回空串
static func target_why(target: ItemInstance, trolls: Array, t_pool: Array, stat: StringName, r: Dictionary) -> String:
	if trolls.size() > ItemAffixes.process_cap(target.def, r):
		return "cap"
	var seen: Array[String] = []
	for raw in trolls:
		if not (raw is Dictionary):
			return "row"
		var id := String((raw as Dictionary).get("id", ""))
		if id == "" or seen.has(id):
			return "dup"
		if not (r.get("candidates", {}) as Dictionary).has(id):
			return "unknown"
		seen.append(id)
		if t_pool.has(StringName(id)) and (not AffixRefresh._is_int((raw as Dictionary).get("value")) \
				or int((raw as Dictionary)["value"]) != ItemAffixes.value_of(StringName(id), target.def, r, stat)):
			return "value"
	return ""


## 来源整件消失时一起没了的：其余词条、附魔、放弃的回收额（卖出可得金币、炼化可得尘）
static func loss_of(meta: MetaState, source: ItemInstance, s: int, db: ItemDatabase = null) -> Dictionary:
	var rolls: Array = []
	var all: Array = ItemAffixes.of(source).get("rolls", [])
	for i in all.size():
		if i != s:
			rolls.append(AffixRefresh.ints((all[i] as Dictionary).duplicate(true)))
	var back := Alchemy.preview(meta, [source.uid], 0.5, null, db)
	return {"rolls": rolls, "enchant": source.state.has(Forge.KEY), "funds": int(back["funds"]), "dust": int(back["dust"])}


## 报价指纹：种类、操作号、转移次数、双方身份与整份实例状态（词条、锁、附魔、价值…）、选位、损失、规则版本、费用
static func quote_key(p: Dictionary, td: Dictionary, sd: Dictionary) -> String:
	var f: Dictionary = p["fee"]
	return "|".join([KIND, str(int(p["op"])), str(int(p["n"])), str(int(p["target"])), str(int(p["t"])), str(int(p["lock"])),
		AffixRefresh.canon(td), str(int(p["source"])), str(int(p["s"])), AffixRefresh.canon(sd), AffixRefresh.canon(p["loss"]),
		str(ItemAffixes.RULES_VERSION), str(int(f.get("funds", -1))), str(int(f.get("dust", -1))), SID_TAG + String(p.get("sid", ""))])


## 指纹里的存档标识（最后一段 sid:…；没有 = 空）
static func quote_session(quote: String) -> String:
	var parts := quote.split("|")
	var last := parts[parts.size() - 1] if parts.size() > 0 else ""
	return last.substr(SID_TAG.length()) if last.begins_with(SID_TAG) else ""


## 指纹里的 [操作号, 转移次数]（不是转移指纹 = [-1, -1]）
static func quote_counts(quote: String) -> Array:
	var parts := quote.split("|")
	if parts.size() > 3 and parts[0] == KIND and parts[1].is_valid_int() and parts[2].is_valid_int():
		return [int(parts[1]), int(parts[2])]
	return [-1, -1]
#endregion


#region 提交（只改内存）
## 提交：重算报价，指纹对得上才扣费、目标那一位换成来源那条（加工来源）、锁位、移走来源、两个计数各 +1。
## 返回 {why（空 = 做了）, old, new, at}；不成什么也没动
static func submit(meta: MetaState, target_uid: int, t: int, source_uid: int, s: int, quote: String, db: ItemDatabase = null, r: Dictionary = ItemAffixes.rules()) -> Dictionary:
	var p := plan(meta, target_uid, t, source_uid, s, db, r)
	# QA-Transfer-Session：别的存档里拿到的报价（存档标识对不上），扣款、移走来源之前就拒绝
	if quote != "" and quote_session(quote) != meta.session_id():
		return {"why": UiText.t("transfer.other_save")}
	if quote != String(p["key"]) and quote != "":
		var c := quote_counts(quote)
		if c[0] > 0 and c[0] <= meta.process_ops and c[1] <= meta.transfer_ops:
			return {"why": UiText.t("transfer.stale")}
	if String(p["why"]) != "":
		return {"why": String(p["why"])}
	if quote != String(p["key"]):
		return {"why": UiText.t("refresh.quote_changed")}
	var target := meta.warehouse.get_item(target_uid)
	var data := ItemAffixes.of(target)
	var f: Dictionary = p["fee"]
	var neu := {"id": String(p["new"]["id"]), "value": int(p["new"]["value"]), "src": AffixRefresh.ROLL_SRC}
	if meta.warehouse.remove(source_uid) == null:
		return {"why": UiText.t("refresh.no_item")}
	meta.funds -= int(f["funds"])
	meta.dust -= int(f["dust"])
	(data["rolls"] as Array)[t] = neu
	data[AffixRefresh.LOCK_KEY] = t
	meta.process_ops = int(p["op"])
	meta.transfer_ops = int(p["n"])
	meta.changed.emit()
	return {"why": "", "old": (p["old"] as Dictionary).duplicate(), "new": neu.duplicate(), "at": t}
#endregion
