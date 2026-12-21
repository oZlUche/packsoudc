extends RefCounted

const Gap := preload("res://core/run/blueprint_gap.gd")
const B := preload("res://tests/run/test_blueprint.gd")


static func run_matching(t: TestCase) -> void:
	t.begin("Q71 · 同款实物先保留原件与已摆对的件")
	var c := B.Base._content()
	var board := GridInventory.new(Vector2i(4, 4), 1, true)
	B.Bags._put(board, c.items, &"bag_leather", Vector2i.ZERO)
	var salve := B.Bags._put(board, c.items, &"salve", Vector2i.RIGHT)
	var stock := {salve.uid:salve}
	var slots := [{"kind":&"salve","uid":-1,"at":Vector2i.ZERO,"rot":0},
		{"kind":&"salve","uid":-2,"at":Vector2i.RIGHT,"rot":0}]
	var rows := Gap.inspect_slots(slots, stock, board, true)
	t.eq(rows[0].actual, 0, "不抢后位")
	t.eq(rows[1].status, "placed", "同款就位")
	t.eq(Gap.inspect_slots(slots, stock, board, false)[1].status, "missing", "严格原件")
	slots[0].uid = salve.uid
	rows = Gap.inspect_slots(slots, stock, board, true)
	t.eq(rows[0].status, "ready", "原件优先但未就位")
	t.eq(rows[1].actual, 0, "不重复分配")
	t.check(board.get_item(salve.uid) == salve, "不改实物")
