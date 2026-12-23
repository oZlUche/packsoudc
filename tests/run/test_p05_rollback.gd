## P05-7 回退开关（P05.md「回退优先关新增制作与加工入口，保留读取和待选恢复」）：affix_rules.process_open 各管
## 单槽刷新、补空槽、词条转移开不开新的一次。关了：报价和提交都拒、什么都不动；读档、已有词条和锁位、已付结果照旧，
## 关之前付了的刷新待选照样能结清并落盘。标准制作另有 craft_rules 每档的 on 开关（test_p05_gold run_off 等已覆盖）
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")
const F := preload("res://tests/run/test_p05_fill.gd")
const X := preload("res://tests/run/test_p05_transfer.gd")


## 现行规则表，[param kinds] 这几项关掉
static func _closed(kinds: Array) -> Dictionary:
	var r := ItemAffixes.load_rules(ItemAffixes.PATH).duplicate(true)
	var sw := {"refresh": true, "fill": true, "transfer": true}
	for k in kinds:
		sw[k] = false
	r["process_open"] = sw
	return r


static func _reset() -> void:
	ItemAffixes.set_rules_for_test(ItemAffixes.load_rules(ItemAffixes.PATH))


static func _opens(r: Dictionary) -> Array:
	return ItemAffixes.PROCESS_KINDS.map(func(k: String) -> bool: return ItemAffixes.process_open(k, r))


static func run_switch(t: TestCase) -> void:
	t.begin("P05-7 回退开关 · 配置：现行写明三项全开；不写 = 全开；写了只许三项、只许真假，错了导入报错、读的时候按关")
	var real := ItemAffixes.load_rules(ItemAffixes.PATH)
	t.eq(real.get("process_open", null), {"refresh": true, "fill": true, "transfer": true}, "现行配置写明三项")
	t.eq([_opens(real), ItemAffixes.process_open_problems(real).size()], [[true, true, true], 0], "现行：三项都开，没有问题")
	var bare := real.duplicate(true)
	bare.erase("process_open")
	t.eq([_opens(bare), ItemAffixes.process_open_problems(bare).size()], [[true, true, true], 0], "不写：全开，不报错（旧配置照旧）")
	var off := _closed(["fill"])
	t.eq([_opens(off), ItemAffixes.process_open_problems(off).size()], [[true, false, true], 0], "只关补一条：只有它关")
	for bad in [[[1], [false, false, false], "不是表：全关"], [{"refresh": 1}, [false, true, true], "值不是真假：那一项按关"],
			[{"melt": true}, [true, true, true], "不认识的项：不影响三项"],
			[null, [false, false, false], "写了空值（和不写不同）：全关"], [{"refresh": null}, [false, true, true], "子项写了空值：那一项按关"]]:
		var r := real.duplicate(true)
		r["process_open"] = bad[0]
		t.eq([_opens(r), ItemAffixes.process_open_problems(r).size()], [bad[1], 1], "%s，导入报 1 条" % bad[2])
	# 照文件读一遍：JSON 里显式写 null 和省略这个键要分开（规则表就是 JSON.parse 出来的）
	var text := JSON.stringify(bare)
	var omit: Dictionary = JSON.parse_string(text)
	var nul: Dictionary = JSON.parse_string(text.substr(0, text.length() - 1) + ",\"process_open\":null}")
	t.eq([omit.has("process_open"), nul.has("process_open"), nul["process_open"]], [false, true, null], "从文本读：省略没有键，显式空值有键")
	var ctx := ContentImporter.Context.new()
	var c := R._content()
	for id in c.items.all_ids():
		ctx.items[id] = c.items.get_def(id)
	var rep_omit := ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, rep_omit, omit)
	var rep_nul := ImportReport.new()
	ContentImporter.validate_affix_rules(ctx, rep_nul, nul)
	t.eq([rep_omit.ok(), rep_nul.ok(), rep_nul.to_text().contains("process_open")], [true, false, true], "导入：省略通过；显式空值报错并点名 process_open")
	t.eq([_opens(omit), _opens(nul)], [[true, true, true], [false, false, false]], "读规则：省略全开；显式空值全关")


