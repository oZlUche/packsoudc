## LINK-01 界面：「接着走？」挑了图才走得了、摆进左边的先送回营、收不起来；结算两张图各一列
extends RefCounted

const L := preload("res://tests/run/test_link_01.gd")
const T180 := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "link_01_ui"


static func frame_choose(t: TestCase, root: Node) -> void:
	t.begin("LINK-01 · 选图屏：没挑图走不了，Esc 收不起来，双击摆上去，接着走换图；结算两张图并排，合计还在最后")
	var game: Node = T180._game(root, PREFIX)
	var f: GameFlow = game.flow
	S.pass_tutorials(f)
	for ch: ChapterDef in f.chapters:
		f.meta.grant_unlock(StringName("main:" + String(ch.id)))
	var rs := f.begin(f.chapter_of(&"free_mode"), null, 5, [] as Array[int], null, [], null, &"small")
	rs.ways_out = true
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	var it := ItemInstance.create(f.items.get_def(&"round_shield"))
	rs.storage.insert(it)
	L._win(f)
	var s := game.overlay() as LinkScreen
	t.not_null(s, "弹出选图屏")
	if s == null:
		return
	t.eq(s._maps.size(), f.link_targets().size(), "能去的图都在")
	t.eq([s._push.disabled, s.push(), s.escape(), f.screen], [true, false, false, GameFlow.Screen.LINK], "没挑图走不了，也收不起来")
	t.check(s._pick_cart(it) == rs.cart.bed, "双击摆上去")
	rs.storage.remove(it.uid)
	rs.cart.bed.try_add(it, true)
	s.choose(f.chapter_of(L.NEXT))
	t.check(not s._push.disabled, "挑了就能走")
	t.check(s.push(), "接着走")
	t.eq([f.run.chapter.id, f.run.link.get("sent", []).size() if f.run.link.has("sent") else f.run.link["first"]["sent"].size()], [L.NEXT, 1], "换了图，送回一件")
	f.pick_spawn(f.run.map.entry_ids[0])
	S.settle(f)
	f.run.fail(&"vitality_depleted")
	f._flush()
	var r := f.result
	var rows := LedgerView.rows_for(r, 0)
	var keys := rows.map(func(x: Dictionary) -> String: return x["key"])
	var sheet := LedgerView.new()
	sheet.setup(r, 0)
	t.eq([keys[0], keys[-1], sheet.max_scroll()], ["map", "total", 0], "列头在最上，合计在最后，一屏放得下")
	sheet.free()
	var visited: Dictionary = rows[keys.find("visited")]
	t.eq(int(visited["values"][0]) + int(visited["first"]["values"][0]), r.visited, "两列加起来是合计")
	t.eq(int(rows[keys.find("carried")]["first"]["values"][0]), 1, "先送回营的写在第一张图那列")
	var one := RunResult.new()
	t.check(not LedgerView.rows_for(one, 0).any(func(x: Dictionary) -> bool: return x["key"] == "map" or x.has("first")), "一张图的结算照旧")
	game.queue_free()
	S.cleanup(PREFIX)
