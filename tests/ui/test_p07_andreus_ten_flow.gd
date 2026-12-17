## P07-L1-18 A1 正式流程（Godot 4.7.1，安德烈乌斯，种子 38，出生点 7，候选开关开，我方生命上限 10000 只保证打得赢；
## 十牌用构造的无信记录直接持有）：站到目标旁边，地图底部「探头」→ 选「付 2」先看代价 → 确认：倒计时少 2、洞察 2 →
## 走进目标：战前屏侦察一行「洞察 2/5 · 敌方首击晚 0.8 秒」、「趁乱脱身」灰（还没偷到）→ 偷取 → 拿走 → 回原页：
## 「趁乱脱身 N%」可按，按下按掷骰结果留点或开战。另：开关关着没有探头块、没有趁乱脱身（中英）。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const Flow := preload("res://tests/ui/test_p07_encounter_actions_flow.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")

const CARDS := ["01P4", "01S3", "01S5"]


## 出发、持牌、挪到 T 旁边的 A；返回 [游戏, X, A, T]（找不到 = []）
static func _beside(root: Window, on: bool) -> Array:
	var g := Flow._start(root, on)
	if g == null:
		return []
	var flow: GameFlow = g.flow
	TT._hold(flow.run, CARDS)
	var tri := TT._triple(flow.run)
	if tri.is_empty():
		R._free(g)
		return []
	TT._put_at(flow, tri[1])
	g.base().refresh()
	return [g, tri[0], tri[1], tri[2]]


## QA-Action-Ledger probe-focus r2：遮罩弹窗（选牌等）开着时探头块的档和「确认」按了不算（真机里遮罩本来就挡着鼠标）。
## 出发、传送攒下的选牌先选掉，持回十牌，收起选牌窗，再按探头块
static func _no_pick(g: Node) -> void:
	var run: RunState = g.flow.run
	var lv := LevelModule.of(run)
	var guard := 0
	while lv != null and lv.pending() > 0 and guard < 12 and lv.pick(0) != &"":
		guard += 1
	TT._hold(run, CARDS)
	var map = g.base()
	if map != null and map.has_method("_drop_level_pick"):
		map._drop_level_pick()
		map.refresh()


