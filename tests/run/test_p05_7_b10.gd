## P05-7 补测（fix-02 · QA-Process-Coverage-tests r1）· B10 把被消耗的来源算进实账。
## 检验线 4f5caab9f 前只有临时探针（2026-12-15-qa-batch4 money.txt，仅 magic_staff）；这里改成常驻用例，按全部开着的标准制作配方逐张走：
## 空仓尘制两件（实付）→ 各补一槽 → 第二件的一条转进第一件（来源整件消耗）→ 出售或炼化，回收单里混进已消耗编号和重复编号。
## 期望一律独立手算：补槽、转移费用照设计页的表抄，回收额用加工前实测的同件卖价 / 炼化所得（加工费不进回收额），
## 不调用 [AffixFill] / [AffixTransfer] 的报价生成期望。另核：重读磁盘同账、对照组（不转移）只差「来源回收 + 转移费」、Ledger 判「亏或持平」
extends RefCounted

const Ledger := preload("res://tests/run/p05_ledger.gd")
const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")
const SLOT := "p05_7_b10"
const START := 100000
## 设计页「首测费用」（P05-5-fill.md）：稀有度 → [金, 尘]
const FILL_FEES := {1: [20, 10], 2: [40, 20], 3: [80, 40], 4: [160, 80]}
## 设计答复（P05-6-transfer.md）：稀有度 → [金, 尘]
const TRANSFER_FEES := {1: [10, 5], 2: [20, 10], 3: [40, 20], 4: [80, 40]}


static func _content() -> TestSupport.Content:
	return R._content()


## 一份独立存档的局外：钱尘各 START，铁匠铺等级、科技、蓝紫档门槛按这张配方给够，仓库空，先落一次盘
static func _flow(c: TestSupport.Content, rec: SmithRecipeDef) -> GameFlow:
	var f := S.flow(c, SLOT, 0.0)
	f.meta.funds = START
	f.meta.dust = START
	if rec.tech != &"":
		f.meta.tech_levels[String(rec.tech)] = rec.tech_level
	f.meta.facility_levels[Smithy.ID] = maxi(rec.level, maxi(1, int(f.meta.facility_levels.get(Smithy.ID, 1))))
	f.meta.found_defs[String(rec.output)] = true
	f.meta.extracted_defs[String(rec.output)] = true
	f.save_meta()
	return f


## 开着、尘制做得出的配方（顺序 = load_all）
static func _open(c: TestSupport.Content) -> Array[SmithRecipeDef]:
	var out: Array[SmithRecipeDef] = []
	for rec in SmithRecipeDef.load_all():
		var f := _flow(c, rec)
		if StandardCraft.why_closed(f.meta, rec, c.items) == "" and String(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_DUST, c.items)["why"]) == "":
			out.append(rec)
		S.cleanup(SLOT)
	return out


## 尘制一件，存盘；返回 [实例, 这一次实付 {funds, dust}]
static func _craft(f: GameFlow, rec: SmithRecipeDef) -> Array:
	var before := Ledger.snapshot(f.meta)
	var made := StandardCraft.craft(f.meta, rec, StandardCraft.MODE_DUST, f.items)
	if made == null:
		return [null, {}]
	f.save_meta()
	var d := Ledger.diff(before, Ledger.snapshot(f.meta))
	return [made, {"funds": -int(d["funds"]), "dust": -int(d["dust"])}]


static func _fill(f: GameFlow, uid: int) -> String:
	var p := AffixFill.plan(f.meta, uid, f.items)
	if String(p["why"]) != "":
		return String(p["why"])
	return String(f.fill_affix(uid, String(p["key"]))["why"])


static func _transfer(f: GameFlow, target: int, source: int) -> String:
	var p := AffixTransfer.plan(f.meta, target, 0, source, 0, f.items)
	if String(p["why"]) != "":
		return String(p["why"])
	return String(f.transfer_affix(target, 0, source, 0, String(p["key"]))["why"])


