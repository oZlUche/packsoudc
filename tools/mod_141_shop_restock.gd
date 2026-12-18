## MOD-141 地图商店换货对照表（真 ShopSession、真道具表、测试用规则：货 6 件、无包无金银；每家店给 1 次刷新）：
##     godot --headless --path . --script res://tools/mod_141_shop_restock.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_141/mod141_shop_restock.gd")
const Shop := preload("res://tests/run/test_shop_barter_290.gd")
const SEED := 20261841


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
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


## 一件可换的货（不是卖进来的、包、金银）
static func _ware(s: ShopSession) -> ItemInstance:
	for v in s.board.items():
		if not Q.kept(v as ItemInstance):
			return v
	return null


## 一行：开一家店（卖进一把刀），报价 → 中间改一处 → 确认（可连发两次）
static func _row(db: ItemDatabase, tag: String, change: Callable, cfg: Dictionary = {}, stock: int = 6, twice: bool = false) -> String:
	var save_uid := ItemInstance._next_uid
	var wallet := Wallet.new(500)
	var s := Shop._shop(db, wallet, Shop._node(9), Shop._rules(stock))
	s.refreshes = 1
	var mine := ItemInstance.create(db.get_def(&"knife"))
	s.home_board.try_add(mine)
	Shop._give(s, mine)
	s.deal()
	var g := Q.new(s, cfg)
	var at := mine.origin
	var q := g.quote()
	var ctx := {"s": s, "g": g, "db": db}
	change.call(ctx)
	var bal := wallet.balance
	var r := g.confirm(q["ticket"], "r")
	if twice:
		r = g.confirm(q["ticket"], "r")
	var res := "成" if bool(r["ok"]) else String(r["why"])
	if bool(r["ok"]) and bool(r["replay"]):
		res = "成（重放）"
	var line := "| %s | %s | %d | %d | %d | %s |" % [tag, res, bal - wallet.balance, s.refreshed, int(r["notes"]),
		"原位" if s.board.has_item(mine.uid) and mine.origin == at else "动了"]
	ItemInstance._next_uid = save_uid
	return line


static func table() -> String:
	var db := Shop._items()
	var rows: Array[String] = ["| 情形 | 确认 | 本次扣钱 | 刷新数 | 通知 | 卖入的刀 |", "|---|---|---|---|---|---|"]
	var none := func(_c: Dictionary) -> void: pass
	rows.append(_row(db, "换一批", none))
	rows.append(_row(db, "同请求号重发", none, {}, 6, true))
	var table_on := func(c: Dictionary) -> void:
		var s: ShopSession = c["s"]
		Shop._take(s, _ware(s))
	rows.append(_row(db, "交易盘有物", table_on))
	var poor := func(c: Dictionary) -> void:
		var s: ShopSession = c["s"]
		s.wallet = Wallet.new(s.refresh_price() - 1)
	rows.append(_row(db, "钱不足", poor))
	var used := func(c: Dictionary) -> void:
		var s: ShopSession = c["s"]
		var g: Mod141ShopRestock = c["g"]
		g.confirm(g.quote()["ticket"], "first")
		s.refreshes = 1
	rows.append(_row(db, "报价后已换过（旧序次）", used))
	rows.append(_row(db, "无可放新货", none, {}, 0))
	rows.append(_row(db, "停刷新", none, {Q.KEY: false}))
	var bought := func(c: Dictionary) -> void:
		var s: ShopSession = c["s"]
		Shop._take(s, _ware(s))
		s.deal()
	rows.append(_row(db, "报价后买走一件", bought))
	return "\n".join(rows)
