## MOD-622：店内首访提示只撤这一条、回地图按日晷边界重排。真实游戏屏，自由模式种子 1（起点 2，进攻出装）/ 种子 12（起点 1），真实引擎键盘输入。
## 每个场景同一起点跑原样与隔离副本；鼠标场景（点 ×、成交）要真实帧，只在工具里跑。逐行表、逐帧矩形与截图见工具。
extends RefCounted

const T := preload("res://tools/mod_622_shop_hint_dismiss.gd")
const KEYS := ["esc", "bag", "arrows", "invalid", "idle", "urgent_shown", "normal_shown", "urgent_queued", "normal_queued", "reenter"]


static func test_config(t: TestCase) -> void:
	t.begin("开关 shop.hint_scope：缺省开；关了 / 非布尔只停本项；未知键原样留；存读一致")
	t.eq(Mod622Config.from({}).why(), "", "缺省开")
	t.eq(Mod622Config.from({Mod622Config.KEY: false}).why(), "off", "关")
	t.eq(Mod622Config.from({Mod622Config.KEY: "x"}).why(), "invalid", "非布尔只停本项")
	var c := Mod622Config.from({Mod622Config.KEY: true, "k.v": 1})
	t.eq(int(c.unknown["k.v"]), 1, "未知键留着")
	t.eq(Mod622Run.restore(Mod622Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod622Run.restore({}).why(), "", "没存过 = 缺省")


static func test_classify(t: TestCase) -> void:
	t.begin("有效操作：店里有东西变了；只换焦点不算")
	var a := {"screen": "shop", "focus": "", "table": "1", "wallet": 0}
	t.check(not bool(Mod622Hint.classify(a, a.duplicate())["valid"]), "什么都没变 = 无效")
	var b := a.duplicate()
	b["focus"] = "/x"
	t.check(not bool(Mod622Hint.classify(a, b)["valid"]), "只换焦点 = 无效")
	b["table"] = "2"
	t.check(bool(Mod622Hint.classify(a, b)["valid"]), "秤上变了 = 有效")


static func _input_of(res: Dictionary, label_has: String) -> Dictionary:
	for i: Dictionary in res["inputs"]:
		if String(i["label"]).contains(label_has):
			return i
	return {}


static func _on_map(res: Dictionary, text: String) -> bool:
	for l: Dictionary in res["dial"].get("rows", []):
		if String(l["text"]) == text:
			return true
	return false


static func frame_routes(t: TestCase, root: Window) -> void:
	t.begin("两条路线 × 键盘场景：原样提示跟到地图压住日晷；副本只撤这一条、卷顶让开日晷、告警不漏不重、首访不重发")
	var mk := T.make_game(root)
	var hint := UiText.t("shop.first_visit")
	for route in T.ROUTES:
		for scene in KEYS:
			var st := "%s · %s" % [route, scene]
			var o := T.run_scene(mk, route, scene, false)
			var c := T.run_scene(mk, route, scene, true)
			t.check(bool(o["ok"]) and bool(c["ok"]), "%s 两遍都走到店" % st)
			t.eq(int(c["counts"]["pushed"]), 1, "%s 副本：这一趟只推过一次" % st)
			t.check(bool(c["seen"]), "%s 记号记上" % st)
			t.eq(String(c["dial"]["screen"]), "map", "%s 离店回到地图" % st)
			t.check(bool(c["dial"]["clear"]), "%s 副本：卷顶 %s 在日晷底 %s 下面" % [st, str(c["dial"]["top"]), str(c["dial"]["dial_bottom"])])
			t.check(not bool(o["dial"]["clear"]), "%s 原样：卷顶 78 压在日晷底上面（观察）" % st)
			t.eq(int(c["counts"]["reflow"]), 2 if scene == "reenter" else 1, "%s 副本：每次离店重排一次" % st)
			t.check(not _on_map(c, hint), "%s 副本：地图上没有提示" % st)
			t.check(int(c["counts"]["drop"]) <= 1, "%s 副本：最多撤一次" % st)
			t.eq(int(c["history"].get(hint, 0)), 1, "%s 记录里提示一次" % st)
			var j := _input_of(c, "J")
			if not j.is_empty():
				t.check(not bool(j["valid"]) and String(j["dropped"]) == "", "%s 无效键不撤" % st)
			for k in c["history"]:
				if String(k).begins_with("构造"):
					t.eq(int(c["history"][k]), 1, "%s %s 记录里一次（不重）" % [st, k])
					t.eq(int(o["history"].get(k, 0)), 1, "%s 原样同样一次" % st)
			if scene in ["urgent_shown", "normal_shown"]:
				var posted := "构造告警：猎手逼近" if scene == "urgent_shown" else "构造告示：拾到一枚铜币"
				t.check(_on_map(c, posted), "%s 副本：并发那一句离店后还在（不漏）" % st)
			if scene in ["esc", "bag", "arrows", "invalid"]:
				t.check(_on_map(o, hint), "%s 原样：提示跟到地图（观察）" % st)
				t.eq(String(c["token"]["where"]), "dropped", "%s 副本：本卡撤的" % st)
			if scene == "reenter":
				t.eq(int(c["counts"]["enter"]), 2, "%s 进店两次" % st)
				t.eq(String(c["token"]["where"]), "none", "%s 第二次进店没推（首访不重发）" % st)
			if scene == "idle":
				t.eq(String(c["token"]["where"]), "gone", "%s 干等：到点宿主自己收" % st)
	var bq := T.run_scene(mk, "B", "urgent_queued", true)
	t.eq(String(_input_of(bq, "Escape")["dropped"]), "pending", "B 排队中离店：撤的是排队那一条")
	var bb := T.run_scene(mk, "B", "bag", false)
	t.check((_input_of(bb, "B")["changed"] as Array).has("map_bag"), "B 路线店里按 B：开的是地图底屏的背包（观察）")