static func run_closed(t: TestCase) -> void:
	t.begin("P05-7 回退开关 · 三项都关：报价写暂未开放，拿开着时的报价提交也拒；余额、计数、待选、仓库每件的位置和状态、磁盘全不动；重开后同一件报价照旧")
	var c := R._content()
	var items := c.items
	var staff := R._staff(items, ["flat", "pct", "edge"])
	var axe := F._bare(items, F.GREEN)
	var kite := X._shield(items, X.KITE, [["flat", 1], ["edge", 1]])
	var steel := X._shield(items, X.STEEL, [["flat", 1], ["room", 2]])
	var f := R._flow(c, [staff, axe, kite, steel])
	var qr := AffixRefresh.plan(f.meta, staff.uid, 2, items)
	var qf := AffixFill.plan(f.meta, axe.uid, items)
	var qt := X._quote(f, kite.uid, 1, steel.uid, 1)
	t.eq([String(qr["why"]), String(qf["why"]), String(qt["why"])], ["", "", ""], "开着：刷新、补一条、转移都能报价")
	ItemAffixes.set_rules_for_test(_closed(["refresh", "fill", "transfer"]))
	var closed := UiText.t("process.closed")
	var before := X._snap(f)
	var bytes := FileAccess.get_file_as_bytes(f.meta_path)
	t.eq([String(AffixRefresh.plan(f.meta, staff.uid, 2, items)["why"]), String(AffixFill.plan(f.meta, axe.uid, items)["why"]),
		String(X._quote(f, kite.uid, 1, steel.uid, 1)["why"])], [closed, closed, closed], "关了：三项报价都写暂未开放")
	t.eq(f.refresh_affix(staff.uid, 2, String(qr["key"])), closed, "拿开着时的报价刷新：拒")
	t.eq(String(f.fill_affix(axe.uid, String(qf["key"]))["why"]), closed, "补一条：拒")
	t.eq(String(f.transfer_affix(kite.uid, 1, steel.uid, 1, String(qt["key"]))["why"]), closed, "转移：拒")
	t.eq(X._snap(f), before, "余额、计数、待选、仓库里每件的位置和状态都没动")
	t.eq(FileAccess.get_file_as_bytes(f.meta_path), bytes, "磁盘没动")
	_reset()
	t.eq([String(AffixRefresh.plan(f.meta, staff.uid, 2, items)["key"]), String(AffixFill.plan(f.meta, axe.uid, items)["key"]),
		String(X._quote(f, kite.uid, 1, steel.uid, 1)["key"])], [String(qr["key"]), String(qf["key"]), String(qt["key"])], "重开：三项报价和关之前一样")
	S.cleanup(R.SLOT)


static func run_pending(t: TestCase) -> void:
	t.begin("P05-7 回退开关 · 关之前付了一次刷新：关着读档，已付、待选、锁位、保护都在；照样能换新并落盘；结清后再刷新被拒，其余页签的词条照旧")
	var c := R._content()
	var items := c.items
	var staff := R._staff(items, ["flat", "pct", "edge"])
	var f := R._flow(c, [staff])
	var u := staff.uid
	t.eq(f.refresh_affix(u, 2, String(AffixRefresh.plan(f.meta, u, 2, items)["key"])), "", "开着时付了一次刷新")
	var pend := f.meta.process_pending.duplicate(true)
	ItemAffixes.set_rules_for_test(_closed(["refresh", "fill", "transfer"]))
	var g := S.flow(c, R.SLOT, 0.0, null, true)
	t.eq([g.meta.funds, g.meta.dust, g.meta.process_ops], [920, 960, 1], "关着读档：已付照旧（80 金 40 尘）")
	t.eq(AffixRefresh.canon(g.meta.process_pending), AffixRefresh.canon(pend), "待选原样读回")
	var inst := g.meta.warehouse.get_item(u)
	t.check(inst != null and AffixRefresh.lock_of(inst) == 2 and inst.is_locked_by_player(), "锁位在第 3 条，待选保护挂着")
	t.eq(AffixRefresh.pending_why(g.meta, items), "", "待选对得上，可以结清")
	t.eq(g.choose_refresh(int(pend["op"]), true), "", "关着也能换新")
	t.check(g.meta.process_pending.is_empty() and not inst.is_locked_by_player(), "待选清掉、保护撤了")
	var want := String((pend["new"] as Dictionary)["id"])
	t.eq(String((ItemAffixes.of(inst)["rolls"] as Array)[2]["id"]), want, "第 3 条换成待选那条（%s）" % want)
	var h := S.flow(c, R.SLOT, 0.0, null, true)
	var back := h.meta.warehouse.get_item(u)
	t.check(h.meta.process_pending.is_empty() and back != null and String((ItemAffixes.of(back)["rolls"] as Array)[2]["id"]) == want
		and AffixRefresh.lock_of(back) == 2, "结清已落盘：重读后没有待选，第 3 条是新条，锁位还在")
	t.eq(String(AffixRefresh.plan(h.meta, u, 2, items)["why"]), UiText.t("process.closed"), "结清后再刷新：暂未开放")
	_reset()
	S.cleanup(R.SLOT)
