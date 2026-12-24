## 局外存档的版本迁移链（098，架构文档 7.2）：**一步只认 n → n+1**，输入输出都是 Dictionary，不碰对象。
##
## 为什么在字典层而不在对象层：[method MetaState.from_dict] 继续严格只认当前版本，内存里的对象永远只有一套形状；
## 迁移只在「读文件」这一层做（[MetaSave.from_text]），不用在 from_dict 里堆版本分支。
##
## 升版规矩（作者定）：**改语义或改 id 才升版，只加带默认值的字段不升版**（那一类靠 `d.get(key, default)` 隐式兼容）。
## 每升一版，这里加一步、`upgrade` 的 `match` 里接上，并在 `tests/fixtures/` 留一份那一版的冻结样本 ——
## 链上缺了一级就报错不猜，返回的字典版本号仍然不等于当前版本，调用方按「不认识」处理（备份后从零开始）。
class_name MetaMigrations
extends RefCounted


## 尽量升到 [constant MetaState.SAVE_VERSION]。不改入参（深拷一份）。
## 升不上去（缺这一级的迁移）就把能升到哪算哪，版本号照实写在 `version` 里
static func upgrade(src: Dictionary) -> Dictionary:
	var d := src.duplicate(true)
	var v := int(d.get("version", -1))
	while v < MetaState.SAVE_VERSION:
		match v:
			1:
				d = _v1_to_v2(d)
			2:
				d = _v2_to_v3(d)
			3:
				d = _v3_to_v4(d)
			4:
				d = _v4_to_v5(d)
			5:
				d = _v5_to_v6(d)
			6:
				d = _v6_to_v7(d)
			7:
				d = _v7_to_v8(d)
			8:
				d = _v8_to_v9(d)
			9:
				d = _v9_to_v10(d)
			10:
				d = _v10_to_v11(d)
			_:
				push_warning("MetaMigrations: 没有 v%d → v%d 的迁移，停在 v%d" % [v, v + 1, v])
				return d
		v += 1
		d["version"] = v
	return d


## v1 → v2（恒等）：v2 只是 [method MetaState.keeps] 放行了「带信仰的 1 格包」（大地之神的护符），
## 字典形状一点没变 —— 老档里不会有这种东西，照原样读回来就对
static func _v1_to_v2(d: Dictionary) -> Dictionary:
	return d


## v2 → v3（110）：补局外科技的两个空字典 —— 老档里谁都没升过级，什么也没交
static func _v2_to_v3(d: Dictionary) -> Dictionary:
	if not (d.get("tech_levels", null) is Dictionary):
		d["tech_levels"] = {}
	if not (d.get("tech_deposits", null) is Dictionary):
		d["tech_deposits"] = {}
	return d


## v3 → v4（262）：科技「集市」「铁匠铺」改义为「高级货物」「高级配方」（铺子默认 1 级，科技每级再升一级），最多两级 ——
## 老档点过的级数照旧（铺子白得一级，不退钱不扣级），只把 3 压到 2
static func _v3_to_v4(d: Dictionary) -> Dictionary:
	var levels = d.get("tech_levels", null)
	if levels is Dictionary:
		for id in ["market", "smithy"]:
			if (levels as Dictionary).has(id):
				levels[id] = mini(int(levels[id]), 2)
	return d



## 319：v4 那一版（v6.19）的旧成本 —— 迁移按它退，**不按现在的科技表推算**（表改了，旧账还是旧账）。科技 id → 每级 {funds, items}
const V4_COSTS := {
	"luck": [{"funds": 400, "items": {}}, {"funds": 800, "items": {}}, {"funds": 1300, "items": {"hardwood_plank": 2, "rivet_box": 2}}],
	"bargain": [{"funds": 500, "items": {}}, {"funds": 1000, "items": {"silver_ingot": 1}}],
}
## 319：v5 归机制树的科技（v4 时它们还花钱和材料）—— 没交完的材料退回、上交记录清掉
const V5_MECHANISM := ["pack", "thorough_search", "scouting", "bargain", "market", "smithy", "mithril_smelting", "staffcraft", "luck"]