## 回收：sell = 快速出售（单里混已消耗、重复编号），dissolve = 炼化同一张单
static func _cash(f: GameFlow, exit: String, uids: Array) -> Dictionary:
	if exit == "sell":
		var got := f.sell_selected(uids)
		return {"count": int(got["count"]), "funds": int(got["funds"]), "dust": 0}
	var d := Alchemy.dissolve(f.meta, uids, null, f.items)
	f.save_meta()
	return {"count": int(d["count"]), "funds": 0, "dust": int(d["dust"])}


## 一件现在的回收额（加工前先量好，之后拿来比）：卖价 / 炼化所得
static func _worth(f: GameFlow, uid: int) -> Dictionary:
	var inst := f.meta.warehouse.get_item(uid)
	return {"sell": MetaState.sell_price_of(inst, f.sell_ratio()), "dust": int(Alchemy.preview(f.meta, [uid], 0.5, null, f.items)["dust"])}


static func _disk(f: GameFlow) -> Dictionary:
	var back := MetaSave.read(f.items, f.meta_path, f.meta_rules)
	return Ledger.snapshot(back) if back != null else {}


## 一张配方一条路线：transfer = 转移组 / 否则对照组。返回 {why（空 = 走通）, end（结束账）, paid, fill, worth, rarity}
static func _route(t: TestCase, c: TestSupport.Content, rec: SmithRecipeDef, exit: String, transfer: bool) -> Dictionary:
	var tag := "%s · %s · %s" % [rec.id, exit, "转移" if transfer else "对照"]
	var f := _flow(c, rec)
	var rarity := c.items.get_def(rec.output).rarity
	var start := Ledger.snapshot(f.meta)
	var a: Array = _craft(f, rec)
	var b: Array = _craft(f, rec)
	if a[0] == null or b[0] == null:
		S.cleanup(SLOT)
		return {"why": "做不出"}
	var ua := (a[0] as ItemInstance).uid
	var ub := (b[0] as ItemInstance).uid
	var paid := {"funds": int(a[1]["funds"]) + int(b[1]["funds"]), "dust": int(a[1]["dust"]) + int(b[1]["dust"])}
	var wa := _worth(f, ua)
	var wb := _worth(f, ub)
	for u in [ua, ub]:
		var why := _fill(f, u)
		if why != "":
			S.cleanup(SLOT)
			return {"why": "补不了：" + why}
	t.eq([_worth(f, ua), _worth(f, ub)], [wa, wb], "%s：补槽后卖价、炼化所得 = 补前（补槽费不进回收额）" % tag)
	var fill_fee: Array = FILL_FEES[rarity]
	var spent_funds: int = int(paid["funds"]) + 2 * int(fill_fee[0])
	var spent_dust: int = int(paid["dust"]) + 2 * int(fill_fee[1])
	var keep_b := true
	if transfer:
		var why := _transfer(f, ua, ub)
		if why != "":
			S.cleanup(SLOT)
			return {"why": "转不了：" + why}
		var tf: Array = TRANSFER_FEES[rarity]
		spent_funds += int(tf[0])
		spent_dust += int(tf[1])
		keep_b = false
		t.check(not f.meta.warehouse.has_item(ub), "%s：来源整件消耗" % tag)
		t.eq(_worth(f, ua), wa, "%s：转入后目标卖价、炼化所得不涨" % tag)
	var got := _cash(f, exit, [ua, ub, ua, ub])
	var want_count := 2 if keep_b else 1
	var want_funds := (int(wa["sell"]) + (int(wb["sell"]) if keep_b else 0)) if exit == "sell" else 0
	t.eq(int(got["count"]), want_count, "%s：回收单混重复与已消耗编号，只兑现 %d 件" % [tag, want_count])
	if exit == "sell":
		t.eq(int(got["funds"]), want_funds, "%s：出售到手 = 加工前实测卖价之和 %d" % [tag, want_funds])
	else:
		# 炼化合批：一起炼不比逐件多（封顶成品单算，其余合起来折）；按加工前逐件实测给上限，另核来源那份确实没算进去
		var single_sum := int(wa["dust"]) + (int(wb["dust"]) if keep_b else 0)
		t.check(int(got["dust"]) <= single_sum + (1 if keep_b else 0), "%s：炼化 %d ≤ 逐件实测之和 %d（合批取整最多差 1）" % [tag, int(got["dust"]), single_sum])
		if not keep_b:
			t.eq(int(got["dust"]), int(wa["dust"]), "%s：只炼目标，所得 = 目标加工前实测" % tag)
	var end := Ledger.snapshot(f.meta)
	var hand_funds: int = START - spent_funds + int(got["funds"])
	var hand_dust: int = START - spent_dust + int(got["dust"])
	t.eq([int(end["funds"]), int(end["dust"])], [hand_funds, hand_dust], "%s：全程账 = 起始 − 制作实付 − 补槽费 −（转移费）+ 回收（手算）" % tag)
	t.eq(end["items"], {}, "%s：仓库清空，没有多出东西" % tag)
	var v := Ledger.verdict(Ledger.diff(start, end))
	t.check(v != Ledger.GROW, "%s：%s → %s，不是只增不减" % [tag, Ledger.describe(Ledger.diff(start, end)), v])
	t.eq(_disk(f), end, "%s：重读磁盘同账" % tag)
	S.cleanup(SLOT)
	return {"why": "", "end": end, "wb": wb, "rarity": rarity, "verdict": v, "line": Ledger.describe(Ledger.diff(start, end))}


