## MOD-80：花匠按动作还原当时的持牌效果。新动作照 MOD-70（隔离副本、凭据、请求号）走，写成一笔才进动作簿
## （[Mod80Book]）；撤销 / 重做不调原 undone()（它用今天的真实持牌重跑历史），而是在隔离件上按每行当时的资格重建，
## 全部对上才把记录、动作表和请求簿一起换上；真实槽位自始至终不动。当前配置只管新动作。
## - 撤销：动作表与簿对不上（簿外有动作、旧档起点之前）= 有歧义，拒绝并保留现状；被撤的成交号进 undone，
##   同号再提交拒（只能重做）；重做从 redo 取回同一行（同当时资格、同成交号），同号再提交只回首次回执，不再收一次。
## - 任何新动作清空 redo；失败（含 opts.fail 模拟写失败）零改动。
class_name Mod80Garden
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const G := preload("res://core/run/mod_70/mod70_garden.gd")
const B := preload("res://core/run/mod_80/mod80_book.gd")

const X_NOTHING := "mod80:nothing"            # 簿里没有可撤的动作
const X_NO_EVIDENCE := "mod80:no_evidence"    # 动作表与簿对不上 / 起点之前：不倒推当时资格
const X_NO_REDO := "mod80:no_redo"
const X_UNDONE := "mod80:undone"              # 这个成交号所在的动作已撤销：只能重做，不能再收
const X_WRITE := "mod80:write_failed"


## 包一笔 MOD-70 动作：动作表多出一行才记簿
static func _wrap(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, run: Callable, deal: String = "") -> Variant:
	var n0 := p.acts.size()
	var elig := B.eligibility(p, cfg)
	var ch := p.chapter()
	var out: Variant = run.call()
	if p.acts.size() == n0 + 1:
		var rows: Array = st["rows"]
		var row := {"id": B.row_id(st, ch, rows.size() + 1), "n": rows.size() + 1, "trip": String(st["trip"]), "ch": ch,
			"rev": int(st["rev"]), "act": (p.acts.back() as Array).duplicate(true), "elig": elig, "why": R.X_OK,
			"deal": deal, "after": B.digest(p.record)}
		rows.append(row)
		st["redo"] = []
	return out


static func search(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, key: String, opts: Dictionary = {}) -> String:
	return String(_wrap(p, cfg, st, func() -> String: return G.search(p, cfg, key, opts)))


static func buy(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, key: String, ids: Array, opts: Dictionary = {}) -> String:
	return String(_wrap(p, cfg, st, func() -> String: return G.buy(p, cfg, key, ids, opts)))


static func go(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, key: String, opts: Dictionary = {}) -> String:
	return String(_wrap(p, cfg, st, func() -> String: return G.go(p, cfg, key, opts)))


static func eat(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, uid: int, opts: Dictionary = {}) -> Dictionary:
	return _wrap(p, cfg, st, func() -> Dictionary: return G.eat(p, cfg, uid, opts))


static func cook(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, uid: int, opts: Dictionary = {}) -> String:
	return String(_wrap(p, cfg, st, func() -> String: return G.cook(p, cfg, uid, opts)))


static func sell(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, uid: int, opts: Dictionary = {}) -> String:
	return String(_wrap(p, cfg, st, func() -> String: return G.sell(p, cfg, uid, opts)))


static func fight(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, o: Dictionary = {}, opts: Dictionary = {}) -> Dictionary:
	return _wrap(p, cfg, st, func() -> Dictionary: return G.fight(p, cfg, o, opts))


static func end_chapter(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, uid: int = 0, opts: Dictionary = {}) -> String:
	return String(_wrap(p, cfg, st, func() -> String: return G.end_chapter(p, cfg, uid, opts)))


## 06S3 / 06S4 提交（预览照 MOD-70：Mod70Garden.soil_look / graft_look）；撤销过的号拒 X_UNDONE
static func soil(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, req: String, ticket: Dictionary, opts: Dictionary = {}) -> Dictionary:
	if (st["undone"] as Dictionary).has(req):
		return {"why": X_UNDONE, "req": req, "replay": false}
	return _wrap(p, cfg, st, func() -> Dictionary: return G.soil(p, cfg, st, req, ticket, opts), req)


static func graft(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, req: String, ticket: Dictionary, opts: Dictionary = {}) -> Dictionary:
	if (st["undone"] as Dictionary).has(req):
		return {"why": X_UNDONE, "req": req, "replay": false}
	return _wrap(p, cfg, st, func() -> Dictionary: return G.graft(p, cfg, st, req, ticket, opts), req)


## 撤销最后一笔：{why, row}
static func undo(p: P07GardenerSeedPractice, st: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var rows: Array = st["rows"]
	if not B.covers(p, st):
		return {"why": X_NO_EVIDENCE, "row": {}}
	if rows.is_empty():
		return {"why": X_NO_EVIDENCE if bool(st.get("from_old", false)) else X_NOTHING, "row": {}}
	var r := B.rebuild(p, st, rows.size() - 1)
	if String(r["why"]) != "":
		return {"why": String(r["why"]), "row": {}}
	if bool(opts.get("fail", false)):
		return {"why": X_WRITE, "row": {}}
	var w: P07GardenerSeedPractice = r["w"]
	var row: Dictionary = rows.pop_back()
	p.record = w.record
	p.acts = w.acts
	(st["redo"] as Array).append(row)
	var deal := String(row["deal"])
	if deal != "" and (st["done"] as Dictionary).has(deal):
		st["undone"][deal] = st["done"][deal]
		(st["done"] as Dictionary).erase(deal)
	return {"why": "", "row": row}


## 重做最近撤销的一笔（当时资格、同一成交号）：{why, row}
static func redo(p: P07GardenerSeedPractice, st: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var stack: Array = st["redo"]
	if stack.is_empty():
		return {"why": X_NO_REDO, "row": {}}
	if not B.covers(p, st):
		return {"why": X_NO_EVIDENCE, "row": {}}
	var row: Dictionary = stack.back()
	var w := P07GardenerSeedPractice.new()
	w.faithless = p.faithless
	w.picks = p.picks.duplicate(true)
	w.record = p.record.duplicate(true)
	w.acts = p.acts.duplicate(true)
	var why := B.apply(w, row)
	if why != "":
		return {"why": why, "row": {}}
	if bool(opts.get("fail", false)):
		return {"why": X_WRITE, "row": {}}
	stack.pop_back()
	p.record = w.record
	p.acts = w.acts
	(st["rows"] as Array).append(row)
	var deal := String(row["deal"])
	if deal != "" and (st["undone"] as Dictionary).has(deal):
		st["done"][deal] = st["undone"][deal]
		(st["undone"] as Dictionary).erase(deal)
	return {"why": "", "row": row}


## 对照快照：材料（件的去向）、钱、种类盾（按当前有效持牌）、真实槽位、接枝资格、经验、记录摘要
static func facts(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary) -> Dictionary:
	var pcs: Array = []
	for q in p.pieces():
		pcs.append("%d:%s:%s" % [int(q["uid"]), String(q["id"]), "held" if bool(q["held"]) else String(q["gone"])])
	return {"pieces": pcs, "gold": p.gold(), "shield": G.shield(p, cfg), "slots": p.picks.duplicate(true),
		"graft": cfg.allowed(p, Mod21Keys.GRAFT), "xp": int(p.record.get("xp", 0)), "digest": B.digest(p.record),
		"rows": (st["rows"] as Array).size(), "redo": (st["redo"] as Array).size(), "done": (st["done"] as Dictionary).keys(),
		"undone": (st["undone"] as Dictionary).keys()}
