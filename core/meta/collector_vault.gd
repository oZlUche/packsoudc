## VAULT-01 收藏家的营地宝库（docs/plans/2026-12-19-collector-vault.md「成功撤离的选择」「营地访问收藏家」「同档价值权重」）。
##
## - 收藏家成功撤离交出的展品，结算时只记一笔待选（[member closings]），由玩家二选一：
##   **入藏**：交付总值累进 [member value]，每满 [member per_chance] 换一次探索机会，余数跨趟保留；
##   **拍卖**：总值的一半当场进营地金币，累计与机会不动。选过就销账，同一局不会再记一次（[member MetaState.settled_runs]）
## - 探索一次开三件不同的候选挑一件：平常 5% 一红两金、其余三金；连着九次没有红色，第十次必有。看见红色就重新数，挑没挑都一样
## - 开出来就记进 [member rows]（机会同时扣掉），关窗、读档都是同一批；挑中的真的进了仓库才销掉那一行，仓库放不下就留着
## - 十连 = 按顺序开十次，和单次共用一个计数；上一批没领完不能再开
## - 同档里按 1000 ÷ 没损坏的价值 加权（和私人商店同一条 [method CollectorInvest.goods_weight]），只动档内的相对概率
## - VAULT-02 委托寻珍：花 [constant SEEK_COST] 次机会指定一类，三件同类金色里挑一件；没有红色，也不动保底计数。
##   候选只有一两种时就给一两种，看得见的数目先摆在前面
extends RefCounted

const Invest := preload("res://core/run/roles/collector_invest.gd")
const PER_CHANCE := 2000     # 没有局外规则时用（[member MetaRules.vault_per_chance]）
const PICKS := 3
const RED_PERCENT := 5
## 连着几次没有红色，下一次必有
const PITY := 9
const BATCH := 10
const GOLD := 4
const RED := 5
const SEEK_COST := 2
## 委托能指定的大类与细类：带其中一个标签（或材质）就算。贵重品不是配件，不列
const KINDS := {
	"weapon": [&"weapon"],
	"armor": [&"armor", &"shield"],
	"trinket": [&"trinket"],
	"material": [&"material", &"crystal"],
}
const SUBS := {
	"weapon": [&"polearm", &"dagger", &"staff"],
	"armor": [&"shield"],
	"trinket": [],
	"material": [&"metal", &"wood", &"crystal", &"beast_part"],
}
const PATH_VAULT := "vault"
const PATH_AUCTION := "auction"

## 还不够换一次机会的零头
var value: int = 0
var per_chance: int = PER_CHANCE
var chances: int = 0
## 连着几次没见红色
var dry: int = 0
## 开过几次（抽签的序号）
var opened: int = 0
## 委托过几次（另一串抽签的序号，不打乱平常看货）
var sought: int = 0
var seed_value: int = 0
## 待选的闭展：[{"run": String, "total": int, "auction": int}]
var closings: Array = []
## 开出来还没领的：每行三件的 id
var rows: Array = []


#region 闭展二选一
## 一局的交付记一笔待选。空柜不记
func add_closing(run_id: String, total: int, auction: int) -> bool:
	if total <= 0 or closings.any(func(c: Dictionary) -> bool: return run_id != "" and String(c["run"]) == run_id):
		return false
	if seed_value == 0:
		seed_value = maxi(1, absi(hash("collector_vault:%s:%d" % [run_id, total])))
	closings.append({"run": run_id, "total": total, "auction": auction})
	return true


## 现在再入藏 [param total] 会变成什么：{"chances": 多几次, "left": 余多少}
func preview(total: int) -> Dictionary:
	var sum := value + maxi(0, total)
	@warning_ignore("integer_division")
	return {"chances": sum / per_chance, "left": sum % per_chance}