static func run_transfer_forfeits_source(t: TestCase) -> void:
	t.begin("P05-7 · B10：开着的每张标准配方，尘制两件 → 各补一槽 → 转移；出售 / 炼化都只兑现目标，来源回收作废，转移组比对照组正好少「来源回收 + 转移费」，全程亏")
	var c := _content()
	var open := _open(c)
	t.check(open.size() >= 8, "开着且尘制做得出的配方至少 8 张（白绿八张）：%d" % open.size())
	var walked := 0
	var skipped: Array[String] = []
	var mixed: Array[String] = []
	for rec in open:
		for exit in ["sell", "dissolve"]:
			var ctl := _route(t, c, rec, exit, false)
			if String(ctl["why"]) != "":
				skipped.append("%s %s：%s" % [rec.id, exit, ctl["why"]])
				continue
			var tx := _route(t, c, rec, exit, true)
			if String(tx["why"]) != "":
				skipped.append("%s %s：%s" % [rec.id, exit, tx["why"]])
				continue
			walked += 1
			for pair in [["对照", ctl], ["转移", tx]]:
				if String(pair[1]["verdict"]) == Ledger.MIXED:
					mixed.append("%s %s %s：%s" % [rec.id, exit, pair[0], pair[1]["line"]])
			var tf: Array = TRANSFER_FEES[int(tx["rarity"])]
			var wb: Dictionary = tx["wb"]
			var gap_funds := int(ctl["end"]["funds"]) - int(tx["end"]["funds"])
			var gap_dust := int(ctl["end"]["dust"]) - int(tx["end"]["dust"])
			if exit == "sell":
				t.eq([gap_funds, gap_dust], [int(wb["sell"]) + int(tf[0]), int(tf[1])], "%s 出售：对照 − 转移 = 来源卖价 %d + 转移费" % [rec.id, int(wb["sell"])])
			else:
				t.eq(gap_funds, int(tf[0]), "%s 炼化：金只差转移费" % rec.id)
				t.check(gap_dust >= int(tf[1]) + int(wb["dust"]) - 1, "%s 炼化：尘差 %d ≥ 来源炼化所得 %d + 转移费 %d（合批取整最多差 1）" % [rec.id, gap_dust, int(wb["dust"]), int(tf[1])])
	t.check(walked >= 1, "至少一张配方两路都走通：%d 组；跳过 %s" % [walked, "；".join(skipped)])
	# 白档没有词条加工；除此之外不该有配方被跳过（跳过的都要说得出原因，供 fix-01 取用时核对）
	for line in skipped:
		t.check(line.contains(UiText.t("refresh.cant")) or line.contains(UiText.t("fill.full")) or line.contains(UiText.t("fill.empty")),
			"跳过原因只能是不能加工 / 没槽可补：%s" % line)
	# 一增一减（花金换尘）按 P05.md §4 不是无风险增殖，但要列出来交检验线走实际反向兑换（尘不能直接换金）
	print("P05-7 B10 一增一减：%s" % ("；".join(mixed) if not mixed.is_empty() else "无"))
	print("P05-7 B10 跳过：%s" % ("；".join(skipped) if not skipped.is_empty() else "无"))


