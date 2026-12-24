## P07-L2-20 A2 the try-out practice ([P07MarcusHonorPreviewPractice]) without a window: every route's every step
## shows what the card wants (trial spot, free bag cells, stage, new / kept / lost by instance) and refuses exactly
## where the route means to; a refused try keeps the trial on the current spot even right after a legal one; undo goes
## back one act, reset and reopen go back to the sample as opened; a win preview never changes the practice points;
## every key and reason has Chinese and English; a second walk gives the same snapshots; the sample board itself never
## moves; nothing touches the random stream, the uid counter or user://.
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")
const PR := preload("res://core/run/faith/p07_marcus_honor_preview_practice.gd")


static func run_routes(t: TestCase) -> void:
	t.begin("P07-L2-20 A2 · 七条路线逐步：试摆位置、空格、阶位、按实例的新增 / 保留 / 失去与卡面一致；拒绝只出现在该拒的那一步")
	t.eq(PR.ROUTE_ORDER.size(), 7, "七条路线")
	for id in PR.ROUTE_ORDER:
		var p := PR.open(id)
		t.eq(p.misses(0), [], "%s：打开时" % id)
		var i := 0
		while p.next_id() != "":
			var nid := p.next_id()
			var r := p.step_next()
			i += 1
			var want := String((PR.REFUSE.get(id, {}) as Dictionary).get(i - 1, ""))
			t.eq([String(r["why"]) if not bool(r["ok"]) else "", p.misses(i)], [want, []], "%s 第 %d 步 %s" % [id, i, nid])
		t.eq(i, (PR.ROUTES[id]["acts"] as Array).size(), "%s：走完" % id)
		t.eq(str(PR.walk(id)), str(PR.walk(id)), "%s：重放逐步相同" % id)


static func run_refusal_keeps_current(t: TestCase) -> void:
	t.begin("P07-L2-20 A2 · 先合法试摆再点非法格：试摆列回到当前，不沿用上次；撤销回到合法那次；样例盘本身不动")
	var p := PR.open("corners")
	p.do("try:0,2")
	t.eq(p.trial_at, Vector2i(0, 2), "合法：试摆到左边")
	for c in [Vector2i(2, 2), Vector2i(8, 2), Vector2i(-1, 5), Vector2i(3, 2)]:
		p.do("try:%d,%d" % [c.x, c.y])
		var r := p.compare_now()
		t.eq([p.trial_at, r["after"] == r["before"], p.refused.get("at")], [P.HERE, true, c], "(%d,%d) 被拒：试摆列等于当前列" % [c.x, c.y])
		p.do("undo")
		t.eq(p.trial_at, Vector2i(0, 2), "(%d,%d)：撤销回到左边" % [c.x, c.y])
	t.eq([p.board().get_item(S.PIN_UID).origin, P.free_cells(p.board()).size()], [S.PIN_AT, 5], "样例盘上的军功牌没挪、空格没变")


static func run_keys(t: TestCase) -> void:
	t.begin("P07-L2-20 A2 · 按键：下一步总在最前；空闲键在不会改变什么时灰掉并给原因；胜场预览不改演练点数；中英文齐全")
	var p := PR.open("thresholds")
	var rows := p.buttons("zh")
	t.eq(rows[0]["id"], "win:battle", "下一步在最前")
	var by := {}
	for r in rows:
		by[r["id"]] = r["why"]
	t.eq([by["undo"], by["pts:0"], by["reset"]], [PR.WHY_NO_UNDO, "", ""], "没有可撤销；演练点数 0 可按")
	p.step_next()
	t.eq([p.points, p.trial_points], [2, 3], "预览胜一场普通：演练点数仍是 2，试摆读 3")
	var again := p.check("win:battle")
	t.eq([again["ok"], again["why"]], [false, P.WHY_SAME], "同一种胜场再按：没有变化")
	t.eq(p.check("pts:-1")["why"], P.WHY_BAD_POINTS, "负点数")
	t.eq(p.check("jump")["why"], PR.WHY_BAD, "不认识的步骤")
	for id in PR.ROUTE_ORDER:
		var q := PR.open(id)
		while true:
			for lang in ["zh", "en"]:
				for r in q.buttons(lang):
					t.check(String(r["label"]) != String(r["id"]) and String(r["label"]) != "", "%s %s：%s 有名字" % [id, lang, r["id"]])
					if String(r["why"]) != "":
						t.check(PR.why_text(String(r["why"]), lang) != String(r["why"]), "%s %s：%s 的原因有文字" % [id, lang, r["why"]])
			if q.next_id() == "":
				break
			q.step_next()
	for k in PR.TEXT["zh"]:
		t.check(PR.TEXT["en"].has(k), "英文有 %s" % k)


static func _user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(_user_files(dir.path_join(sub)))
	return out


static func run_clean(t: TestCase) -> void:
	t.begin("P07-L2-20 A2 · 演练不取全局随机、不动物品编号、不写 user://")
	S.items_db()
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261221)
	var want := randi()
	seed(20261221)
	for id in PR.ROUTE_ORDER:
		PR.walk(id)
	t.eq([randi() == want, ItemInstance._next_uid == uid0, _user_files() == files], [true, true, true], "随机流、编号、user:// 都没动")