## v4 → v5（319，双科技树）：
## - 幸运删掉：已买的每一级按 v4 成本退钱退材料，等级去掉；
## - 讨价并成一级：1、2 级都记 1 级，2 级多花的那一级（1000 币 + 1 银锭）退回；
## - 归机制树的科技没交完的材料退回，上交记录清掉；已有的等级照旧（不补交见识）；
## - 数值树的等级与上交记录不动；历史总分不换见识。
## 钱直接加进 `funds`；材料写进 `migration_refund.items`，[method MetaState.from_dict] 装完仓库再放进去（放不下折钱）。迁移做了什么记进 `migration_log`
static func _v4_to_v5(d: Dictionary) -> Dictionary:
	var levels: Dictionary = d.get("tech_levels", {}) if d.get("tech_levels", null) is Dictionary else {}
	var deposits: Dictionary = d.get("tech_deposits", {}) if d.get("tech_deposits", null) is Dictionary else {}
	var funds := 0
	var items := {}
	var notes: Array = []
	var luck := clampi(int(levels.get("luck", 0)), 0, (V4_COSTS["luck"] as Array).size())
	for k in luck:
		funds += _refund_tier(V4_COSTS["luck"][k], items)
	if luck > 0:
		notes.append("luck %d" % luck)
	levels.erase("luck")
	var bargain := int(levels.get("bargain", 0))
	if bargain >= 2:
		for k in range(1, mini(bargain, (V4_COSTS["bargain"] as Array).size())):
			funds += _refund_tier(V4_COSTS["bargain"][k], items)
		notes.append("bargain %d -> 1" % bargain)
	if bargain >= 1:
		levels["bargain"] = 1
	for id in V5_MECHANISM:
		var got = deposits.get(id, null)
		if got is Dictionary:
			for item in got:
				if int(got[item]) > 0:
					items[String(item)] = int(items.get(String(item), 0)) + int(got[item])
			if not (got as Dictionary).is_empty():
				notes.append("deposits %s" % id)
		deposits.erase(id)
	d["tech_levels"] = levels
	d["tech_deposits"] = deposits
	d["funds"] = int(d.get("funds", 0)) + funds
	d["migration_refund"] = {"items": items}
	var log_: Array = d.get("migration_log", []) if d.get("migration_log", null) is Array else []
	log_.append({"to": 5, "funds": funds, "items": items.duplicate(), "notes": notes})
	d["migration_log"] = log_
	return d


## v5 → v6（342 B2，五档声望与设施开放）：
## - 声望按旧档折算：0 → 0，2 ～ 4 → 10，5 ～ 8 → 25，9 及以上 → 50；这一方办成过委托的至少 10。只升不降；
## - 老档不带 `gated`：铁匠铺、科技、集市一直开着；首次回营照样补上三份引导剧情，办了拿声望；
## - 历史回执不重发奖。做了什么记进 `migration_log`
static func _v5_to_v6(d: Dictionary) -> Dictionary:
	var book: Dictionary = d.get("commissions", {}) if d.get("commissions", null) is Dictionary else {}
	var rep: Dictionary = book.get("rep", {}) if book.get("rep", null) is Dictionary else {}
	var done_by := {}
	var entries: Dictionary = book.get("entries", {}) if book.get("entries", null) is Dictionary else {}
	for cid in entries:
		var e = entries[cid]
		if e is Dictionary and int((e as Dictionary).get("times", 0)) > 0:
			var f := _faction_of_v5(String(cid))
			if f != "":
				done_by[f] = true
	var changed := {}
	var keys: Array = rep.keys()
	for f in done_by:
		if not keys.has(f):
			keys.append(f)
	for f in keys:
		var old := int(rep.get(f, 0))
		var now := maxi(V6_REP_FLOOR if done_by.has(f) else 0, old if old >= 10 else 0)     # 已经是新刻度的数不往下压
		for step in V6_REP_STEPS:
			if old >= int(step[0]):
				now = maxi(now, int(step[1]))
		if now != old:
			changed[String(f)] = [old, now]
		rep[String(f)] = now
	book["rep"] = rep
	d["commissions"] = book
	if not changed.is_empty():     # 没改什么就不记
		var log_: Array = d.get("migration_log", []) if d.get("migration_log", null) is Array else []
		log_.append({"to": 6, "rep": changed})
		d["migration_log"] = log_
	return d