## 反例：判定本身能抓到「多扣一笔」「来源还能再兑现」
static func run_counterexamples(t: TestCase) -> void:
	t.begin("P05-7 · B10 反例：来源被消耗后又兑现一次、目标转入后涨价、少扣转移费，都会被手算账或 Ledger 判出")
	var c := _content()
	var rec: SmithRecipeDef = null
	for r in _open(c):
		if String(r.id) == "smith_magic_staff":
			rec = r
	t.not_null(rec, "magic_staff 配方开着（检验线探针同一张）")
	if rec == null:
		return
	var f := _flow(c, rec)
	var start := Ledger.snapshot(f.meta)
	var a: Array = _craft(f, rec)
	var b: Array = _craft(f, rec)
	var ua := (a[0] as ItemInstance).uid
	var ub := (b[0] as ItemInstance).uid
	var wa := _worth(f, ua)
	var wb := _worth(f, ub)
	t.eq([_fill(f, ua), _fill(f, ub)], ["", ""], "两件各补一槽")
	t.eq(_transfer(f, ua, ub), "", "转移成交")
	var got := _cash(f, "sell", [ua, ub])
	var end := Ledger.snapshot(f.meta)
	var paid := int(a[1]["funds"]) + int(b[1]["funds"])
	var rarity := c.items.get_def(rec.output).rarity
	var hand := START - paid - 2 * int(FILL_FEES[rarity][0]) - int(TRANSFER_FEES[rarity][0]) + int(wa["sell"])
	t.eq(int(end["funds"]), hand, "实际账 = 手算")
	t.check(int(end["funds"]) + int(wb["sell"]) != hand, "反例：来源再兑现一次（+%d）会被手算判出" % int(wb["sell"]))
	t.check(int(end["funds"]) + int(TRANSFER_FEES[rarity][0]) != hand, "反例：少扣转移费会被手算判出")
	t.check(int(got["funds"]) + 1 != int(wa["sell"]), "反例：目标转入后涨 1 金会被判出")
	var grow := Ledger.diff(start, end)
	grow["funds"] = START     # 人为把结束金改成远高于起点、其余不减
	grow["dust"] = 0
	t.eq(Ledger.verdict(grow), Ledger.GROW, "反例：资金净增、其余不减 → 只增不减（不得开放）")
	S.cleanup(SLOT)


## 这一格（点名料 key 或材料格 slot:i）能在固定摊买到的最便宜的那样；买不到 = null
static func _buyable(m: MetaState, items: ItemDatabase, rec: SmithRecipeDef, key: String) -> ItemDef:
	var best: ItemDef = null
	var cands: Array = []
	if key.begins_with("slot:"):
		var slot: Dictionary = rec.slots()[int(key.substr(5))]
		for id in items.ids(true):
			if SmithRecipeDef.slot_fits(slot, items.get_def(id)):
				cands.append(id)
	else:
		cands.append(StringName(key))
	var rules := Market.load_rules()
	for id in cands:
		var d := items.get_def(StringName(String(id)))
		if d == null:
			continue
		for st in Market.stalls():
			if st.fixed and Market.catalogue(rules, items, st, Market.level(m)).has(d.id):
				if best == null or Market.price_of(rules, d) < Market.price_of(rules, best):
					best = d
				break
	return best


static func _stall_of(m: MetaState, items: ItemDatabase, id: StringName) -> StallDef:
	for st in Market.stalls():
		if st.fixed and Market.catalogue(Market.load_rules(), items, st, Market.level(m)).has(id):
			return st
	return null


## 全部真料都在固定摊现买：返回买到的件数（买不齐 = -1，什么也不留）
static func _buy_all(f: GameFlow, rec: SmithRecipeDef) -> int:
	var want: Array = []
	for key in Smithy.line_keys(rec):
		var d := _buyable(f.meta, f.items, rec, key)
		if d == null:
			return -1
		var n := int(rec.inputs[key]) if rec.inputs.has(key) else int(rec.slots()[int(key.substr(5))]["count"])
		for i in n:
			want.append(d.id)
	for id in want:
		if Market.buy_listed(f.meta, Market.load_rules(), f.items, _stall_of(f.meta, f.items, id), id) == null:
			return -1
	f.save_meta()
	return want.size()


