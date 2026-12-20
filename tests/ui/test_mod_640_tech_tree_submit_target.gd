## MOD-640：科技树页签切换前后【交 k】的有效目标。真实游戏屏：主菜单 → 基地 → 科技页；局外存档布置两块背架（加宽 1 级要熟皮革 3、加高 0 级要熟皮革 2）。
## 原样：【交 k】只绑道具与件数，按下时交给那一刻选中的节点；右板每次重画就换一颗新按钮。切树、切回原页选中落回缺省；重开是新面板。
## 副本 Mod640Target 拿画按钮那一刻的凭据核对：树换了 / 选中换了 / 交齐 / 没货 → 拒绝不扣；只交给凭据上那一处。副本在存档拷贝上交，不碰正式存档。
## 测试同步：点击按 pressed（真实点击在工具里）；「人工按旧」= 对留住的旧按钮发 pressed（它已不在屏上）。
extends RefCounted

const T := preload("res://tools/mod_640_tech_tree_submit_target.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关 tech.submit_target_check：缺省开；关了 / 非布尔只停本项；未知键原样留；存读一致")
	t.eq(Mod640Config.from({}).why(), "", "缺省开")
	t.eq(Mod640Config.from({Mod640Config.KEY: false}).why(), "off", "关")
	t.eq(Mod640Config.from({Mod640Config.KEY: "yes"}).why(), "invalid", "非布尔只停本项")
	var c := Mod640Config.from({Mod640Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod640Run.restore(Mod640Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod640Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod640Run.look(Mod640Config.from({Mod640Config.KEY: false}), [{"a": 1}]).get("why", "")), "off", "关了只回原因")
	t.check(not Mod640Run.look(Mod640Config.from({Mod640Config.KEY: 0}), [{"a": 1}]).has("rows"), "非布尔不给明细")
	t.eq((Mod640Run.look(Mod640Config.from({}), [{"a": 1}])["rows"] as Array).size(), 1, "开着给明细")


static func run_target(t: TestCase) -> void:
	t.begin("副本纯判：没凭据拒绝；空凭据不交")
	t.eq(String(Mod640Target.check(null, {}, &"x", &"stat", null)["why"]), Mod640Target.WHY_NO_TICKET, "没凭据")
	t.eq(int(Mod640Target.submit_on(null, null, {}, {"why": Mod640Target.WHY_NO_TICKET})["done"]), 0, "拒绝不交")
	t.eq(Mod640Target.ticket(null, null, &"x", 1), {}, "没存档不出凭据")


static func _row(r: Mod640Run, kind: String, nth: int = 0) -> Dictionary:
	var got := r.rows.filter(func(row: Dictionary) -> bool: return String(row["kind"]) == kind)
	return got[nth] if nth < got.size() else {}


static func _dd(row: Dictionary) -> Array:
	return [int(row["deposit_diff"][String(T.COLS)]), int(row["deposit_diff"][String(T.ROWS)]), int(row["stock_diff"])]


static func _judged(t: TestCase, r: Mod640Run, tag: String) -> void:
	var j := T.judge(r)
	t.check(bool(j["one_place"]), tag + "：每一步最多一处已交变")
	t.check(bool(j["refuse_clean"]), tag + "：没交的步库存不动，交了几件库存就少几件")
	t.check(bool(j["tab_clean"]), tag + "：切树、选中、副本核对本身不投料")
	t.check(bool(j["tracked_same"]), tag + "：追踪项全程没被改")


static func frame_same_item(t: TestCase, root: Window) -> void:
	t.begin("同材料不同需求：加宽留住【交 3】→ 改选加高 → 旧按钮交给加高 2 件；副本按旧凭据拒绝（选中换了）")
	var r := T.run_scene(T.make_game(root), "same_item")
	var hold := r.rows[1] as Dictionary
	t.eq(String(hold["after"]["button"]["text"]).right(1), "3", "留住时右板是【交 3】（加宽还差 3）")
	t.eq(String((r.rows[2] as Dictionary)["after"]["button"]["text"]).right(1), "2", "改选加高后右板换成【交 2】")
	var old := _row(r, "old")
	t.check(not bool(old["old_in_tree"]), "旧按钮已不在屏上（玩家点不到）")
	t.eq(_dd(old), [0, 2, -2], "人工按旧：加宽 0、加高 +2、库存 −2（交给按下那一刻选中的，按需要封顶）")
	var cp: Dictionary = _row(r, "copy")["copy"]
	t.eq(String(cp["verdict"]["why"]), Mod640Target.WHY_SELECTION, "副本：选中换了，拒绝")
	t.eq(String(cp["verdict"]["host_target"]), String(T.ROWS), "副本记下宿主会交给加高")
	t.eq([int(cp["result"]["done"]), int(cp["result"]["copy_stock"])], [0, 5], "副本拒绝不扣（拷贝库存 5）")
	t.eq(TechService.deposited(r.meta, T.COLS, T.LEATHER), 0, "副本没碰正式存档：加宽仍 0")
	_judged(t, r, "same_item")
	r.close()


static func frame_same_item_now(t: TestCase, root: Window) -> void:
	t.begin("改选后按此刻右板那颗：交给加高 2 件；与旧按钮同一结果，但这是玩家看得见的那颗")
	var r := T.run_scene(T.make_game(root), "same_item_now")
	var now := _row(r, "now")
	t.eq(_dd(now), [0, 2, -2], "加高 +2、库存 −2")
	t.check((now["after"]["button"] as Dictionary).is_empty(), "交齐后右板没有【交 k】")
	t.eq(int(now["changed"]), 2, "逐件交：存档发了 2 次 changed")
	_judged(t, r, "same_item_now")
	r.close()


static func frame_tree_switch(t: TestCase, root: Window) -> void:
	t.begin("切树：换到机制成长本身不投料；旧按钮交 0 不扣（机制树不收材料）；副本拒绝（树换了）")
	var r := T.run_scene(T.make_game(root), "tree_switch")
	var tab := r.rows[2] as Dictionary
	t.eq(String(tab["after"]["tree"]), String(T.MECH), "页签到了机制成长")
	t.check(String(tab["after"]["selected"]) != String(T.COLS), "选中落到机制树的缺省节点")
	t.eq(_dd(tab), [0, 0, 0], "切树本身：两边已交、库存都不动")
	t.check((tab["after"]["button"] as Dictionary).is_empty(), "机制树右板没有【交 k】")
	t.eq(String(_row(r, "copy")["copy"]["verdict"]["why"]), Mod640Target.WHY_TREE, "副本：树换了")
	var old := _row(r, "old")
	t.eq(_dd(old), [0, 0, 0], "人工按旧：交 0，库存不动（拒绝不扣）")
	_judged(t, r, "tree_switch")
	r.close()


static func frame_back_tab(t: TestCase, root: Window) -> void:
	t.begin("切回原页：选中落回缺省（加高），不是先前选的加宽；旧按钮交给加高；再选加宽按此刻那颗交给加宽")
	var r := T.run_scene(T.make_game(root), "back_tab")
	var back := r.rows[3] as Dictionary
	t.eq(String(back["after"]["tree"]), "stat", "回到属性成长")
	t.eq(String(back["after"]["selected"]), String(T.ROWS), "选中 = 缺省节点加高，不是加宽")
	t.eq(String(_row(r, "copy")["copy"]["verdict"]["why"]), Mod640Target.WHY_SELECTION, "副本：选中换了")
	t.eq(_dd(_row(r, "old")), [0, 2, -2], "人工按旧：交给加高 2 件")
	t.eq(_dd(_row(r, "now")), [3, 0, -3], "再选加宽按此刻【交 3】：加宽 +3")
	_judged(t, r, "back_tab")
	r.close()


static func frame_missing(t: TestCase, root: Window) -> void:
	t.begin("缺料：仓库 1 件、加宽要 3 → 【交 1】；按下交 1；旧按钮再按交 0 不扣；副本 no_stock")
	var r := T.run_scene(T.make_game(root), "missing")
	t.eq(String((r.rows[1] as Dictionary)["after"]["button"]["text"]).right(1), "1", "右板【交 1】（按库存封顶）")
	t.eq(_dd(_row(r, "now")), [1, 0, -1], "交 1 件给加宽")
	t.eq(String(_row(r, "copy")["copy"]["verdict"]["why"]), Mod640Target.WHY_STOCK, "副本：没货")
	t.eq(_dd(_row(r, "old")), [0, 0, 0], "人工按旧：交 0，不扣")
	_judged(t, r, "missing")
	r.close()


static func frame_last_one(t: TestCase, root: Window) -> void:
	t.begin("最后一件：加高已交 1、仓库 1 件 → 交齐、按钮消失；旧按钮交 0 不扣；副本 need_met")
	var r := T.run_scene(T.make_game(root), "last_one")
	var now := _row(r, "now")
	t.eq(_dd(now), [0, 1, -1], "交齐加高")
	t.eq(int(now["after"]["deposits"][String(T.ROWS)]), 2, "加高 2 / 2")
	t.check((now["after"]["button"] as Dictionary).is_empty(), "交齐后没有【交 k】")
	t.eq(String(_row(r, "copy")["copy"]["verdict"]["why"]), Mod640Target.WHY_DONE, "副本：已交齐")
	t.eq(_dd(_row(r, "old")), [0, 0, 0], "人工按旧：交 0，不扣")
	_judged(t, r, "last_one")
	r.close()


static func frame_last_one_moved(t: TestCase, root: Window) -> void:
	t.begin("最后一件给了别处：留住加宽【交 1】→ 改选加高交掉 → 旧按钮交 0；副本 selection_moved")
	var r := T.run_scene(T.make_game(root), "last_one_moved")
	t.eq(_dd(_row(r, "now")), [0, 1, -1], "那一件交给了加高")
	t.eq(String(_row(r, "copy")["copy"]["verdict"]["why"]), Mod640Target.WHY_SELECTION, "副本：选中换了")
	t.eq(_dd(_row(r, "old")), [0, 0, 0], "人工按旧：没货也没需要，交 0 不扣")
	_judged(t, r, "last_one_moved")
	r.close()


static func frame_reopen(t: TestCase, root: Window) -> void:
	t.begin("重开：追踪加宽不变；新面板选中落回缺省；副本拒绝；新面板选加高按此刻那颗交给加高")
	var r := T.run_scene(T.make_game(root), "reopen")
	var re := r.rows[2] as Dictionary
	t.eq(re["ret"], true, "重开拿到新科技面板")
	t.eq(String(re["after"]["selected"]), String(T.ROWS), "新面板选中 = 缺省加高")
	t.eq(_dd(re), [0, 0, 0], "重开本身不投料")
	t.eq(String(_row(r, "copy")["copy"]["verdict"]["why"]), Mod640Target.WHY_SELECTION, "副本：选中换了")
	t.eq(_dd(_row(r, "now")), [0, 2, -2], "新面板按此刻【交 2】：加高 +2")
	t.eq(String(r.meta.tracked_tech), String(T.COLS), "追踪仍是加宽")
	_judged(t, r, "reopen")
	r.close()
