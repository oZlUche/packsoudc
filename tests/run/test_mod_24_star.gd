## MOD-24 改星九个开关（[Mod24Config] [Mod24Star] [Mod24Run]），全部在 L2-07 原演练、原规则与原样本地图（真抽取、真建点、真行走）上跑：
## 默认全开与直接调原演练逐字一致；发起关着预览与确认都拒绝、不扣次数、不推进抽取流；04S1 / 04S2 / 04S4 关着请求即拒、不改抽法；
## 04S3 关着新结果立刻生效、已在等的仍可结清一次；已揭晓的双选按原凭据结清一次；04P1～P4 各自关只去这一项、不补发；两轮读档。
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")

const ALL8 := ["04S1", "04S2", "04S3", "04S4", "04P1"]


static func _cfg(raw: Dictionary) -> Mod24Config:
	return Mod24Config.from(raw)


static func _rec(p: P07StarRerollPractice) -> String:
	return JSON.stringify(p.to_dict())


## 一串动作：[verb, args...]；经开关层（cfg 非空）或直接原演练
static func _run(p: P07StarRerollPractice, cfg: Mod24Config, acts: Array) -> Array:
	var out: Array = []
	for a in acts:
		match String(a[0]):
			"confirm":
				out.append(Mod24Star.confirm(p, cfg, int(a[1]), a[2] if a.size() > 2 else {}) if cfg != null else p.confirm(int(a[1]), a[2] if a.size() > 2 else {}))
			"choose":
				out.append(Mod24Star.choose(p, cfg, int(a[1])) if cfg != null else p.choose(int(a[1])))
			"keep":
				out.append(Mod24Star.keep(p, cfg) if cfg != null else p.keep())
			"adopt":
				out.append(Mod24Star.adopt(p, cfg) if cfg != null else p.adopt())
			"step":
				out.append(Mod24Star.step_to(p, cfg, int(a[1])) if cfg != null else p.step_to(int(a[1])))
			"next":
				out.append(Mod24Star.next_chapter(p, cfg) if cfg != null else p.next_chapter())
	return out


const SEQS := {
	"two": [[K.S1], [["confirm", 6, {"two": true}], ["choose", 1], ["step", 3], ["step", 6]]],
	"far": [[K.S2, K.P2], [["confirm", 9, {"far": true}], ["confirm", 6], ["step", 3], ["step", 6]]],
	"regret": [[K.S3, K.P1], [["confirm", 1], ["keep"], ["confirm", 5], ["adopt"], ["step", 1], ["step", 5]]],
	"avoid": [[K.S4, K.S1], [["confirm", 1, {"two": true, "avoid": "event"}], ["choose", 0], ["step", 1]]],
	"p1": [[K.P1], [["confirm", 1], ["step", 1], ["step", 0], ["step", 1], ["confirm", 5], ["step", 5], ["next"], ["confirm", 1], ["step", 1]]],
	"p3": [[K.P3, K.P4], [["step", 1], ["confirm", 10], ["step", 0], ["step", 3], ["step", 6], ["confirm", 5], ["step", 1], ["step", 5]]],
}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-24 · 配置：未设置 = 原版全开；写 false 关；坏值只停本项；服务不在 = absent；资格要持牌；强依赖发起")
	t.check(Mod24Keys.present(), "L2-07：改星演练与规则在")
	var c := _cfg({})
	t.eq(c.off_cards(), [] as Array[String], "默认全开")
	c = _cfg({"reroll.start": false, "arrive.shield": "x", "zz": 1})
	t.eq([c.off_cards(), c.sources[Mod24Keys.SHIELD], c.unknown], [[] as Array[String], "invalid", {"zz": 1}], "发起不是牌：不拿牌；盾坏值仍开；未知键留")
	var p := P.open(M.FULL, [K.S1])
	t.eq([c.allowed(p, Mod24Keys.START)["reason"], c.allowed(p, Mod24Keys.TWO)["reason"], _cfg({}).allowed(p, Mod24Keys.FAR)["reason"], _cfg({}).allowed(p, Mod24Keys.TWO)["reason"]],
		["disabled", "needs:reroll.start", "not_held", ""], "发起关着：双选按强依赖不可用；没持：not_held")
	t.eq(Mod24Config.from({}, false).off_cards().size(), 8, "服务不在：八张牌全拿掉")
	t.eq(Mod24Keys.inventory().size(), 9, "清单九项")


