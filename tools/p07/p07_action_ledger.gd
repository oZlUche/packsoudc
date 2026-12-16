## P07-L2-14 keep one for later and the rest top-up (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_action_ledger.gd -- --table
##                                                                                <- A1's tables (markdown) on stdout
## The ledger is pure: every row below is a state change on a sample (run R1, map m1, enemies by key), with the L2-13
## outcomes given as fixed records (hit / miss, stay / battle, deal / no deal); nothing rolls.
## Exit 0 = the tables were written and the item uid counter, the global random stream and every file under user://
## (logs and caches left out) are as before.
extends CliTool

const L := preload("res://core/run/faith/p07_action_ledger.gd")

const SEED := 20261219
const ACT_TEXT := {"ambush": "偷袭", "steal": "偷取", "slip": "溜走", "free": "免费逃跑", "flee": "逃跑", "chaos": "趁乱脱身",
	"fight": "开战", "feint": "假退迎战", "haggle": "讨价"}
const STAGE_TEXT := {"none": "未接敌", "arrive": "初到", "pick": "选物中", "tidy": "整理中", "back": "回原页",
	"forced": "强制迎战", "done": "已结束", "ransom": "落败求饶"}
const OUT_TEXT := {"battle": "开战", "stay": "留在原点", "pick": "偷到，选物", "forced": "失手，强制迎战", "deal": "成交",
	"refused": "拒绝"}


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		print("usage: -- --table")
		finish(1)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


## A request on the current page under [param req]
static func ask(s: Dictionary, req: String, act: String, input: String = "", more: Dictionary = {}) -> Dictionary:
	var q := {"req": req, "enc": int(L.enc(s)["no"]), "ver": int(s["ver"]), "act": act, "input": input,
		"hand": L.next_hand(s)}
	for k in more:
		q[k] = more[k]
	return L.request(s, q)


static func lr(s: Dictionary) -> String:
	return "%d/%d" % [int(s["left"]), int(s["cap"])]


static func why_text(why: String) -> String:
	return "—" if why == L.X_OK else L.text(why)


## One route step: [param step] is a whole operation result ({ok, why, state, res}); its state is adopted as given
static func add(r: Dictionary, what: String, step: Dictionary, note: String = "") -> void:
	r["n"] = int(r["n"]) + 1
	var before := lr(r["s"])
	r["s"] = step["state"]
	var s: Dictionary = r["s"]
	var res: Dictionary = step["res"]
	var got := String(res.get("outcome", ""))
	var shown := String(OUT_TEXT.get(got, "")) if got != "" else ("完成" if bool(step["ok"]) else "")
	if not bool(step["ok"]):
		shown = "未执行：" + why_text(String(step["why"]))
	if bool(res.get("replay", false)):
		shown = "同一请求，回原结果（%s）" % String(OUT_TEXT.get(got, got))
	var e := L.enc(s)
	(r["rows"] as Array).append("|%d|%s|%s|%s → %s|%d|%s|%d|%s|" % [int(r["n"]), what, shown, before, lr(s), int(e["no"]),
		String(STAGE_TEXT.get(String(e["stage"]), String(e["stage"]))), int(s["ver"]), note])


