## MOD-639 核查：悬停的路线不变时，背包里换走、拿走或调位置之后，地图浮窗的行动预告（[ActionPreview]）跟不跟着变。
## 只读：原提示照 [method ActionPreview.of] 原样算；副本按「现在背包里的合格道具」重算道具那两项 ——
## 进阶九的 [ErodeItemLayer] 走进来时只在 [method ItemErosion.eligible] 的随身道具里等权挑一件，没有就什么也不做；
## 挑中的那件到上限就永久损毁。原提示不看背包，副本看。两者分开放，不改原提示、不改真实结算。
## 不推进侵蚀、不抽随机数、不动物品：[method fingerprint] 给调用方前后对照。
class_name Mod639HoverCheck
extends RefCounted

const BAG_NONE := "none"     # 没有合格道具：真走一步什么也不侵蚀
const BAG_LAYER := "layer"     # 有合格道具，都还差两层以上
const BAG_MAYBE_BREAK := "maybe_break"     # 有一部分差一层：挑中那件就毁
const BAG_SURE_BREAK := "sure_break"     # 全都差一层：挑中哪件都毁


## 现在背包里能被侵蚀的道具（和 [method ErodeItemLayer.apply] 同一个取法）
static func candidates(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if run == null or run.board == null:
		return out
	for inst in run.board.items():
		if ItemErosion.eligible(inst):
			out.append(inst)
	return out


## 背包里合格道具的情况：件数、差一层就毁的件数、档位
static func bag_fact(run: RunState) -> Dictionary:
	var c := candidates(run)
	var near := 0
	var uids: Array[int] = []
	for inst in c:
		uids.append(inst.uid)
		if ItemErosion.count(inst) + 1 >= ItemErosion.limit(inst):
			near += 1
	uids.sort()
	var kind := BAG_NONE
	if not c.is_empty():
		kind = BAG_SURE_BREAK if near == c.size() else (BAG_MAYBE_BREAK if near > 0 else BAG_LAYER)
	return {"eligible": c.size(), "near_full": near, "uids": uids, "kind": kind}


## 原提示 + 按现在背包重算的副本。[param path] 是地图屏 `preview_path` 给的那条路
static func copy(run: RunState, path: Array[int]) -> Dictionary:
	if run == null or run.travel == null or path.is_empty():
		return {"raw": {}, "bag": {}, "fact": bag_fact(run), "raw_text": "", "bag_text": "", "same": true}
	var raw := ActionPreview.of(run, path)
	var fact := bag_fact(run)
	var bag := raw.duplicate(true)
	var layer := int(raw.get(ActionPreview.ITEM_LAYER, 0))
	if layer > 0:
		match String(fact["kind"]):
			BAG_NONE:
				bag[ActionPreview.ITEM_LAYER] = 0
			BAG_SURE_BREAK:
				bag[ActionPreview.ITEM_LOSS] = maxi(int(bag[ActionPreview.ITEM_LOSS]), layer)
			BAG_MAYBE_BREAK:
				bag[ActionPreview.ITEM_LOSS] = maxi(int(bag[ActionPreview.ITEM_LOSS]), 1)
	var raw_text := ActionPreview.lines(raw)
	var bag_text := ActionPreview.lines(bag)
	return {"raw": raw, "bag": bag, "fact": fact, "raw_text": raw_text, "bag_text": bag_text, "same": raw_text == bag_text}


## 只比道具两项与负重两项：原提示与副本哪几项不同
static func diff(c: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var raw: Dictionary = c.get("raw", {})
	var bag: Dictionary = c.get("bag", {})
	for k in [ActionPreview.ITEM_LAYER, ActionPreview.ITEM_LOSS, ActionPreview.LOAD_MULT, ActionPreview.LOAD_ROOM]:
		if int(raw.get(k, 0)) != int(bag.get(k, 0)):
			out.append("%s %d→%d" % [k, int(raw.get(k, 0)), int(bag.get(k, 0))])
	return out


## 前后对照用：随机数、背包（位置、朝向、侵蚀层）、当前点地上有哪几件、体力、金币、行动时钟、侵蚀档与下一次推进
static func fingerprint(run: RunState) -> String:
	if run == null:
		return ""
	var f: ErosionField = run.travel.erosion if run.travel != null else null
	var parts := {
		"rng": run.rng.to_dict() if run.rng != null else {},
		"board": run.board.to_dict() if run.board != null else {},
		"storage": _uids(run.storage.items()) if run.storage != null else [],     # 地上只比有哪几件：落地动画会改落点
		"vit": run.vitality.current if run.vitality != null else -1,
		"coin": run.wallet.balance if run.wallet != null else -1,
		"clock": run.travel.clock.total if run.travel != null and run.travel.clock != null else -1,
		"at": run.travel.current_id if run.travel != null else -1,
		"bands": f.eroded_bands if f != null else -1,
		"next": f.next_at_action if f != null else -1,
	}
	return str(parts).sha256_text()


static func _uids(list: Array) -> Array[int]:
	var out: Array[int] = []
	for inst in list:
		out.append((inst as ItemInstance).uid)
	out.sort()
	return out