## 选最早那笔的去向。返回要进营地的金币（入藏 = 0），没有待选返回 -1
func settle_closing(path: String) -> int:
	if closings.is_empty() or not path in [PATH_VAULT, PATH_AUCTION]:
		return -1
	var c: Dictionary = closings.pop_front()
	if path == PATH_AUCTION:
		return int(c["auction"])
	var got := preview(int(c["total"]))
	chances += int(got["chances"])
	value = int(got["left"])
	return 0
#endregion


#region 候选
## 能进宝库的：金档 = 现在开放、进随机来源的；红档再加劣化红武（独一的红武不进）。包、食物、换钱用的金银不进
static func pool(items: ItemDatabase, rarity: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if items == null:
		return out
	for raw in items.ids():
		var d := items.get_def(raw)
		if d != null and int(d.rarity) == rarity and not d.is_bag and not d.is_bullion() and not d.is_ticket() and not d.has_tag(&"food") \
				and MetaState.keeps(d) and Invest.goods_weight(d, "", 1) > 0.0:
			out.append(StringName(raw))
	if rarity == RED:
		for id in Invest.red_goods(items):
			if not out.has(id):
				out.append(id)
	Ids.sort(out)
	return out


## 现在开不了的原因的键；空串 = 能开
func why_not(items: ItemDatabase, times: int = 1) -> String:
	if not closings.is_empty():
		return "closing"
	if not rows.is_empty():
		return "rows"
	if chances < times:
		return "chances"
	if pool(items, GOLD).size() < PICKS:
		return "gold"
	return "red" if pool(items, RED).is_empty() else ""


## 不放回地抽 [param n] 件
static func draw(items: ItemDatabase, ids: Array[StringName], n: int, rng: RandomNumberGenerator) -> Array:
	var left := ids.duplicate()
	var ws: Array[float] = []
	for id in left:
		ws.append(Invest.goods_weight(items.get_def(id), "", 1))
	var out: Array = []
	for _i in n:
		var k := MapRng.pick_index(ws, rng)
		if k < 0:
			break
		out.append(String(left[k]))
		left.remove_at(k)
		ws.remove_at(k)
	return out


## 开 [param times] 次。返回开成没有（开不了什么都不动）
func open(items: ItemDatabase, times: int = 1) -> bool:
	if times < 1 or why_not(items, times) != "":
		return false
	var gold := pool(items, GOLD)
	var red := pool(items, RED)
	for _i in times:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("collector_vault:%d:%d" % [seed_value, opened])
		var hit := rng.randi_range(1, 100) <= RED_PERCENT or dry >= PITY
		var row := draw(items, red, 1, rng) if hit else []
		row.append_array(draw(items, gold, PICKS - row.size(), rng))
		rows.append(row)
		dry = 0 if hit else dry + 1
		opened += 1
		chances -= 1
	return true


## 委托 [param kind]（可再指定细类 [param sub]）能找到的金色实物
func seek_pool(items: ItemDatabase, kind: String, sub: StringName = &"") -> Array[StringName]:
	var out: Array[StringName] = []
	if not KINDS.has(kind) or sub != &"" and not (SUBS[kind] as Array).has(sub):
		return out
	for id in pool(items, GOLD):
		var d := items.get_def(id)
		if not d.tags.has(ItemDef.VALUABLE) and (KINDS[kind] as Array).any(func(t: StringName) -> bool: return d.has_tag(t)) \
				and (sub == &"" or d.has_tag(sub)):
			out.append(id)
	return out


## 现在列得出来的类别：{大类: {"n": 候选几种, "subs": {细类: 几种}}}。大类有候选才列，细类够三种才列
func seek_kinds(items: ItemDatabase) -> Dictionary:
	var out := {}
	for kind: String in KINDS:
		var n := seek_pool(items, kind).size()
		if n <= 0:
			continue
		var subs := {}
		for sub: StringName in SUBS[kind]:
			var k := seek_pool(items, kind, sub).size()
			if k >= PICKS:
				subs[sub] = k
		out[kind] = {"n": n, "subs": subs}
	return out


## 委托不了的原因的键；空串 = 可以
func why_not_seek(items: ItemDatabase, kind: String, sub: StringName = &"") -> String:
	if not closings.is_empty():
		return "closing"
	if not rows.is_empty():
		return "rows"
	if chances < SEEK_COST:
		return "chances"
	var kinds := seek_kinds(items)
	return "" if kinds.has(kind) and (sub == &"" or (kinds[kind]["subs"] as Dictionary).has(sub)) else "none"


func seek(items: ItemDatabase, kind: String, sub: StringName = &"") -> bool:
	if why_not_seek(items, kind, sub) != "":
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("collector_seek:%d:%d" % [seed_value, sought])
	rows.append(draw(items, seek_pool(items, kind, sub), PICKS, rng))
	sought += 1
	chances -= SEEK_COST
	return true


## 领第 [param at] 行的第 [param pick] 件：进得了仓库才销掉这一行。返回领到的，领不了 null
func claim(meta: MetaState, items: ItemDatabase, at: int, pick: int) -> ItemInstance:
	if at < 0 or at >= rows.size() or pick < 0 or pick >= (rows[at] as Array).size():
		return null
	var def := items.get_def(StringName(String(rows[at][pick])))
	if def == null:
		return null
	var inst := ItemInstance.create(def, 0)
	inst.uid = meta.allocate_uid()
	if not meta.stash_item(inst):
		return null
	rows.remove_at(at)
	return inst
#endregion


## 有过往来没有（没有就不列这一页）
func known() -> bool:
	return value > 0 or chances > 0 or opened > 0 or sought > 0 or not closings.is_empty() or not rows.is_empty()


## 有几件事等着玩家（红点）
func due() -> int:
	return closings.size() + rows.size() + (chances if rows.is_empty() else 0)


#region 存读
func to_dict() -> Dictionary:
	return {"value": value, "chances": chances, "dry": dry, "opened": opened, "sought": sought, "seed": seed_value,
		"closings": closings.duplicate(true), "rows": rows.duplicate(true)}


## 老档没有 = 从零开始；坏的数收回合法范围，找不到的道具整行换不出来就丢掉那一行、退回机会
static func from_dict(raw: Variant, items: ItemDatabase, per: int = PER_CHANCE) -> RefCounted:
	var v: RefCounted = new()
	v.per_chance = maxi(1, per)
	if not raw is Dictionary:
		return v
	var d := raw as Dictionary
	var held := maxi(0, int(d.get("value", 0)))     # VAULT-02：门槛降了，旧余数超过新门槛的当场换成机会
	v.value = held % v.per_chance
	@warning_ignore("integer_division")
	v.chances = maxi(0, int(d.get("chances", 0))) + held / v.per_chance
	v.sought = maxi(0, int(d.get("sought", 0)))
	v.dry = clampi(int(d.get("dry", 0)), 0, PITY)
	v.opened = maxi(0, int(d.get("opened", 0)))
	v.seed_value = maxi(0, int(d.get("seed", 0)))
	for c in d.get("closings", []):
		if c is Dictionary and int(c.get("total", 0)) > 0:
			v.closings.append({"run": String(c.get("run", "")), "total": int(c["total"]), "auction": maxi(0, int(c.get("auction", 0)))})
	for row in d.get("rows", []):
		if row is Array and items != null:     # 退役了、有接班的换上
			row = (row as Array).map(func(id: Variant) -> String:
				var to := SaveReconcile.heir(StringName(String(id)), items) if not items.has_exact(StringName(String(id))) else &""
				return String(to) if to != &"" else String(id))
		var kept: Array = (row as Array).filter(func(id: Variant) -> bool: return items == null or items.get_def(StringName(String(id))) != null) if row is Array else []
		if kept.is_empty():
			v.chances += 1
		else:
			v.rows.append(kept.map(func(id: Variant) -> String: return String(id)))
	return v
#endregion
