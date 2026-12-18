## MOD-122 全部补箭整单报价与实付的对照表（真 GameFlow 仓库与集市价，原 refill_all；跑完删掉临时存档）：
##     godot --headless --path . --script res://tools/mod_122_arrow_batch.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_122/mod122_arrow_batch.gd")
const Q97 := preload("res://core/run/mod_97/mod97_arrow_quote.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod122_tool"
const SEED := 20261822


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


static func _bundle(f: GameFlow, left: int, page: int) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(&"arrows"), 0)
	inst.uid = f.meta.allocate_uid()
	inst.state[WearProfile.CHARGES_KEY] = left
	f.meta.warehouse.place(inst, Vector2i(2 * f.meta.warehouse.page(page).items().size(), 0), 0, page)
	return inst


## 一行：三页仓库，三捆木箭剩 0（第 0 页）/ 10（第 2 页）/ 25（第 0 页）。[param funds] 余额（-1 = 刚好够全补）；
## 报价 → 中间改一处 → 确认（可连发两次）
static func _row(tag: String, funds: int, change: Callable, cfg: Dictionary = {}, twice: bool = false) -> String:
	var save_uid := ItemInstance._next_uid
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	f.meta.facility_levels[Market.ID] = 1
	f.meta.facility_levels[Smithy.ID] = 1
	f.meta.warehouse.set_page_count(3)
	var b := [_bundle(f, 0, 0), _bundle(f, 10, 2), _bundle(f, 25, 0)]
	var costs: Array = b.map(func(x) -> int: return Fletching.cost_of(f.market(), x))
	f.meta.funds = Fletching.total_cost(f.meta, f.market()) if funds == -1 else (int(costs[0]) + int(costs[2]) if funds == -2 else funds)
	var g := Q.new(H.new(f, K.snapshot()))
	var q := g.quote()
	var ctx := {"f": f, "b": b}
	change.call(ctx)
	var g2: Mod122ArrowBatch = Q.new(H.new(f, K.snapshot(cfg))) if not cfg.is_empty() else g
	var funds0 := f.meta.funds
	var r := g2.confirm(q["ticket"], "r")
	if twice:
		r = g2.confirm(q["ticket"], "r")
	var t: Dictionary = q["ticket"]
	var res := "成" if bool(r["ok"]) else String(r["why"])
	if bool(r["ok"]) and bool(r["replay"]):
		res = "成（重放）"
	var line := "| %s | %d/%d/%d | %s | %s | %d | %s |" % [tag, int(t.get("count", 0)), int(t.get("spent", 0)), int(t.get("left", 0)),
		",".join((t.get("pages", []) as Array).map(func(p) -> String: return str(p))), res, funds0 - f.meta.funds,
		" / ".join(b.map(func(x) -> String: return str((x as ItemInstance).charges())))]
	Support.cleanup(PREFIX)
	ItemInstance._next_uid = save_uid
	return line


static func table() -> String:
	var rows: Array[String] = ["| 情形 | 报价 count/spent/left | 受影响页 | 确认 | 实扣 | 三捆箭数 |", "|---|---|---|---|---|---|"]
	var none := func(_c: Dictionary) -> void: pass
	rows.append(_row("余额刚够全补", -1, none))
	rows.append(_row("同请求号重发", -1, none, {}, true))
	rows.append(_row("首捆就不够", 1, none))
	rows.append(_row("中途停（够首捆 + 最便宜那捆）", -2, none))
	var one := func(c: Dictionary) -> void:
		var f: GameFlow = c["f"]
		var g := Q97.new(H.new(f, K.snapshot()))
		var x: ItemInstance = c["b"][1]
		g.confirm(x.uid, g.quote(x.uid)["ticket"], "single")
	rows.append(_row("报价后单补过一捆", 1000, one))
	var swap := func(c: Dictionary) -> void: (c["b"][2] as ItemInstance).state[WearProfile.CHARGES_KEY] = 0
	rows.append(_row("报价后换序", 1000, swap))
	var price := func(c: Dictionary) -> void:
		var f: GameFlow = c["f"]
		var rules := f.market().duplicate() as MarketRules
		rules.price_mult = f.market().price_mult * 2.0
		f.market_rules = rules
	rows.append(_row("报价后单价变了", 1000, price))
	rows.append(_row("关补箭后确认", 1000, none, {K.FLETCHING: false}))
	rows.append(_row("关锻造后确认", 1000, none, {K.SMITHY: false}))
	return "\n".join(rows)