static func run_default_parity(t: TestCase) -> void:
	t.begin("MOD-24 · 默认全开：六串样本动作，经开关层与原演练逐字一致（真抽取、真建点、真行走）")
	for key in SEQS:
		var a := P.open(M.FULL, SEQS[key][0])
		var b := P.open(M.FULL, SEQS[key][0])
		var ra := _run(a, _cfg({}), SEQS[key][1])
		var rb := _run(b, null, SEQS[key][1])
		t.eq([JSON.stringify(ra), _rec(a)], [JSON.stringify(rb), _rec(b)], key)


static func run_start_off(t: TestCase) -> void:
	t.begin("MOD-24 A1 · 发起关着：预览 / 确认都拒绝，不扣次数、不揭晓、不推进抽取流；重开后抽到的与从未关过一样")
	var off := _cfg({"reroll.start": false})
	var on := _cfg({})
	var p := P.open(M.FULL, [K.S1])
	var look := Mod24Star.preview(p, on, 6)
	t.eq([String(look["why"]), int(look["left"])], ["", 2], "开着预览：不扣")
	var snap := _rec(p)
	t.eq(String(Mod24Star.confirm(p, off, 6)["why"]), "disabled", "预览后关再确认：disabled")
	t.eq([String(Mod24Star.preview(p, off, 6)["why"]), Mod24Star.skill_why(p, off)], ["disabled", "disabled"], "关着预览、技能：disabled")
	t.eq(_rec(p), snap, "记录逐字不变（不扣、不揭晓、不写日志）")
	var r := Mod24Star.confirm(p, on, 6)
	var fresh := P.open(M.FULL, [K.S1]).confirm(6)
	t.eq([JSON.stringify(r), p.left()], [JSON.stringify(fresh), 1], "重开：结果与从未关过一样（抽取流没动），扣一次")


static func run_asks_off(t: TestCase) -> void:
	t.begin("MOD-24 A1 · 04S1 / 04S2 / 04S4 关着：请求即拒、不扣、不改抽法；没请求照原服务；已揭晓的双选按原凭据结清一次")
	var on := _cfg({})
	var p := P.open(M.FULL, [K.S1, K.S2, K.S4])
	var snap := _rec(p)
	t.eq(String(Mod24Star.confirm(p, _cfg({"reroll.two": false}), 6, {"two": true})["why"]), "disabled", "关双选：要两种被拒")
	t.eq(String(Mod24Star.confirm(p, _cfg({"reroll.far": false}), 9, {"far": true})["why"]), "disabled", "关扩距：要远引被拒")
	t.eq(String(Mod24Star.confirm(p, _cfg({"reroll.avoid": false}), 1, {"avoid": "event"})["why"]), "disabled", "关排除：要剔除被拒")
	t.eq(_rec(p), snap, "三次拒绝：记录逐字不变")
	t.eq(String(Mod24Star.confirm(p, _cfg({"reroll.far": false}), 9)["why"]), R.N_NEEDS_FAR, "关扩距、不请求：9 号（三条边）照原服务 needs_far")
	var q := P.open(M.FULL, [K.S1])
	var two := Mod24Star.confirm(q, on, 6, {"two": true})
	t.eq([String(two["why"]), (two["types"] as Array).size(), bool(two["applied"])], ["", 2, false], "开着要两种：揭晓、等着选")
	var no_two := _cfg({"reroll.two": false, "reroll.start": false})
	t.eq(String(Mod24Star.choose(q, no_two, 1)["why"]), "", "关掉双选与发起后：已揭晓的双选按原凭据结清")
	t.eq(String(Mod24Star.choose(q, no_two, 0)["why"]), P.X_NO_PENDING, "只结清一次")
	t.eq(q.left(), 1, "只扣过一次")


