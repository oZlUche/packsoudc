## VAULT-01 界面：后勤里的宝库页（没往来不列）、二选一、看货、挑一件；结算页的二选一
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const ResultScreenScript := preload("res://ui/game/result_screen.gd")


static func _key(from: Node, name_: String) -> Button:
	return from.find_child(name_, true, false) as Button


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("VAULT-01 · 宝库页：二选一、看货、挑一件")
	var f: GameFlow = W178._flow()
	var bare: Control = W178._screen(f, root)
	t.check(not bare.sub_tab_buttons().has("vault"), "没往来过：不列")
	bare.queue_free()
	f.meta.vault.add_closing("r", 22800, 11400)
	var s: Control = W178._screen(f, root)
	s.show_tab("vault")
	var p = s.vault_panel()
	t.check(p != null and _key(p, "OpenOne").disabled, "没决定去向：不能看货")
	_key(p, "Path_vault").pressed.emit()
	t.eq([f.meta.vault.chances, f.meta.vault.value], [11, 800], "入藏")
	t.check(p.find_child("ClosingBox", true, false) == null, "选过就收起来")
	_key(p, "OpenTen").pressed.emit()
	t.eq([f.meta.vault.rows.size(), f.meta.vault.chances], [10, 1], "连看十次，十行")
	t.check(p.find_child("Row_9", true, false) != null and _key(p, "OpenOne").disabled, "十行都摆着，没挑完不能再看")
	var held := f.meta.warehouse.items().size() + (f.meta.canteen.store.items().size() if f.meta.canteen.store != null else 0)
	(p.find_child("Row_9", true, false).find_child("Lot_2", true, false).find_child("Pick", true, false) as Button).pressed.emit()
	t.eq(f.meta.vault.rows.size(), 9, "挑了一件，那一行收走")
	t.eq(f.meta.warehouse.items().size() + (f.meta.canteen.store.items().size() if f.meta.canteen.store != null else 0), held + 1, "进了仓库")
	f.meta.vault.rows.clear()
	f.meta.vault.chances = 3
	p.refresh()
	t.check(_key(p, "Kind_material") != null and _key(p, "Kind_armor") == null, "委托：没有候选的大类不列")
	_key(p, "Kind_material").pressed.emit()
	_key(p, "Sub_beast_part").pressed.emit()
	_key(p, "SeekGo").pressed.emit()
	t.eq([f.meta.vault.rows.size(), f.meta.vault.chances], [1, 1], "委托一次，花两次机会")
	t.check(p.find_child("Seek", true, false) == null, "有没挑的：委托收起来")
	s.queue_free()
	W178._cleanup()


static func result_screen(f: GameFlow, root: Window) -> Control:
	var r := RunResult.new()
	r.outcome = &"extracted"
	r.run_id = "r"
	r.exhibit_total = 3800
	r.exhibit_auction = 1900
	r.score = 900
	f.last_absorbed = f.meta.absorb(r)
	var s := ResultScreenScript.new()
	s.flow = f
	s.font = root.get_theme_default_font()
	root.add_child(s)
	s.open({"result": r})
	return s


static func frame_result(t: TestCase, root: Window) -> void:
	t.begin("VAULT-01 · 结算页：两条去路，选了只算一次")
	var f: GameFlow = W178._flow()
	var s := result_screen(f, root)
	var funds := f.meta.funds
	t.check(_key(s, "Path_vault") != null and _key(s, "Path_auction") != null, "两枚键")
	_key(s, "Path_auction").pressed.emit()
	t.eq([f.meta.funds - funds, f.meta.vault.closings.size()], [1900, 0], "拍卖款进营地")
	t.check(s.find_child("ClosingDone", true, false) != null, "换成一句结果")
	s.queue_free()
	W178._cleanup()
