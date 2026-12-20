## MOD-630：开局质变转多批升级时选牌窗两层标题（外层标题条 / 面板那一行）。
## 真实开局 = 开局质变窗按收起、自然走路攒经验、窗自己再弹；等级、初种「待选」是【直接置位】，单列。副本 = 每批按当前批刷新外层。
extends RefCounted

const C := preload("res://core/run/mod_630/mod630_caption.gd")
const P := preload("res://tools/mod_630_caption_probe.gd")
const SEEDS := 8


## 真实开局：找一个种子，开局质变收起后走路，窗在 2 级自己弹出
static func real_sample(root: Window) -> Dictionary:
	for s in range(1, SEEDS + 1):
		var got := P.open(root)
		var map = P.depart(got[0], got[1], s)
		if map == null or map._level_pick == null:
			P.close(got[0])
			continue
		var path := P.walk_until_reopen(got[0], got[1], map)
		var ok: bool = map._level_pick != null and C.kind_of(LevelModule.of(got[1].run).current_pick()) == "opening_qual"
		P.close(got[0])
		if ok:
			return {"seed": s, "path": path}
	return {}


static func replay_real(root: Window, sample: Dictionary, copy: bool) -> Dictionary:
	var got := P.open(root)
	var map = P.depart(got[0], got[1], int(sample["seed"]))
	map.close_level_pick()
	for to in sample["path"]:
		map.step(int(to))
		P.back_to_map(got[0], got[1], map)
	var sync: P.CaptionSync = null
	if copy:
		sync = P.CaptionSync.new()
		sync.map = map
	var rows := P.drain(map, sync)
	var lv := LevelModule.of(got[1].run)
	var out := {"rows": rows, "picks_done": lv.picks_done, "qual_done": lv.qual_done, "taken": lv.taken.duplicate(), "writes": sync.writes if sync != null else 0}
	if sync != null:
		sync.free()
	P.close(got[0])
	return out


static func frame_real_open(t: TestCase, root: Window) -> void:
	t.begin("MOD-630 真实开局：开局质变收起、走路升到 2 级再弹窗，逐批两层标题（宿主 vs 副本）")
	var s := real_sample(root)
	t.check(not s.is_empty(), "前 %d 个种子里找到「开局质变收起 → 自然升级 → 再弹」的样例（%s）" % [SEEDS, str(s)])
	if s.is_empty():
		return
	var host := replay_real(root, s, false)
	var copy := replay_real(root, s, true)
	var hr: Array = host["rows"]
	var cr: Array = copy["rows"]
	t.check(hr.size() >= 2, "宿主：再弹的窗至少两批（%d）" % hr.size())
	if hr.size() < 2:
		return
	var h0: Dictionary = hr[0]
	t.check(h0["kind"] == "opening_qual" and int(h0["level_now"]) >= 2, "第 1 批是开局质变、此刻已 %d 级" % int(h0["level_now"]))
	t.check(h0["outer"] == UiText.t("level.title") % int(h0["level_now"]), "宿主外层写「%s」（按开窗时等级）" % h0["outer"])
	t.check(not bool(h0["judge"]["outer_ok"]), "宿主第 1 批：外层级别 不等于 本批（开局那次）")
	t.check(bool(h0["inner_shown"]) and h0["inner"] == UiText.t("level.qual_opening"), "宿主面板那行写「%s」" % h0["inner"])
	var hl: Dictionary = hr[hr.size() - 1]
	t.check(hl["outer"] == h0["outer"], "宿主：换批外层不刷新（最后一批仍是「%s」）" % hl["outer"])
	t.check(hr.size() == cr.size(), "副本批数一样（%d / %d）" % [hr.size(), cr.size()])
	for i in mini(hr.size(), cr.size()):
		var a: Dictionary = hr[i]
		var b: Dictionary = cr[i]
		t.check(a["offer"] == b["offer"] and a["kind"] == b["kind"], "第 %d 批：副本抽牌与类型同宿主（%s）" % [i + 1, str(a["offer"])])
		t.check(bool(b["judge"]["outer_ok"]) and bool(b["judge"]["level_shown"]) and not bool(b["judge"]["dup"]), "第 %d 批副本：外层「%s」对得上、写了级别、不重复" % [i + 1, b["outer"]])
	t.check(host["picks_done"] == copy["picks_done"] and host["qual_done"] == copy["qual_done"] and host["taken"] == copy["taken"], "副本 picked 次数与拿到的牌同宿主（普通 %d，质变 %d）" % [int(host["picks_done"]), int(host["qual_done"])])
	t.check(int(copy["writes"]) >= 1, "副本确实改写过外层（%d 次）" % int(copy["writes"]))


