## MOD-564：撤离确认面板的携带清单与地面余物。按实物标识（uid）独立复算面板该写的账：撤离费、付不付得起、
## 背出去几件与标价、扣费后带出的钱、留在地上几件与标价、稀有以上几件、确定键灰不灰；另算每件的结算价值（实例价、堆叠、破损、
## 袋子倍率），和面板标价分开列。确认后拿 [RunResult] 对：真带出的 uid、结算价值、余额，地上的不能出现在带出里。只读，不改宿主。
class_name Mod564ExtractLedger
extends RefCounted


## 面板该写什么（独立复算）
static func expect(run: RunState, node: MapNode) -> Dictionary:
	var fee := PaidExtracts.fee_of(node) if node != null else 0
	var bal := run.wallet.balance if run.wallet != null else 0
	var carried: Array[Dictionary] = []
	var label_sum := 0
	var settle_sum := 0
	for inst in run.board.items():
		var it := inst as ItemInstance
		var row := _row(it)
		row["settle"] = ItemValue.of_in(it, run.board)
		row["counts"] = not (it.is_pinned() or it.def.is_commission() or run._merchant_owns(it.uid))     # 结算按这些跳过
		row["scores"] = bool(row["counts"]) and not it.def.is_bullion()
		carried.append(row)
		label_sum += int(row["label"])
		if bool(row["scores"]):
			settle_sum += int(row["settle"])
	var ground: Array[Dictionary] = []
	var ground_sum := 0
	var rare := 0
	for inst in run.storage.items():
		var row := _row(inst as ItemInstance)
		ground.append(row)
		ground_sum += int(row["label"])
		if int(row["def_rarity"]) >= 2:
			rare += 1
	var affordable := fee <= 0 or bal >= fee
	return {"fee": fee, "balance": bal, "affordable": affordable, "disabled": not affordable,
		"carried": carried, "carried_n": carried.size(), "carried_label": label_sum, "carried_settle": settle_sum,
		"coins": maxi(0, bal - maxi(0, fee)), "ground": ground, "ground_n": ground.size(), "ground_label": ground_sum,
		"rare": rare, "tip": ground.size() > 0}


static func _row(it: ItemInstance) -> Dictionary:
	return {"inst": it, "uid": it.uid, "id": String(it.def.id), "def_rarity": it.def.rarity, "rarity": it.rarity(), "stack": it.stack_count(),
		"broken": it.is_broken(), "label": ItemValue.of(it.def)}


## 面板逐行文字（同一套模板拼，只比数）：[[标签, 值], …]
static func lines(e: Dictionary) -> Array:
	var out := []
	var fee := int(e["fee"])
	if fee > 0:
		out.append([UiText.t("map.row_fee"), UiText.t("map.row_fee_value") % fee + ("" if bool(e["affordable"]) else UiText.t("map.extract_cant_afford"))])
	var n := int(e["carried_n"])
	out.append([UiText.t("map.row_carried"), UiText.tn("map.row_items", n) % [n, int(e["carried_label"]), ""]])
	out.append([UiText.t("map.row_coins"), UiText.t("map.row_coin_value") % int(e["coins"])])
	var g := int(e["ground_n"])
	if g > 0:
		var r := int(e["rare"])
		out.append([UiText.t("map.row_ground"), UiText.tn("map.row_items", g) % [g, int(e["ground_label"]), UiText.t("map.extract_ground_rare") % r if r > 0 else ""]])
	return out


## 确认后的实账：[param r] 是结算结果（没撤成 = null）。返回差异
static func after(e: Dictionary, r: RunResult) -> Array[String]:
	var d: Array[String] = []
	if r == null or not r.is_extracted():
		if bool(e["affordable"]):
			d.append("付得起却没撤成")
		return d
	if not bool(e["affordable"]):
		d.append("付不起却撤成了")
	# 结算入库会给带出的实物重编 uid：按同一个实例对，uid 只作记录（复算时记下的那个）
	var got := {}
	for inst in r.carried:
		got[inst] = true
	for row in e["carried"]:
		if bool(row["counts"]) != got.has(row["inst"]):
			d.append("背包里 %s#%d：该带出 %s，实带 %s" % [row["id"], row["uid"], row["counts"], got.has(row["inst"])])
	for row in e["ground"]:
		if got.has(row["inst"]):
			d.append("地上的 %s#%d 被算进带出" % [row["id"], row["uid"]])
	var want_n := (e["carried"] as Array).filter(func(x: Dictionary) -> bool: return bool(x["counts"])).size()
	if r.carried.size() != want_n:
		d.append("带出 %d 件，复算 %d" % [r.carried.size(), want_n])
	if r.value != int(e["carried_settle"]):
		d.append("结算价值 %d，复算 %d" % [r.value, e["carried_settle"]])
	if r.balance != int(e["coins"]):
		d.append("结算余额 %d，复算 %d" % [r.balance, e["coins"]])
	return d
