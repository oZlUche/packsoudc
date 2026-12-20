## MOD-638：未结事件折返时的餐食消耗与进点信仰计分。真实游戏屏：自由模式种子 9，出生在点 4，点 5 = 休息点；出征前锅里摆食材（布置），出发页确认这一锅。
## 原样：休息点「不算用掉」不标走过，走回来 MapTravel 仍发 first_visit 真 → 饱腹每回再扣 1，信仰 travel 事件也当首访（非岔路 0 分，不给再踩的 1 分）。
## 副本 Mod638Copy 按本局首次实际到达扣：出生点算到过，驱逐取消不算到过，换局从头记。副本只听不写：行动、事件屏、随机都不变。
extends RefCounted

const T := preload("res://tools/mod_638_meal_revisit_credit.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关 meal.revisit_credit_detail：缺省开；关了 / 非布尔只停本项；未知键原样留；存读一致")
	t.eq(Mod638Config.from({}).why(), "", "缺省开")
	t.eq(Mod638Config.from({Mod638Config.KEY: false}).why(), "off", "关")
	t.eq(Mod638Config.from({Mod638Config.KEY: 1}).why(), "invalid", "非布尔只停本项")
	var c := Mod638Config.from({Mod638Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod638Run.restore(Mod638Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod638Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod638Run.look(Mod638Config.from({Mod638Config.KEY: false}), []).get("why", "")), "off", "关了只回原因")


static func run_copy(t: TestCase) -> void:
	t.begin("副本纯算：出生点算到过；头一回到才扣；再到不扣；取消不算到过；归零留宽限，下一回头一次到达卸掉")
	var c := Mod638Copy.make("r1", 4, true, 2)
	t.eq(String(c.arrive(4)["why"]), Mod638Copy.WHY_SEEN, "出生点不扣")
	t.check(bool(c.arrive(5)["counted"]) and c.satiety == 1, "头一回到 5 扣 1")
	t.check(not bool(c.arrive(5)["counted"]) and c.satiety == 1, "再到 5 不扣")
	t.eq(String(c.cancel(6)["why"]), Mod638Copy.WHY_CANCEL, "取消抵达")
	t.check(not c.seen.has(6), "取消的点不算到过")
	t.check(bool(c.arrive(6)["counted"]) and c.satiety == 0 and c.carry_grace, "到 0 那一步留负重宽限")
	t.check(not c.is_fed(), "归零加成失效")
	t.check(not bool(c.arrive(7)["counted"]) and not c.carry_grace, "下一回头一次到达卸掉宽限")
	var h := Mod638Copy.make("r2", 4, false, 0)
	t.eq(String(h.arrive(5)["why"]), Mod638Copy.WHY_NO_MEAL, "空腹不扣")


static func run_faith(t: TestCase) -> void:
	t.begin("进点信仰五类与两种读法：宿主按 first_visit；实际首到只把未结事件再入算再踩")
	var d := EnterNodeDeed.new()
	t.eq(Mod638Faith.kind(true, false, "junction"), Mod638Faith.FIRST_JUNCTION, "首访岔路")
	t.eq(Mod638Faith.kind(true, false, "rest"), Mod638Faith.FIRST_PLAIN, "首访别的点")
	t.eq(Mod638Faith.kind(false, true, "rest"), Mod638Faith.USED_AGAIN, "再踩用过的点")
	t.eq(Mod638Faith.kind(true, true, "rest"), Mod638Faith.UNRESOLVED_AGAIN, "未结事件再入（宿主仍首访）")
	t.eq(Mod638Faith.kind(null, false, "rest"), Mod638Faith.CANCELLED, "取消抵达")
	t.eq(Mod638Faith.readings(d, Mod638Faith.FIRST_JUNCTION, Mod638Faith.payload(1, true, "junction")), {"host": 20, "actual": 20, "diff": 0}, "岔路首访 20")
	t.eq(Mod638Faith.readings(d, Mod638Faith.UNRESOLVED_AGAIN, Mod638Faith.payload(3, true, "rest")), {"host": 0, "actual": 1, "diff": 1}, "未结再入：宿主 0，实际首到读法 1")
	t.eq(Mod638Faith.readings(d, Mod638Faith.USED_AGAIN, Mod638Faith.payload(2, false, "spawn")), {"host": 1, "actual": 1, "diff": 0}, "再踩 1")
	t.eq(Mod638Faith.readings(d, Mod638Faith.CANCELLED, Mod638Faith.payload(1, null, "rest")), {"host": 0, "actual": 0, "diff": 0}, "取消 0")


static func _rows_to(r: Mod638Run, node: int) -> Array:
	return r.rows.filter(func(row: Dictionary) -> bool: return int(row["node"]) == node and row["host_first"] != null)


## 宿主只在扣饱腹时变，副本只听：每一步行动 1、随机不变、进屏只在到 5 时
static func _host_untouched(t: TestCase, r: Mod638Run, tag: String) -> void:
	var ok := true
	for row: Dictionary in r.rows:
		if row["host_first"] == null and not bool(row["cancelled"]):
			continue
		ok = ok and int(row["actions"]) == 1 and bool(row["rng_same"])
	t.check(ok, tag + "：每一步行动 1、随机状态不变（副本不重算行动、不抽随机）")


static func frame_shuttle(t: TestCase, root: Window) -> void:
	t.begin("种子 9 走 5 ↔ 4 两轮：带足饱腹宿主每回 5 扣 1（3 次），副本只扣首到 1 次；空腹两边都不扣；进点信仰宿主 2 / 实际首到 4")
	var mk := T.make_game(root)
	var r := T.run_scene(mk, "full")
	var j := T.judge(r)
	var at5 := _rows_to(r, T.REST)
	t.eq(at5.size(), 3, "三次到 5")
	t.check(at5.all(func(row: Dictionary) -> bool: return row["host_first"] == true and not bool(row["before"]["visited"])), "三次宿主都当首访（「不算用掉」不标走过）")
	t.eq(int(j["host_steps"]), 3, "宿主扣 3 次")
	t.eq(int(j["copy_steps"]), 1, "副本只扣首到 1 次")
	t.eq([int(j["host_left"]), int(j["copy_left"])], [21, 23], "剩 21 / 23（出征 24）")
	t.eq(int(at5[1]["screens"]) + int(at5[2]["screens"]), 2, "再进 5 都又上事件屏（事件没提前关）")
	t.eq(String(at5[1]["faith_kind"]), Mod638Faith.UNRESOLVED_AGAIN, "再进 5 = 未结事件再入")
	t.eq([int(j["deed_host"]), int(j["deed_actual"])], [2, 4], "进点信仰：宿主 2（只两次回 4），实际首到读法 4")
	_host_untouched(t, r, "带足")
	r.close()
	var h := T.run_scene(mk, "hungry")
	var jh := T.judge(h)
	t.eq([int(jh["host_steps"]), int(jh["copy_steps"]), int(jh["host_left"])], [0, 0, 0], "空腹：两边都不扣")
	t.check(not h.rows.any(func(row: Dictionary) -> bool: return bool(row["fed"][1])), "空腹：一直没吃饱")
	t.eq(_rows_to(h, T.REST).size(), 3, "空腹也一样三次到 5")
	h.close()


static func frame_zero(t: TestCase, root: Window) -> void:
	t.begin("饱腹 2：宿主第 3 步（第二次进 5）就到零、加成失效；副本那时还剩 1、还吃饱")
	var mk := T.make_game(root)
	var r := T.run_scene(mk, "to_zero")
	var j := T.judge(r)
	t.eq(int(j["zero_at"]), 3, "宿主第 3 步到零")
	t.eq(int(j["fed_lost_at"]), 3, "同一步加成失效")
	var row3: Dictionary = r.rows[2]
	t.check(bool(row3["grace"][1]), "到零那一步留负重宽限")
	t.check(JSON.stringify(row3["buffs"][0]) != JSON.stringify(row3["buffs"][1]), "到零那一步加成变了（%s → %s）" % [JSON.stringify(row3["buffs"][0]["stat_bonus"]), JSON.stringify(row3["buffs"][1]["stat_bonus"])])
	t.eq(int(row3["copy"]["satiety"]), 1, "副本此时还剩 1")
	t.check(bool(row3["copy"]["fed"]), "副本此时还吃饱")
	var row5: Dictionary = r.rows[4]
	t.check(not bool(row5["grace"][1]) and int(row5["buffs"][1]["carry"]) == 0 and (row5["buffs"][1]["stat_bonus"] as Dictionary).is_empty(), "宿主第三次进 5 卸掉宽限，加成全没了")
	t.check(int(j["copy_left"]) == 1 and not bool(j["copy_grace"]), "副本到最后还剩 1")
	r.close()


static func frame_settle_other(t: TestCase, root: Window) -> void:
	t.begin("先结清：结清后 5 标走过，再进不扣、宿主与副本一致；异点：搜索点按「先回地图」走掉也同样再扣")
	var mk := T.make_game(root)
	var s := T.run_scene(mk, "settle_first")
	var js := T.judge(s)
	t.eq([int(js["host_steps"]), int(js["copy_steps"])], [1, 1], "先结清：两边都只扣 1 次")
	t.check(_rows_to(s, T.REST).slice(1).all(func(row: Dictionary) -> bool: return row["host_first"] == false and int(row["screens"]) == 0), "结清后再进：宿主非首访、不上事件屏")
	t.eq([int(js["deed_host"]), int(js["deed_actual"])], [4, 4], "进点信仰两种读法一致")
	s.close()
	var o := T.run_scene(mk, "other_node")
	var jo := T.judge(o)
	t.check(int(jo["host_steps"]) > int(jo["copy_steps"]), "异点：宿主比副本多扣（%d / %d）" % [jo["host_steps"], jo["copy_steps"]])
	t.eq(int(jo["copy_steps"]), 2, "副本：5 与 6 各首到一次")
	o.close()


static func frame_fork_expel(t: TestCase, root: Window) -> void:
	t.begin("布置：岔路首访 +20、再踩 +1；驱逐取消不扣饱腹、不算到过、不带 first_visit")
	var mk := T.make_game(root)
	var f := T.run_scene(mk, "fork")
	var at14 := _rows_to(f, T.FORK)
	t.eq(at14.size(), 2, "两次到岔路")
	t.eq(String(at14[0]["faith_kind"]), Mod638Faith.FIRST_JUNCTION, "头一回：首访岔路")
	t.eq(int(at14[0]["deed"]["host"]), 20, "首访岔路 20")
	t.check(bool(at14[0]["after"]["visited"]), "岔路一到就标走过")
	t.eq([String(at14[1]["faith_kind"]), int(at14[1]["deed"]["host"])], [Mod638Faith.USED_AGAIN, 1], "再踩岔路 1")
	f.close()
	var e := T.run_scene(mk, "expel")
	var row1: Dictionary = e.rows[0]
	t.check(bool(row1["cancelled"]) and row1["host_first"] == null, "第一步：进点挂起后驱逐取消，没发 moved")
	t.eq(int(row1["satiety"][0]) - int(row1["satiety"][1]), 0, "取消：宿主不扣饱腹")
	t.eq(String(row1["copy"]["why"]), Mod638Copy.WHY_CANCEL, "取消：副本也不扣")
	t.eq(int(row1["at"]), T.HOME, "退回 4")
	t.check(not (row1["payload"] as Dictionary).has("first_visit"), "取消：原始事件不带 first_visit")
	t.eq(int(row1["actions"]), 1, "取消：这一步的行动照付")
	var row2: Dictionary = e.rows[1]
	t.check(row2["host_first"] == true and bool(row2["copy"]["counted"]), "取消后真到 5：两边都算首到")
	e.close()


static func frame_new_run(t: TestCase, root: Window) -> void:
	t.begin("换局同编号：新局从头记，5 头一回到照扣；新局里再进 5 宿主照样多扣")
	var mk := T.make_game(root)
	var r := T.run_scene(mk, "new_run")
	var ids := {}
	for row: Dictionary in r.rows:
		ids[String(row["run"])] = true
	t.eq(ids.size(), 2, "两局")
	var second: Array = r.rows.filter(func(row: Dictionary) -> bool: return String(row["run"]) == r.run.run_id)
	t.check(not second.is_empty() and bool(second[0]["copy"]["counted"]) and int(second[0]["satiety"][0]) == 24, "新局头一回到 5：出征饱腹 24，副本照扣")
	var j := T.judge(r)
	t.eq([int(j["host_steps"]), int(j["copy_steps"])], [3, 2], "宿主 3 次（旧局 1 + 新局 2），副本 2 次（每局 1）")
	r.close()