## 【直接置位】场景：[param plan] = opening_then_3 / picked_then_3 / single_2
static func set_case(root: Window, plan: String, copy: bool, reopen_after: int = -1) -> Dictionary:
	var got := P.open(root)
	var flow: GameFlow = got[1]
	var map = P.depart(got[0], flow, 1)
	var lv := LevelModule.of(flow.run)
	if plan == "opening_then_3":
		map.close_level_pick()
		P.set_level(lv, 3)
	else:
		map._level_pick_panel.choose(0)
		P.set_level(lv, 3 if plan == "picked_then_3" else 2)
	if map._level_pick == null:
		map.show_level_pick()
	var sync: P.CaptionSync = null
	if copy:
		sync = P.CaptionSync.new()
		sync.map = map
	var rows := []
	var reopened := {}
	if reopen_after >= 0:
		rows.append_array(P.drain(map, sync, 0, reopen_after))
		map.close_level_pick()
		map.show_level_pick()
		var r := P.look(map)
		reopened = {"outer": r["outer"], "inner": r["inner"], "inner_shown": r["inner_shown"], "kind": r["kind"], "batch_level": r["batch_level"]}
		if sync != null:
			sync.sync()
			reopened["outer_synced"] = P.look(map)["outer"]
	rows.append_array(P.drain(map, sync))
	var out := {"rows": rows, "reopened": reopened, "picks_done": lv.picks_done, "qual_done": lv.qual_done}
	if sync != null:
		sync.free()
	P.close(got[0])
	return out


static func frame_set_cases(t: TestCase, root: Window) -> void:
	t.begin("MOD-630【直接置位】开局质变收起后直接 3 级 / 开局选完再到 3 级 / 单批 2 级：宿主 vs 副本")
	var a := set_case(root, "opening_then_3", false)
	var ar: Array = a["rows"]
	t.check(ar.size() == 3, "opening_then_3 宿主三批（%d）" % ar.size())
	if ar.size() == 3:
		t.check(ar[0]["kind"] == "opening_qual" and ar[1]["kind"] == "normal" and ar[2]["kind"] == "normal", "批次：开局质变 → 第 2 级普通 → 第 3 级普通")
		t.check(ar[0]["outer"] == UiText.t("level.title") % 3 and ar[2]["outer"] == ar[0]["outer"], "宿主外层三批都是「%s」" % ar[0]["outer"])
		t.check(not bool(ar[1]["judge"]["outer_ok"]) and bool(ar[1]["inner_shown"]), "第 2 批（第 2 级）：外层写 3、面板写「%s」—— 两处级别打架" % ar[1]["inner"])
		t.check(bool(ar[2]["judge"]["outer_ok"]) and not bool(ar[2]["inner_shown"]), "第 3 批（第 3 级、只欠一张）：面板藏、外层对")
	var ac := set_case(root, "opening_then_3", true)
	for i in (ac["rows"] as Array).size():
		var r: Dictionary = ac["rows"][i]
		t.check(bool(r["judge"]["outer_ok"]) and not bool(r["judge"]["dup"]) and bool(r["judge"]["level_shown"]), "副本 opening_then_3 第 %d 批：外层「%s」，面板%s" % [i + 1, r["outer"], r["inner"] if r["inner_shown"] else "藏"])
	t.check(a["picks_done"] == ac["picks_done"] and a["qual_done"] == ac["qual_done"], "副本 picked 次数同宿主")
	for i in mini(ar.size(), (ac["rows"] as Array).size()):
		t.check(ar[i]["offer"] == ac["rows"][i]["offer"], "第 %d 批抽牌序列同宿主" % (i + 1))
	var b := set_case(root, "picked_then_3", false)
	var br: Array = b["rows"]
	t.check(br.size() == 2 and not bool(br[0]["judge"]["outer_ok"]) and bool(br[1]["judge"]["outer_ok"]), "picked_then_3 宿主：第 2 级那批外层写 3（%s）" % (str(br.map(func(x): return x["outer"])) ))
	var bc := set_case(root, "picked_then_3", true)
	t.check((bc["rows"] as Array).all(func(x): return bool(x["judge"]["outer_ok"]) and not bool(x["judge"]["dup"])), "picked_then_3 副本逐批对上")
	var c := set_case(root, "single_2", false)
	var cr: Array = c["rows"]
	t.check(cr.size() == 1 and bool(cr[0]["judge"]["outer_ok"]) and not bool(cr[0]["inner_shown"]) and not bool(cr[0]["judge"]["dup"]), "单批 2 级宿主：外层写级别、面板藏，不重复")
	var cc := set_case(root, "single_2", true)
	t.check((cc["rows"] as Array).size() == 1 and cc["rows"][0]["outer"] == cr[0]["outer"] and cc["rows"][0]["inner_shown"] == false, "单批副本与宿主一致（没写多余的）")


static func frame_reopen(t: TestCase, root: Window) -> void:
	t.begin("MOD-630 关窗重开：opening_then_3 选完第 1 批后收起再开（【直接置位】等级）")
	var h := set_case(root, "opening_then_3", false, 1)
	var hr: Dictionary = h["reopened"]
	t.check(hr["kind"] == "normal" and int(hr["batch_level"]) == 2, "重开第一批是第 2 级普通")
	t.check(hr["outer"] == UiText.t("level.title") % 3, "宿主重开：外层按重开时等级「%s」（不残留旧窗，也不按本批）" % hr["outer"])
	var c := set_case(root, "opening_then_3", true, 1)
	var cre: Dictionary = c["reopened"]
	t.check(cre["outer"] == hr["outer"] and cre["outer_synced"] == UiText.t("level.title") % 2, "副本重开：新窗先是宿主文字，同步一次后「%s」" % cre.get("outer_synced", ""))
	t.check(h["picks_done"] == c["picks_done"] and h["qual_done"] == c["qual_done"], "重开前后 picked 次数宿主与副本一样")