## v5 声望折算：[旧值下限, 新值]
const V6_REP_STEPS := [[2, 10], [5, 25], [9, 50]]
## 办成过这一方的委托：至少给到这么多
const V6_REP_FLOOR := 10
## v5 时的委托 → 阵营（定义可能改挂了别家，折算按当时的归属）
const V5_FACTIONS := {"legion_two_routes": "legion", "society_copy_recipe": "society", "greylamp_unsigned_letter": "greylamp"}


static func _faction_of_v5(cid: String) -> String:
	return String(V5_FACTIONS.get(cid, ""))


static func _refund_tier(tier: Dictionary, items: Dictionary) -> int:
	for item in tier.get("items", {}):
		items[String(item)] = int(items.get(String(item), 0)) + int(tier["items"][item])
	return int(tier.get("funds", 0))


## v6 → v7（342 B3）：加苗圃 —— 老档一畦空地，没推进过
static func _v6_to_v7(d: Dictionary) -> Dictionary:
	if not (d.get("nursery", null) is Dictionary):
		d["nursery"] = Nursery.new().to_dict()
	return d


## v7 → v8（354）：万物之尘 0、「打造过的配方」空 —— 图鉴分不出是捡的还是打的，不反推
static func _v7_to_v8(d: Dictionary) -> Dictionary:
	d["dust"] = maxi(0, int(d.get("dust", 0)))
	if not (d.get("forged_recipes", null) is Array):
		d["forged_recipes"] = []
	return d


## 358（游戏测试 v6.99）：v6.91 以前没记「打造过的配方」，老档升上来全空，得先用真料再打一次才能用尘补。
## 迁移时按图鉴补上：成品在图鉴里亮了的铁匠配方都算打造过（成品也可能是捡来的 —— 宁可多给，不罚老玩家）。之后照常按真打造记
static func _v8_to_v9(d: Dictionary) -> Dictionary:
	var codex: Dictionary = d.get("codex", {}) if d.get("codex", null) is Dictionary else {}
	var forged: Array = (d.get("forged_recipes", []) as Array).duplicate() if d.get("forged_recipes", null) is Array else []
	for r in SmithRecipeDef.load_all():
		if int(codex.get(String(r.output), 0)) > 0 and not forged.has(String(r.id)):
			forged.append(String(r.id))
	d["forged_recipes"] = forged
	return d


## v9 的两张正式图共用序章门槛。只继承当时已开的沙漏，不猜首杀、不补券。
static func _v9_to_v10(d: Dictionary) -> Dictionary:
	var ids: Array = d.get("unlocks", [])
	if ids.has("prologue2_done") and not ids.has("main:clockwork_hourglass"):
		ids.append("main:clockwork_hourglass")
	return d


## v10 → v11（466 契约难度）：A0～A12 的阶梯换成自选加点的铜板。
## 开过任何一档进阶（或拿过「满载而归」）的给 [constant Pact.UNLOCK]；第 N 档是在 N−1 档撤离后才开的，
## 所以撤离过的最高点数按「最高已开档的前一档」折算；上回选的难度（旗标 `last_difficulty`）换成那一档对应的选择。
## 旧的 `ascension_N` 解锁 id 留着不删（不丢东西），游戏里不再读。只升一次：v11 不再进这一步
static func _v10_to_v11(d: Dictionary) -> Dictionary:
	var ids: Array = d.get("unlocks", []) if d.get("unlocks", null) is Array else []
	var top := 0
	for id in ids:
		var s := String(id)
		if s.begins_with("ascension_") and s.substr(10).is_valid_int():
			top = maxi(top, int(s.substr(10)))
	var hauled := d.get("achievements", {}) is Dictionary and (d.get("achievements", {}) as Dictionary).has("big_haul")
	if (top > 0 or hauled) and not ids.has(String(Pact.UNLOCK)):
		ids.append(String(Pact.UNLOCK))
	d["unlocks"] = ids
	if top > 0:
		d["pact_best"] = maxi(int(d.get("pact_best", 0)), Pact.points(Pact.legacy(top - 1)))
	var flags: Dictionary = d.get("flags", {}) if d.get("flags", null) is Dictionary else {}
	if flags.has("last_difficulty"):
		var lv := int(flags["last_difficulty"])
		flags.erase("last_difficulty")
		if lv > 0:
			d["last_pact"] = Pact.legacy(lv)
	d["flags"] = flags
	return d
