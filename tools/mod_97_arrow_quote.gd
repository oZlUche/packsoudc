## MOD-97 营地补箭报价与实付的对照表（真 GameFlow 仓库与集市价，跑完删掉临时存档）：
##     godot --headless --path . --script res://tools/mod_97_arrow_quote.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_97/mod97_arrow_quote.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod97_tool"
const SEED := 20261797


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	Support.cleanup(PREFIX)
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _flow() -> GameFlow:
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000
	f.meta.facility_levels[Market.ID] = 1
	f.meta.facility_levels[Smithy.ID] = 1
	return f


static func _bundle(f: GameFlow, left: int) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(&"arrows"), 0)
	inst.uid = f.meta.allocate_uid()
	inst.state[WearProfile.CHARGES_KEY] = left
	f.meta.warehouse.try_add(inst, true)
	return inst


## 一行：报价 → 中间改一处 → 确认；列出报价、拒因、实扣、余额、箭数
static func _row(tag: String, left: int, change: Callable, cfg: Dictionary = {}, same_req: bool = false) -> String:
	var save_uid := ItemInstance._next_uid
	var f := _flow()
	var a := _bundle(f, left)
	var b := _bundle(f, left)
	var g := Q.new(H.new(f, K.snapshot()))
	var q := g.quote(a.uid)
	var ctx := {"f": f, "a": a, "b": b, "g": g, "q": q}
	change.call(ctx)
	var g2: Mod97ArrowQuote = Q.new(H.new(f, K.snapshot(cfg))) if not cfg.is_empty() else g
	var uid: int = int(ctx.get("pick", a.uid))
	var before := f.meta.funds
	var r := g2.confirm(uid, q["ticket"], "r")
	if same_req:
		r = g2.confirm(uid, q["ticket"], "r")
	var paid := before - f.meta.funds     # 两次提交合计的真实扣款
	var inst := f.meta.warehouse.get_item(uid)
	var line := "| %s | %d | %s | %d | %d | %s |" % [tag, int(q["cost"]), ("成（重放）" if bool(r["replay"]) else "成") if bool(r["ok"]) else String(r["why"]), paid,
		f.meta.funds, "%d/%d" % [inst.charges(), inst.def.wear.max_charges] if inst != null else "—"]
	ItemInstance._next_uid = save_uid
	return line


static func table() -> String:
	var rows: Array[String] = ["| 情形 | 报价 | 确认 | 实扣 | 余额 | 箭 |", "|---|---|---|---|---|---|"]
	var none := func(_c: Dictionary) -> void: pass
	rows.append(_row("照报价确认", 10, none))
	rows.append(_row("同请求号重发", 10, none, {}, true))
	var swap := func(c: Dictionary) -> void: c["pick"] = (c["b"] as ItemInstance).uid
	rows.append(_row("换袋（A 凭据补 B）", 10, swap))
	var gone := func(c: Dictionary) -> void: (c["f"] as GameFlow).meta.warehouse.remove((c["a"] as ItemInstance).uid)
	rows.append(_row("报价后这捆没了", 10, gone))
	var used := func(c: Dictionary) -> void: (c["a"] as ItemInstance).state[WearProfile.CHARGES_KEY] = 4
	rows.append(_row("报价后余量变了", 10, used))
	var full := func(c: Dictionary) -> void: (c["a"] as ItemInstance).state.erase(WearProfile.CHARGES_KEY)
	rows.append(_row("报价后已满", 10, full))
	var price := func(c: Dictionary) -> void:
		var f: GameFlow = c["f"]
		var rules := f.market().duplicate() as MarketRules
		rules.price_mult = f.market().price_mult * 2.0
		f.market_rules = rules
	rows.append(_row("报价后单价变了", 10, price))
	var spend := func(c: Dictionary) -> void: (c["f"] as GameFlow).meta.funds = int(c["q"]["cost"]) - 1
	rows.append(_row("报价后花钱（不够）", 0, spend))
	rows.append(_row("关补箭后确认", 10, none, {K.FLETCHING: false}))
	rows.append(_row("关锻造后确认", 10, none, {K.SMITHY: false}))
	return "\n".join(rows)