static func frame_seed(t: TestCase, root: Window) -> void:
	t.begin("MOD-630 初种：开局拿【初种】，【直接置位】长到待选 + 2 级，继续培育 / 采摘后回到普通批")
	for keep in [true, false]:
		var got := P.open(root)
		var flow: GameFlow = got[1]
		var map = null
		var lv: LevelModule = null
		var found := -1
		for s in range(1, 13):
			map = P.depart(got[0], flow, s)
			lv = LevelModule.of(flow.run)
			if map != null and map._level_pick != null and lv.offer_ids.has(NatureCyclePerk.SEED):
				found = s
				break
		t.check(found > 0, "%s：找到开局质变有【初种】的种子（%d）" % ["继续培育" if keep else "采摘", found])
		if found < 0:
			P.close(got[0])
			continue
		map._level_pick_panel.choose(lv.offer_ids.find(NatureCyclePerk.SEED))
		P.make_seed_due(lv)
		P.set_level(lv, 2)
		if map._level_pick == null:
			map.show_level_pick()
		var r0 := P.look(map)
		t.check(r0["kind"] == "seed" and bool(r0["inner_shown"]), "第 1 批是初种待选，面板写「%s」，外层「%s」" % [r0["inner"], r0["outer"]])
		var want := NatureCyclePerk.SEED_KEEP if keep else NatureCyclePerk.SEED_PICK
		var at := lv.offer_ids.find(want)
		t.check(at >= 0, "初种那批摆着 %s（%s）" % [want, str(lv.offer_ids)])
		map._level_pick_panel.choose(maxi(at, 0))
		var gift := map.get("_gift_popup") as Control
		var gift_title := ""
		if gift != null and is_instance_valid(gift):
			var gf := gift.find_children("*", "OverlayFrame", true, false)
			gift_title = (gf[0] as OverlayFrame).title_label.text if not gf.is_empty() else ""
		var r1 := P.look(map)
		t.check(r1["open"] and r1["kind"] == "normal" and int(r1["batch_level"]) == 2, "回到第 2 级普通批（%s）" % r1["kind"])
		t.check(r1["outer"] == UiText.t("level.title") % 2, "外层「%s」" % r1["outer"])
		if not keep:
			t.check(gift_title == "" or gift_title == UiText.t("card_gift.title"), "采摘的礼物弹窗标题自己的「%s」，不串用选牌窗" % gift_title)
			t.check(r1["outer"] != gift_title, "选牌窗外层没被礼物弹窗标题覆盖")
		P.close(got[0])


static func run_core(t: TestCase) -> void:
	t.begin("MOD-630 核心：批次类型、文案键、宿主 / 副本外层与面板显隐、开关")
	t.check(C.kind_of({"level": 1, "qual": true}) == "opening_qual" and C.kind_of({"level": 6, "qual": true}) == "qual", "开局质变与第 6 级质变分开")
	t.check(C.kind_of({"level": 3, "qual": false, "seed": true}) == "seed" and C.kind_of({"level": 3, "seed": true, "earth_select": true}) == "earth", "初种 / 甄选")
	t.check(C.kind_of({"level": 2, "qual": false, "convert": true}) == "convert" and C.kind_of({}) == "", "改信 / 空")
	t.check(C.inner_key({"level": 2, "qual": false}) == "level.pick_of" and C.inner_key({"level": 1, "qual": true}) == "level.qual_opening", "文案键照抄宿主")
	t.check(not C.inner_shown_host({"level": 2, "qual": false}, 1) and C.inner_shown_host({"level": 2, "qual": false}, 2), "宿主：普通牌只欠一张才藏")
	t.check(not C.inner_shown_copy({"level": 2, "qual": false}, 3) and C.inner_shown_copy({"level": 1, "qual": true}, 1), "副本：普通牌一律交给外层")
	t.check(C.outer_host(3)["arg"] == 3 and C.outer_host(1)["key"] == "level.title_opening", "宿主外层按开窗等级")
	t.check(C.outer_copy({"level": 2, "qual": false})["arg"] == 2 and C.outer_copy({"level": 1, "qual": true})["key"] == "level.title_opening", "副本外层按本批")
	var j := C.judge({"level": 2, "qual": false}, {"key": "level.title", "arg": 3}, true)
	t.check(not bool(j["outer_ok"]) and bool(j["level_shown"]) and not bool(j["dup"]), "判定：外层 3 / 本批 2 / 面板写了")
	t.check(C.on({}) and not C.on({"ui.pick_caption_sync": false}), "开关默认开，写 false 才关")
