## MOD-215 仓库整理对照表（真 GameFlow + 局外仓库；隔离局外档）：
##     godot --headless --path . --script res://tools/mod_215_warehouse_tidy.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时档用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_215/mod215_warehouse_tidy.gd")
const T := preload("res://tests/meta/test_mod_215_warehouse_tidy.gd")
const SEED := 20262150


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



static func _r(r: Dictionary) -> String:
	if not bool(r.get("ok", false)):
		return String(r.get("why", ""))
	return "成" + ("（重放）" if bool(r.get("replayed", false)) else "") + ("，挪 %d 件" % int(r.get("moved", 0)) if r.has("moved") else "")


static func _row(name: String, how: String, reply: String, f: GameFlow, plan: Variant) -> String:
	var mem := T.layout(f.meta.warehouse)
	var d := T.disk(f)
	var cmp := func(x: Dictionary) -> String:
		return "= 预览" if plan is Dictionary and x == plan else ("= 原样" if x == _keep else "其他")
	return "| %s | %s | %s | %s | %s |" % [name, how, reply, cmp.call(mem), cmp.call(d)]


static var _keep: Dictionary = {}


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 情形 | 走法 | 回答 | 内存 | 盘上 |", "|---|---|---|---|---|"]
	var names := {GridTidy.SORT_KIND: "类型", GridTidy.SORT_SIZE: "大小", GridTidy.SORT_RARITY: "稀有度"}
	for mode in [GridTidy.SORT_KIND, GridTidy.SORT_SIZE, GridTidy.SORT_RARITY]:
		var mf := T.flow()
		_keep = T.layout(mf.meta.warehouse)
		var mg: Mod215WarehouseTidy = Q.new(mf)
		var mpv := mg.preview(Q.SCOPE_ALL, 0, mode)
		var same := "预览 = 原排序" if mpv["plan"] == T.original(mf, Q.SCOPE_ALL, 0, mode) else "预览和原排序不同"
		rows.append(_row("跨页 · 按%s" % names[mode], "MOD-215", _r(mg.confirm(mpv["ticket"], "c")) + "；" + same, mf, mpv["plan"]))
		rows.append(_row("跨页 · 按%s · 同号重放" % names[mode], "MOD-215", _r(mg.confirm(mpv["ticket"], "c")), mf, mpv["plan"]))
		var h := T.flow()
		_keep = T.layout(h.meta.warehouse)
		var want := T.original(h, Q.SCOPE_ALL, 0, mode)
		rows.append(_row("跨页 · 按%s" % names[mode], "原入口", "成" if GridTidy.tidy_all(h.meta.warehouse.pages, mode) else "否", h, want))
	var f := T.flow()
	_keep = T.layout(f.meta.warehouse)
	var g: Mod215WarehouseTidy = Q.new(f)
	f.module_switches = {String(Q.KEY_CROSS): false}
	rows.append(_row("关跨页 · 整仓库", "MOD-215", _r(g.preview(Q.SCOPE_ALL, 0)), f, null))
	var pv := g.preview(Q.SCOPE_PAGE, 1)
	rows.append(_row("关跨页 · 整第二页", "MOD-215", _r(g.confirm(pv["ticket"], "p")), f, pv["plan"]))
	f.module_switches = {String(Q.KEY_TIDY): false}
	_keep = T.layout(f.meta.warehouse)
	rows.append(_row("关整理", "MOD-215", _r(g.preview(Q.SCOPE_PAGE, 1)), f, null))
	f.module_switches = {}
	rows.append(_row("空页", "MOD-215", _r(g.preview(Q.SCOPE_PAGE, 0)), f, null))
	var s := T.flow()
	_keep = T.layout(s.meta.warehouse)
	var gs: Mod215WarehouseTidy = Q.new(s)
	var ps := gs.preview(Q.SCOPE_ALL, 0)
	s.meta.warehouse.set_page_count(3)
	rows.append(_row("预览后加一页", "MOD-215", _r(gs.confirm(ps["ticket"], "s")), s, ps["plan"]))
	var w := T.flow()
	_keep = T.layout(w.meta.warehouse)
	var gw: Mod215WarehouseTidy = Q.new(w)
	var pw := gw.preview(Q.SCOPE_ALL, 0)
	var held := T.block(w.meta_path)
	rows.append(_row("保存失败", "MOD-215", _r(gw.confirm(pw["ticket"], "w")), w, pw["plan"]))
	DirAccess.remove_absolute(held)
	rows.append(_row("拿掉阻碍重试", "MOD-215", _r(gw.confirm(pw["ticket"], "w")), w, pw["plan"]))
	var j := T.flow()
	j.meta.warehouse = Warehouse.new(Vector2i(4, 3), MetaState.WAREHOUSE_ID, 1)
	for x in T.JAM:
		var inst := ItemInstance.create(j.items.get_def(x[0]))
		inst.uid = j.meta.allocate_uid()
		j.meta.warehouse.page(0).place(inst, x[1], int(x[2]))
	_keep = T.layout(j.meta.warehouse)
	rows.append(_row("排不回（4×3 异形件）", "MOD-215", _r(Q.new(j).preview(Q.SCOPE_PAGE, 0)), j, null))
	rows.append(_row("排不回（4×3 异形件）", "原入口", "成" if GridTidy.tidy(j.meta.warehouse.page(0)) else "否", j, null))
	T.cleanup()
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