static func run_rebuy_real_source(t: TestCase) -> void:
	t.begin("P05-7 · B10 真料补购：来源不再从尘制取得，而是固定摊现买全部真料 → 全真料制作（带一条初始词条）→ 转进补过槽的尘制目标 → 卖 / 炼目标；起终点同账，全程不只增不减，来源那份回收作废")
	var c := _content()
	var walked := 0
	var notes: Array[String] = []
	for rec in _open(c):
		var rarity := c.items.get_def(rec.output).rarity
		if not FILL_FEES.has(rarity):
			continue
		for exit in ["sell", "dissolve"]:
			var f := _flow(c, rec)
			f.meta.facility_levels[Market.ID] = Market.load_rules().slots_per_level.size()
			f.save_meta()
			var start := Ledger.snapshot(f.meta)
			var a: Array = _craft(f, rec)
			if a[0] == null:
				S.cleanup(SLOT)
				continue
			var ua := (a[0] as ItemInstance).uid
			var wa := _worth(f, ua)
			if _fill(f, ua) != "":
				S.cleanup(SLOT)
				continue
			var before_buy := Ledger.snapshot(f.meta)
			if _buy_all(f, rec) < 0:
				notes.append("%s：料在固定摊买不齐" % rec.id)
				S.cleanup(SLOT)
				break
			var bought := -int(Ledger.diff(before_buy, Ledger.snapshot(f.meta))["funds"])
			var before_real := Ledger.snapshot(f.meta)
			var src := StandardCraft.craft(f.meta, rec, StandardCraft.MODE_REAL, f.items)
			f.save_meta()
			if src == null or (ItemAffixes.of(src).get("rolls", []) as Array).is_empty():
				notes.append("%s：全真料没有初始词条（%s）" % [rec.id, "做不出" if src == null else "无词条"])
				S.cleanup(SLOT)
				break
			var labor := -int(Ledger.diff(before_real, Ledger.snapshot(f.meta))["funds"])
			var why := _transfer(f, ua, src.uid)
			if why != "":
				notes.append("%s：真料件转不进尘制件（%s）" % [rec.id, why])
				S.cleanup(SLOT)
				break
			var tag := "%s · %s · 真料补购" % [rec.id, exit]
			t.check(not f.meta.warehouse.has_item(src.uid), "%s：真料来源整件消耗" % tag)
			t.eq(_worth(f, ua), wa, "%s：目标卖价、炼化所得不涨" % tag)
			var got := _cash(f, exit, [ua, src.uid, ua])
			t.eq(int(got["count"]), 1, "%s：只兑现目标一件" % tag)
			var end := Ledger.snapshot(f.meta)
			var fee_f := int(FILL_FEES[rarity][0]) + int(TRANSFER_FEES[rarity][0])
			var fee_d := int(FILL_FEES[rarity][1]) + int(TRANSFER_FEES[rarity][1])
			var hand_funds: int = START - int(a[1]["funds"]) - fee_f - bought - labor + (int(wa["sell"]) if exit == "sell" else 0)
			var hand_dust: int = START - int(a[1]["dust"]) - fee_d + (int(wa["dust"]) if exit == "dissolve" else 0)
			t.eq([int(end["funds"]), int(end["dust"])], [hand_funds, hand_dust], "%s：账 = 起始 − 尘制 − 补槽 − 买料 %d − 工钱 %d − 转移 + 目标回收" % [tag, bought, labor])
			t.eq(end["items"], {}, "%s：仓库清空" % tag)
			t.check(Ledger.verdict(Ledger.diff(start, end)) != Ledger.GROW, "%s：%s，不是只增不减" % [tag, Ledger.describe(Ledger.diff(start, end))])
			t.eq(_disk(f), end, "%s：重读磁盘同账" % tag)
			walked += 1
			S.cleanup(SLOT)
	print("P05-7 B10 真料补购 未走：%s" % ("；".join(notes) if not notes.is_empty() else "无"))
	t.check(walked >= 2, "至少一张配方两种回收都走通：%d 组" % walked)