static func frame_probe(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-18 A1 · 地图「探头」：选点数先看代价，确认才付；倒计时少付的点数、洞察等量；付过只写「已探」（中英）")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		var got := _beside(root, true)
		t.check(not got.is_empty(), "%s：出发、站到目标旁边" % lang)
		if got.is_empty():
			continue
		UiText.lang = lang
		var g: Node = got[0]
		var flow: GameFlow = g.flow
		var run := flow.run
		var tgt: MapNode = got[3]
		_no_pick(g)
		var map = g.base()
		map.refresh()
		var box: P07AndreusTenProbe = map.probe_box()
		t.not_null(box, "%s：底部有探头块" % lang)
		if box == null:
			R._free(g)
			continue
		var row := box.row_of(tgt.id)
		t.check(not row.is_empty(), "%s：目标 %d 一行" % [lang, tgt.id])
		if row.is_empty():
			R._free(g)
			continue
		var head := box.find_child("Probe_%d" % tgt.id, true, false).find_child("Head", true, false) as Label
		t.eq(head.text, ("探头 · 洞察 0/5" if lang == "zh" else "Peek · Insight 0/5"), "%s：标题写洞察" % lang)
		var keys: Array = row["keys"]
		t.eq([keys.size(), (row["ok"] as Button).disabled], [3, true], "%s：付 1／2／3，确认先灰" % lang)
		var cd := CountdownModule.of(run)
		var left0 := cd.left() if cd != null and cd.has_countdown() else -1
		var clock0 := run.travel.clock.total
		var uid0 := ItemInstance._next_uid     # QA-Enemy-Preview-UID ten-first：切档预演不占正式物品编号
		(keys[0] as Button).pressed.emit()
		(keys[2] as Button).pressed.emit()
		(keys[1] as Button).pressed.emit()
		t.eq(ItemInstance._next_uid, uid0, "%s：选 1、3、2 预演首击，正式下一号不变" % lang)
		var cost := row["line"] as Label
		var want := ("倒计时 %d → %d · 洞察 0 → 2" if lang == "zh" else "Countdown %d → %d · Insight 0 → 2") % [left0, left0 - 2] \
			if left0 >= 0 else ("洞察 0 → 2" if lang == "zh" else "Insight 0 → 2")
		var first := P07AndreusTen.foe_first(run, tgt)
		if first >= 0:
			want += (" · 敌方首击 %s → %s 秒" if lang == "zh" else " · Foe's first strike %s → %s s") % [P07AndreusTen._secs(first),
				P07AndreusTen._secs(first + StatMath.from_float(0.8))]
		t.eq([cost.visible, cost.text, (row["ok"] as Button).disabled, run.travel.clock.total], [true, want, false, clock0],
			"%s：选「付 2」只给看代价，没扣" % lang)
		(row["ok"] as Button).pressed.emit()
		t.eq([run.travel.clock.total - clock0, P07AndreusTen.insight(run, tgt), P07AndreusTen.probe_paid(run, tgt)], [2, 2, 2],
			"%s：确认：走了 2 步的时间，洞察 2" % lang)
		map.refresh()
		box = map.probe_box()
		var done := box.find_child("Done", true, false) as Label if box != null else null
		t.eq(done.text if done != null else "", ("已探 2" if lang == "zh" else "Peeked 2"), "%s：付过只写「已探 2」，不能补买" % lang)
		R._free(g)
	UiText.lang = was


static func frame_page(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-18 A1 · 战前屏：侦察一行写洞察与首击推迟；「趁乱脱身」没偷到灰着，偷到拿走回原页可按，按下留点或开战")
	var was := UiText.lang
	var got := _beside(root, true)
	t.check(not got.is_empty(), "出发、站到目标旁边")
	if got.is_empty():
		return
	UiText.lang = "zh"
	var g: Node = got[0]
	var flow: GameFlow = g.flow
	var run := flow.run
	var tgt: MapNode = got[3]
	t.eq(flow.ten_probe(tgt.id, 2), "", "先探 2")
	t.check(Support.walk_to(flow, tgt.id, GameFlow.Screen.PREBATTLE), "走进目标 %d" % tgt.id)
	var pre = g.overlay()
	var note: P07AndreusTenNote = pre.ten_note() if pre != null else null
	var first := P07AndreusTen.foe_first(run, tgt)
	t.check(first >= 0, "预演：敌人有定时攻击（首击 %s 秒）" % P07AndreusTen._secs(first))
	t.eq(note.lines() if note != null else [], ["闪避 5%（1 层 5%）", "洞察 2/5 · 敌方首击 %s → %s 秒" % [P07AndreusTen._secs(first),
		P07AndreusTen._secs(first + StatMath.from_float(0.8))]], "侦察一行：闪避、洞察与首击预演")
	var key: Button = pre.chaos_button() if pre != null else null
	t.not_null(key, "有「趁乱脱身」")
	if key == null:
		R._free(g)
		UiText.lang = was
		return
	t.eq([key.disabled, key.text, key.tooltip_text], [true, "趁乱脱身", T.text(T.X_NONE, "zh")], "还没偷到：灰、不写概率，悬停说为什么")
	var res: Dictionary = pre.steal_try()
	t.check(bool(res.get("ok", false)) and bool(res.get("hit", false)), "偷中")
	var pick: P07TheftSettlementPick = pre.steal_pick()
	if pick == null or pick.tiles().is_empty():
		t.check(false, "弹「拿走哪一件」")
		R._free(g)
		UiText.lang = was
		return
	pick.tiles()[0].pressed.emit()
	flow.take_all_loot()
	t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "收进背包：回同一个敌人的战前屏")
	pre = g.overlay()
	key = pre.chaos_button() if pre != null else null
	var v := flow.chaos_view()
	t.eq([key.disabled if key != null else true, key.text if key != null else ""], [false, "趁乱脱身 %d%%" % int(v["pct"])], "可按：写着概率")
	t.eq(key.tooltip_text, "本次偷得 %d 格 · 负重 %d/%d" % [int(v["cells"]), int(v["weight"]), int(v["capacity"])], "悬停：格数、负重")
	var left := P07EncounterActions.chances(run)
	var r: Dictionary = pre.chaos_try()
	t.eq([bool(r["ok"]), P07EncounterActions.chances(run)], [true, left], "按下：判定一次，不耗随机应变")
	if String(r["go"]) == T.GO_STAY:
		t.eq([flow.screen, P07EncounterActions.stay_node(run) == tgt], [GameFlow.Screen.MAP, true], "成功：回地图，留在点上")
	else:
		t.check(flow.screen != GameFlow.Screen.PREBATTLE, "失败：立刻开战")
	R._free(g)
	UiText.lang = was


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-18 A1 · 开关关着：同样持牌，没有探头块，战前屏没有侦察一行和「趁乱脱身」")
	var got := _beside(root, false)
	t.check(not got.is_empty(), "出发、站到目标旁边")
	if got.is_empty():
		return
	var g: Node = got[0]
	var flow: GameFlow = g.flow
	var tgt: MapNode = got[3]
	t.is_null(g.base().probe_box(), "没有探头块")
	t.check(Support.walk_to(flow, tgt.id, GameFlow.Screen.PREBATTLE), "走进目标")
	var pre = g.overlay()
	t.eq([pre.ten_note() if pre != null else null, pre.chaos_button() if pre != null else null], [null, null], "没有侦察一行、没有趁乱脱身")
	R._free(g)


static func frame_feint(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-18 A2 · 战前屏「假退迎战」：持牌才有；侦察一行写「闪避」；按下收掉偷袭旗、不耗随机应变、直接开战，假退的旗用掉")
	var was := UiText.lang
	var got := _beside(root, true)
	t.check(not got.is_empty(), "出发、站到目标旁边")
	if got.is_empty():
		return
	UiText.lang = "zh"
	var g: Node = got[0]
	var flow: GameFlow = g.flow
	var run := flow.run
	TT._hold(run, ["01S4"])
	var tgt: MapNode = got[3]
	t.check(Support.walk_to(flow, tgt.id, GameFlow.Screen.PREBATTLE), "走进目标")
	var pre = g.overlay()
	var key: Button = pre.feint_button() if pre != null else null
	t.eq([key.text if key != null else "", key.disabled if key != null else true], ["假退迎战", false], "有「假退迎战」")
	var note: P07AndreusTenNote = pre.ten_note() if pre != null else null
	t.eq(note.lines()[0] if note != null else "", "闪避 5%（1 层 5%）", "侦察一行先写闪避")
	run.skills.armed.append(String(P07EncounterActions.AMBUSH))
	var left := P07EncounterActions.chances(run)
	t.check(pre.feint_try(), "按下：开战")
	t.eq([run.skills.armed.has(String(P07EncounterActions.AMBUSH)), P07EncounterActions.chances(run), run.andreus_ten.has("feint"),
		flow.screen != GameFlow.Screen.PREBATTLE], [false, left, false, true], "偷袭旗收掉、次数不变、旗用掉、离开战前屏")
	R._free(g)
	# 没持牌：没有
	var plain := _beside(root, true)
	if not plain.is_empty():
		TT._hold((plain[0] as Node).flow.run, ["01P4"])
		t.check(Support.walk_to((plain[0] as Node).flow, (plain[3] as MapNode).id, GameFlow.Screen.PREBATTLE), "另一局走进目标")
		var p2 = (plain[0] as Node).overlay()
		t.is_null(p2.feint_button() if p2 != null else null, "没持假退：没有这个键")
		R._free(plain[0])
	UiText.lang = was


static func frame_rush(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-18 A2 · 战前屏「抢先一步」：持牌才有，悬停写削血与早 1.5 秒；按下耗一次随机应变、开战")
	var was := UiText.lang
	var got := _beside(root, true)
	t.check(not got.is_empty(), "出发、站到目标旁边")
	if got.is_empty():
		return
	UiText.lang = "zh"
	var g: Node = got[0]
	var flow: GameFlow = g.flow
	var run := flow.run
	TT._hold(run, ["01S1"])
	t.check(Support.walk_to(flow, (got[3] as MapNode).id, GameFlow.Screen.PREBATTLE), "走进目标")
	var pre = g.overlay()
	var key: Button = pre.rush_button() if pre != null else null
	t.eq([key.text if key != null else "", key.disabled if key != null else true, key.tooltip_text if key != null else ""],
		["抢先一步", false, "偷袭削血 20%，先出手的那件武器早 1.5 秒。耗 1 次随机应变"], "有「抢先一步」")
	var left := P07EncounterActions.chances(run)
	t.eq(pre.rush_try(), "", "按下：开战")
	t.eq([P07EncounterActions.chances(run).x, flow.screen != GameFlow.Screen.PREBATTLE, run.andreus_ten.has("rush")], [left.x - 1, true, false],
		"耗一次、离开战前屏、旗用掉")
	R._free(g)
	UiText.lang = was