static func table() -> String:
	var out: Array[String] = ["# P07-L2-14 留一手与休息补次 · A1 表", ""]
	out.append("## 卡内核对路线（安德烈乌斯，新趟 3/3；敌人键 = 存档槽:远征:地图:敌人实例）")
	out.append("|步|操作|结果|随机应变|遭遇号|阶段|阶段版本|说明|")
	out.append("|---:|---|---|---|---:|---|---:|---|")
	var r := {"s": L.fresh("R1"), "rows": [], "n": 0}
	add(r, "进入 E（敌人 s1:R1:m1:e1）", L.enter(r["s"], "s1:R1:m1:e1"))
	add(r, "偷袭（确认 a1）", ask(r["s"], "a1", L.A_AMBUSH), "付 1，开战")
	add(r, "同一确认 a1 再到", ask(r["s"], "a1", L.A_AMBUSH), "不再扣、不再开一场")
	add(r, "打赢", L.battle_over(r["s"], true), "这个敌人的记录清掉")
	add(r, "进入下一个 E（敌人 e2）", L.enter(r["s"], "s1:R1:m1:e2"))
	add(r, "偷取第 1 手（固定记录：偷到银块，1 格）", ask(r["s"], "b1", L.A_STEAL, L.IN_HIT, {"item": "silver_nugget", "cells": 1}), "付 1")
	add(r, "选物中再发偷取", ask(r["s"], "b1x", L.A_STEAL, L.IN_HIT), "同一手不能并付")
	add(r, "拿走", L.took(r["s"]))
	add(r, "整理完回原页", L.tidied(r["s"]), "下一手才可开始")
	add(r, "溜走（确认 b2）", ask(r["s"], "b2", L.A_SLIP), "付 1，留在 E")
	add(r, "存档再读回", {"ok": true, "why": "", "state": L.read_back(r["s"]), "res": {}}, "不开新遭遇，页面仍关着")
	add(r, "再次挑战", L.rechallenge(r["s"]), "新遭遇；本次未偷")
	add(r, "免费逃跑（确认 b3）", ask(r["s"], "b3", L.A_FREE), "0 次也能走")
	add(r, "休息（结算 rest:R1:m1:n7）", L.rest(r["s"], "rest:R1:m1:n7"), "补 1")
	add(r, "同一休息再回调", L.rest(r["s"], "rest:R1:m1:n7"), "仍为 1")
	add(r, "取消休息（结算 n8）", L.rest(r["s"], "rest:R1:m1:n8", true))
	out.append_array(r["rows"])
	out.append("")

	out.append("## 不付的情况（每行从同一页起：初到，3/3）")
	out.append("|情况|结果|随机应变|状态|")
	out.append("|---|---|---|---|")
	var s0: Dictionary = L.enter(L.fresh("R1"), "e")["state"]
	var cases: Array = [
		["空池（请求时才知道）", ask(s0, "q1", L.A_STEAL, L.IN_HIT, {"empty": true})],
		["过期确认（旧阶段版本）", L.request(s0, {"req": "q2", "enc": 1, "ver": int(s0["ver"]) - 1, "act": L.A_AMBUSH})],
		["别的遭遇号", L.request(s0, {"req": "q3", "enc": 7, "ver": int(s0["ver"]), "act": L.A_AMBUSH})],
		["偷取绑错手序", L.request(s0, {"req": "q4", "enc": 1, "ver": int(s0["ver"]), "act": L.A_STEAL, "input": L.IN_HIT, "hand": 2})],
		["撤回已选的偷取", L.withdraw(L.select(s0, L.A_STEAL)["state"])],
		["写入失败", L.attempt(s0, ask(s0, "q5", L.A_AMBUSH), false)],
		["取消休息", L.rest(s0, "r", true)],
	]
	for c in cases:
		var step: Dictionary = c[1]
		var st: Dictionary = step["state"]
		var changed := "不变" if st == s0 else ("只记下已知无货、页面版本 +1" if bool(L.enemy(st).get("known_empty", false)) else "选择已撤回")
		out.append("|%s|%s|%s → %s|%s|" % [c[0], "完成（未付）" if bool(step["ok"]) else why_text(String(step["why"])), lr(s0), lr(st), changed])
	out.append("")

	out.append("## 两类记录（同一敌人 k：偷到 2 格、趁乱脱身留点、走开再回）")
	out.append("|时点|遭遇号|本次已偷|本次格数|逃跑尝试|敌人手数|敌人已失物|下一手|")
	out.append("|---|---:|---:|---:|---|---:|---|---:|")
	var k: Dictionary = L.enter(L.fresh("R1"), "k")["state"]
	k = ask(k, "h1", L.A_STEAL, L.IN_HIT, {"item": "oil_lamp", "cells": 2})["state"]
	k = L.tidied(L.took(k)["state"])["state"]
	out.append(_rec("偷到回原页", k))
	k = ask(k, "c1", L.A_CHAOS, L.IN_STAY)["state"]
	out.append(_rec("趁乱脱身成功", k))
	k = L.read_back(k)
	out.append(_rec("读回", k))
	k = L.walk_off(k)["state"]
	k = L.enter(k, "k")["state"]
	out.append(_rec("走开再回", k))
	var old := L.request(k, {"req": "h1", "enc": int(L.enc(k)["no"]), "ver": int(k["ver"]), "act": L.A_STEAL, "input": L.IN_HIT, "hand": 2})
	out.append("")
	out.append("上一遭遇的请求 h1 再到：%s，状态%s。" % [why_text(String(old["why"])), "不变" if old["state"] == k else "有变"])
	out.append("")

	out.append("## 其他角色与落败")
	out.append("|情况|结果|随机应变|")
	out.append("|---|---|---|")
	var m: Dictionary = L.enter(L.fresh("R1", "marcus"), "e")["state"]
	for c in [["马库斯逃跑（固定记录：成功）", ask(m, "f", L.A_FLEE, L.IN_STAY)], ["马库斯逃跑（固定记录：失败）", ask(m, "g", L.A_FLEE, L.IN_BATTLE)],
			["马库斯偷取", ask(m, "h", L.A_STEAL, L.IN_HIT)]]:
		var step: Dictionary = c[1]
		out.append("|%s|%s|%s → %s|" % [c[0], OUT_TEXT.get(String(step["res"]["outcome"]), "") if bool(step["ok"]) else why_text(String(step["why"])), lr(m), lr(step["state"])])
	var lost: Dictionary = L.battle_over(ask(L.enter(L.fresh("R1"), "e")["state"], "f", L.A_FIGHT)["state"], false)["state"]
	for c in [["落败后讨价未成交", ask(lost, "h1", L.A_HAGGLE, L.IN_NO_DEAL)], ["落败后讨价成交", ask(lost, "h2", L.A_HAGGLE, L.IN_DEAL)]]:
		var step: Dictionary = c[1]
		out.append("|%s|%s|%s → %s|" % [c[0], OUT_TEXT.get(String(step["res"]["outcome"]), "") if bool(step["ok"]) else why_text(String(step["why"])), lr(lost), lr(step["state"])])
	return "\n".join(out)


static func _rec(at: String, s: Dictionary) -> String:
	var e := L.enc(s)
	var foe := L.enemy(s)
	return "|%s|%d|%d|%d|%s|%d|%s|%d|" % [at, int(e["no"]), int(e["stolen"]), int(e["cells"]),
		"、".join((e["tried"] as Array).map(func(a): return ACT_TEXT.get(String(a), String(a)))) if not (e["tried"] as Array).is_empty() else "—",
		int(foe.get("hands", 0)), "、".join(foe.get("taken", [])), L.next_hand(s)]
