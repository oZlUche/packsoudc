## MOD-30：固定战点行动选单的开关层。列行动、原因、费用、去向全是原选单（[method P07ActionChoice.actions] /
## [method P07ActionChoice.view] / [method P07ActionChoice.action]）；本层只把关着的一项从列表拿掉（等同这一项不存在），
## 其他行动的行、原因、费用一字不动。原候选总开关关着（快照 on = false）整页照旧版，本表不读。
##
## 显示与提交都复核：意图凭据记下敌人、遭遇、阶段、手序、费用与概率；提交时任一项变了 = stale，项关了 = 关闭原因，
## 资格没了 = 原选单原因。拒绝时不改选别的行动，不扣、不掷、不写。已付的选物和整理照收尾（不归行动开关），回页再过滤。
## 同一请求重发交原演练（回第一次的结果，不再掷、不再扣）。
class_name Mod30Choice
extends RefCounted

const R := preload("res://core/run/faith/p07_action_choice.gd")

const X_STALE := "stale"
const X_NOT_HERE := "not_here"
const X_NO_INTENT := "no_intent"

## 原选单没有开关入口：交一线的最小接口
const BLOCKED := [
	{"at": "P07ActionChoice.actions builds every row from the snapshot (core/run/faith/p07_action_choice.gd)", "need": "snapshot key off: Array of action ids to leave out (or filter by Mod30Choice.ids / rows); submit re-checks with Mod30Choice.check"},
]
const STAMP: Array[String] = ["enemy", "enc", "stage", "hands", "cost", "pct"]


static func _on(d: Dictionary) -> bool:
	return bool(R.snap(d)["on"])


## 选单的行（原顺序），关着的项不列
static func rows(d: Dictionary, cfg: Mod30Config) -> Array[Dictionary]:
	var all := R.actions(d)
	if not _on(d):
		return all
	var out: Array[Dictionary] = []
	for r in all:
		if cfg.why_off(String(r["id"])) == "":
			out.append(r)
	return out


## 本页因开关没列的行动：{id: 原因}
static func hidden(d: Dictionary, cfg: Mod30Config) -> Dictionary:
	var out := {}
	if not _on(d):
		return out
	for r in R.actions(d):
		var w := cfg.why_off(String(r["id"]))
		if w != "":
			out[String(r["id"])] = w
	return out


## 整页：原 view，行换成过滤后的，行动组计数重算，另附 off
static func view(d: Dictionary, cfg: Mod30Config) -> Dictionary:
	var v := R.view(d)
	var list := rows(d, cfg)
	var acts := 0
	for r in list:
		if String(r["group"]) == R.G_ACT:
			acts += 1
	v["rows"] = list
	v["acts"] = acts
	v["off"] = hidden(d, cfg)
	return v


## 现在能选的行动 ID（一线按 ID 过滤用）
static func ids(d: Dictionary, cfg: Mod30Config) -> Array[String]:
	var out: Array[String] = []
	for r in rows(d, cfg):
		if String(r["why"]) == R.X_OK:
			out.append(String(r["id"]))
	return out


static func action(d: Dictionary, cfg: Mod30Config, id: String) -> Dictionary:
	for r in rows(d, cfg):
		if String(r["id"]) == id:
			return r
	return {}


## 为什么不能选（"" = 能）：关着先回关闭原因，再看原选单
static func why(d: Dictionary, cfg: Mod30Config, id: String) -> String:
	if _on(d):
		var w := cfg.why_off(id)
		if w != "":
			return w
	var r := R.action(d, id)
	if r.is_empty():
		return X_NOT_HERE
	return String(r["why"])


static func _stamp(d: Dictionary, row: Dictionary) -> Dictionary:
	var s := R.snap(d)
	return {"enemy": s.get("enemy_id", 0), "enc": s.get("enc_no", 0), "stage": String(s["stage"]),
		"hands": int(s["enemy_hands"]), "cost": int(row["cost"]), "pct": int(row["pct"])}


## 显示时发出的意图凭据（不能选 = {}）
static func intent(d: Dictionary, cfg: Mod30Config, id: String) -> Dictionary:
	if why(d, cfg, id) != R.X_OK:
		return {}
	var out := _stamp(d, R.action(d, id))
	out["id"] = id
	return out


## 提交时复核（"" = 可交原服务）：先认敌人与遭遇（换了 = stale），再看开关（关闭原因）、是否还在页上（not_here）、
## 阶段 / 手序 / 费用 / 概率（变了 = stale），最后是原选单原因。从不改选别的行动
static func check(d: Dictionary, cfg: Mod30Config, it: Dictionary) -> String:
	if it.is_empty() or not it.has("id"):
		return X_NO_INTENT
	var id := String(it["id"])
	var s := R.snap(d)
	if str(s.get("enemy_id", 0)) != str(it.get("enemy", "")) or str(s.get("enc_no", 0)) != str(it.get("enc", "")):
		return X_STALE
	if _on(d) and cfg.why_off(id) != "":
		return cfg.why_off(id)
	var row := R.action(d, id)
	if row.is_empty():
		return X_NOT_HERE
	var now := _stamp(d, row)
	for k in STAMP:
		if str(now[k]) != str(it.get(k, "")):
			return X_STALE
	return String(row["why"])


#region 演练（L2-13 原演练，只在它自己的状态里掷点与记账）
## 演练快照 + 敌人实例号与遭遇号（原选单照收、不读）
static func snapshot_of(p: P07ActionChoicePractice) -> Dictionary:
	var s := p.snapshot()
	s["enemy_id"] = int(p.st["enemy"]["inst"])
	s["enc_no"] = int(p.st["enc"]["no"])
	return s


static func view_of(p: P07ActionChoicePractice, cfg: Mod30Config) -> Dictionary:
	return view(snapshot_of(p), cfg)


static func intent_of(p: P07ActionChoicePractice, cfg: Mod30Config, id: String) -> Dictionary:
	var it := intent(snapshot_of(p), cfg, id)
	if not it.is_empty():
		it["ver"] = p.ver()
	return it


## 提交：同一请求已答过 = 交原演练回第一次结果；否则先复核，过了才交原演练（凭据里的页版本）
static func submit(p: P07ActionChoicePractice, cfg: Mod30Config, it: Dictionary, req: String) -> Dictionary:
	if (p.st["done"] as Dictionary).has(req):
		return p.request(String(it.get("id", "")), req, p.ver())
	var w := check(snapshot_of(p), cfg, it)
	if w != R.X_OK:
		return {"ok": false, "why": w, "act": String(it.get("id", "")), "cost": 0, "pct": -1, "roll": -1,
			"outcome": "refused", "got": "", "replay": false, "enc": int(p.st["enc"]["no"])}
	return p.request(String(it["id"]), req, int(it.get("ver", p.ver())))


## 已付选物与整理：照原演练收尾，不看行动开关
static func take(p: P07ActionChoicePractice) -> String:
	return p.take()


static func drop(p: P07ActionChoicePractice, key: String) -> String:
	return p.drop(key)


static func tidy_done(p: P07ActionChoicePractice) -> String:
	return p.tidy_done()
#endregion