static func run_regret_off(t: TestCase) -> void:
	t.begin("MOD-24 A1 · 04S3 关着：新单结果立刻生效（不进待选）；已在等的单结果保留反悔权到结清；不退次数、不重抽")
	var no_regret := _cfg({"reroll.regret": false})
	var p := P.open(M.FULL, [K.S3])
	var waiting := Mod24Star.confirm(p, _cfg({}), 1)
	t.eq(bool(waiting["applied"]), false, "开着：单结果等着")
	t.eq(String(Mod24Star.keep(p, no_regret)["why"]), "", "关掉后：已在等的仍可保留原类型一次")
	t.eq([p.left(), String(Mod24Star.confirm(p, no_regret, 1)["why"])], [1, R.N_CHANGED], "不退次数；保留的点锁住")
	var r := Mod24Star.confirm(p, no_regret, 5)
	t.eq([String(r["why"]), bool(r["applied"]), p.pending().is_empty()], ["", true, true], "关着新改：立刻生效，不进待选")
	var plain := P.open(M.FULL)
	plain.confirm(1)
	var same := P.open(M.FULL, [K.S3])
	Mod24Star.confirm(same, no_regret, 1)
	t.eq(String(same.record["changed"].values()[0]["to"]), String(plain.record["changed"].values()[0]["to"]), "抽到的类型与无牌一样（抽法没变）")


static func run_conditions(t: TestCase) -> void:
	t.begin("MOD-24 A1 · 普通池、保护点、剩一种、仅原类型、生成失败、已改点、两边 / 三边距离、每章两次：开关层照原服务")
	var on := _cfg({})
	var p := P.open(M.FULL, [K.S2])
	t.eq([String(Mod24Star.confirm(p, on, 15)["why"]), String(Mod24Star.confirm(p, on, 11, {"far": true})["why"])], [R.N_SPECIAL, R.N_FAR], "保护点 special；四条边太远")
	t.eq(String(Mod24Star.confirm(p, on, 9, {"far": true})["why"]), "", "三条边（扩距）可改")
	t.eq(String(Mod24Star.confirm(p, on, 6)["why"]), "", "两条边可改")
	t.eq([p.left(), String(Mod24Star.confirm(p, on, 1)["why"])], [0, R.W_NO_USES], "每章两次：第三次 no_uses")
	t.eq(String(Mod24Star.confirm(p, on, 6)["why"]), R.W_NO_USES, "已改点（次数用尽先判）")
	var b := P.open(M.BATTLE_ONLY)
	t.eq([Mod24Star.skill_why(b, on), String(Mod24Star.confirm(b, on, 1)["why"])], [b.skill_why(), P.open(M.BATTLE_ONLY).confirm(1)["why"]], "仅战斗池：同原服务")
	var s := P.open(M.SPECIAL_ONLY)
	t.eq(Mod24Star.skill_why(s, on), R.W_NO_TARGET, "只有保护点：no_target")
	var n := P.open(M.FULL, [], {"no_enemies": true})
	var raw := P.open(M.FULL, [], {"no_enemies": true})
	t.eq(JSON.stringify(Mod24Star.confirm(n, on, 5)), JSON.stringify(raw.confirm(5)), "构造：不建敌人时（生成可能失败）与原服务一致")
	t.eq(n.left(), raw.left(), "失败不扣（同原服务）")


static func run_hit_off(t: TestCase) -> void:
	t.begin("MOD-24 A2 · 04P1 关着：抵达照记历史，首击加伤读 0、进战斗记 0；不改改点与行走")
	var off := _cfg({"arrive.hit": false})
	var p := P.open(M.FULL, [K.P1])
	Mod24Star.confirm(p, off, 1)
	var st := Mod24Star.step_to(p, off, 1)
	t.eq([int(st["time"]), (p.record["arrived"] as Dictionary).size(), int(Mod24Star.reads(p, off)["hit"])], [1, 1, 0], "关着：花 1，到过照记，加伤 0")
	Mod24Star.step_to(p, off, 0)
	Mod24Star.step_to(p, off, 3)
	Mod24Star.step_to(p, off, 6)
	var bs: Array = p.record["battles"]
	t.eq([bs.size(), int(bs.back()["id"]), int(bs.back()["bonus"])], [1, 6, 0], "关着进战斗（6 号）：记 0")
	t.eq(int(Mod24Star.reads(p, _cfg({}))["hit"]), 4, "重开：按原规则追认本趟到过的改点（见问题 1）")
	t.eq(int(bs.back()["bonus"]), 0, "已记的战斗不补发")


static func run_marker_off(t: TestCase) -> void:
	t.begin("MOD-24 A2 · 04P2 关着：不给新路标、已有的冻结不用；停新改星不清已采纳的点与路标")
	var on := _cfg({})
	var off := _cfg({"arrive.marker": false})
	var p := P.open(M.FULL, [K.P2])
	Mod24Star.confirm(p, off, 6)
	t.eq(p.markers().size(), 0, "关着改两条边外的点：不给路标")
	var q := P.open(M.FULL, [K.P2])
	Mod24Star.confirm(q, on, 6)
	t.eq(q.markers().size(), 1, "开着：一枚")
	var s := Mod24Star.step_to(q, off, 3)
	t.eq([int(s["time"]), q.markers().size()], [1, 1], "关着接近目标：照付 1，路标冻结")
	var stop := _cfg({"reroll.start": false})
	var s2 := Mod24Star.step_to(q, stop, 6)
	t.eq([int(s2["time"]), q.markers().size(), (q.record["changed"] as Dictionary).size()], [0, 0, 1], "只停发起：路标照用（花 0），已改点还在")


static func run_shield_exp_off(t: TestCase) -> void:
	t.begin("MOD-24 A2 · 04P3 / 04P4 各自关：只去盾 / 经验；首战与次战、首访与折返、换章；不补发")
	var no_shield := _cfg({"arrive.shield": false})
	var no_exp := _cfg({"arrive.exp": false})
	var on := _cfg({})
	var p := P.open(M.FULL, [K.P3, K.P4])
	Mod24Star.step_to(p, no_shield, 1)
	t.eq([int(p.record["battles"][0]["shield"]), p.left()], [0, 2], "关盾：首战 0，改点次数不动")
	Mod24Star.confirm(p, no_exp, 5)
	Mod24Star.step_to(p, no_exp, 5)
	t.eq([p.exp_of(1), (p.record["exp_seen"] as Dictionary).size()], [0, 0], "关经验：首访 5 号不给，也不记已看")
	Mod24Star.step_to(p, on, 1)
	Mod24Star.step_to(p, on, 5)
	t.eq(p.exp_of(1), 0, "重开后折返 5 号：不补发")
	Mod24Star.step_to(p, on, 10)
	Mod24Star.step_to(p, on, 11)
	var last: Dictionary = (p.record["battles"] as Array).back()
	t.eq([last["id"], last["first"], int(last["shield"])], [11, false, 4], "重开后次战（11 号）：按当时余次 1 × 4（只响应新事件）")
	Mod24Star.next_chapter(p, on)
	Mod24Star.step_to(p, on, 1)
	last = (p.record["battles"] as Array).back()
	t.eq([last["chapter"], last["first"], int(last["shield"])], [2, true, 16], "换章：首战余次 2 × 8")
	Mod24Star.confirm(p, on, 5)
	Mod24Star.step_to(p, on, 5)
	t.eq(p.exp_of(2), 4, "换章后首访改过的点：4 经验")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-24 · 两轮读档：待选身份、次数、点内容、首访记录、时间与经验不变；开关快照随档；旧档 missing")
	var cfg := _cfg({"arrive.exp": false, "reroll.avoid": false})
	var p := P.open(M.FULL, [K.S1, K.P4, K.P2])
	Mod24Star.confirm(p, cfg, 6, {"two": true})
	var a := Mod24Run.round_trip(p, cfg)
	var b := Mod24Run.round_trip(a[0], a[1])
	var q: P07StarRerollPractice = b[0]
	t.eq(_rec(q), JSON.stringify(P.restore(JSON.parse_string(JSON.stringify(p.to_dict()))).to_dict()), "两轮：演练逐字同原读档")
	t.eq([(b[1] as Mod24Config).on(Mod24Keys.EXP), (b[1] as Mod24Config).on(Mod24Keys.AVOID), (b[1] as Mod24Config).on(Mod24Keys.TWO)], [false, false, true], "开关读回")
	t.eq(String(Mod24Star.choose(q, b[1], 0)["why"]), "", "读回后按原凭据结清待选")
	Mod24Star.step_to(q, b[1], 3)
	var c := Mod24Run.round_trip(q, b[1])
	t.eq([(c[0] as P07StarRerollPractice).left(), int((c[0] as P07StarRerollPractice).travel().clock.total), (c[0] as P07StarRerollPractice).exp_of(1)],
		[q.left(), int(q.travel().clock.total), q.exp_of(1)], "次数、时间、经验读回一致")
	var old := Mod24Run.restore(p.to_dict())
	t.eq([(old[1] as Mod24Config).sources[Mod24Keys.START], (old[1] as Mod24Config).off_cards()], ["missing", [] as Array[String]], "旧档：missing，全开")
