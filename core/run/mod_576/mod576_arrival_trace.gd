## MOD-576：自然升级时选牌与进点界面的先后。只读：记一步前后的经验、等级、欠选，按一步的结果分类；再按逐帧记录判先后。
## 不加经验、不写地图屏的进点欠选、不发换屏信号：数据都由调用方从真实路线上取来
class_name Mod576ArrivalTrace
extends RefCounted

## 一步的分类
const SAME := &"same"          # 本步新升 + 点上有界面：要找的自然样例（先后看 [method outcome]）
const LEVEL_ONLY := &"level"   # 本步新升，点上没有界面（选牌直接在地图上弹）
const SCREEN_ONLY := &"screen" # 点上有界面，本步没升
const OLD_OWED := &"old"       # 点上有界面，本步没升，但还欠着旧选牌（不拦界面）
const PLAIN := &"plain"        # 都没有


## 等级模块此刻的读数
static func snap(lv: LevelModule) -> Dictionary:
	if lv == null:
		return {"xp": 0.0, "level": 0, "pending": 0, "depth": -1, "hist": 0}
	return {"xp": snappedf(lv.xp, 0.01), "level": lv.level(), "pending": lv.pending(), "depth": lv.depth_reached, "hist": lv.history.size()}


## 这一步加的经验，按来源分（[param lv] 的 history 从 [param before] 记下的条数往后）
static func gained(lv: LevelModule, before: Dictionary) -> Dictionary:
	var out := {}
	if lv == null:
		return out
	for i in range(int(before.get("hist", 0)), lv.history.size()):
		var h: Dictionary = lv.history[i]
		var src := String(h.get("source", ""))
		out[src] = snappedf(float(out.get(src, 0.0)) + float(h.get("gained", 0.0)), 0.01)
	return out


## 一步的分类。[param has_screen] = 流程换到了点上的界面（压着等也算）
static func classify(before: Dictionary, after: Dictionary, has_screen: bool) -> StringName:
	var rose := int(after.get("level", 0)) > int(before.get("level", 0))
	if rose and has_screen:
		return SAME
	if rose and not has_screen:
		return LEVEL_ONLY
	if has_screen and int(before.get("pending", 0)) > 0:
		return OLD_OWED
	if has_screen:
		return SCREEN_ONLY
	return PLAIN


## 走完那一刻（或某一帧）的样子：held = 界面压着、选牌是为这一步弹的；both = 选牌和界面同时开着；
## screen_first = 界面开了、没有选牌；pick_wait = 选牌开着、界面压着但不是为这步弹的；moving = 还压着、选牌没弹（棋子没站定）
static func outcome(held: bool, pick: bool, arrival: bool, overlay_open: bool) -> StringName:
	if held and pick and arrival:
		return &"held"
	if pick and overlay_open:
		return &"both"
	if overlay_open:
		return &"screen_first"
	if held and pick:
		return &"pick_wait"
	if held:
		return &"moving"
	return &"pick_only" if pick else &"none"


## 逐帧记录判先后（从走这一步那一帧起）。每帧 {f, held, pick, overlay, shows}：
## held = 界面压着；pick = 选牌开着；overlay = 叠层（空 = 没开）；shows = 到这一帧为止这一屏开了几次。
## 要的先后：选牌先开、界面压着；选牌收了界面才开；这一屏只开一次
## 返回 [对不对, 问题列表]
static func judge(frames: Array) -> Array:
	var bad: Array[String] = []
	var seen_pick := false
	var pick_gone_at := -1
	var shown_at := -1
	var both: Array[int] = []
	for fr in frames:
		var f := int(fr.get("f", 0))
		var overlay := String(fr.get("overlay", ""))
		if bool(fr.get("pick", false)):
			seen_pick = true
			if overlay != "":
				both.append(f)
		elif seen_pick and pick_gone_at < 0:
			pick_gone_at = f
		if overlay != "" and shown_at < 0:
			shown_at = f
		if int(fr.get("shows", 0)) > 1:
			bad.append("第 %d 帧：这一屏开了 %d 次" % [f, int(fr.get("shows", 0))])
		if bool(fr.get("held", false)) and overlay != "":
			bad.append("第 %d 帧：压着又开着" % f)
	if not both.is_empty():
		bad.append("选牌和界面同时开着 %d 帧（第 %d–%d 帧）" % [both.size(), both[0], both[both.size() - 1]])
	if not seen_pick:
		bad.append("没见到选牌")
	if shown_at < 0:
		bad.append("界面一直没开")
	elif pick_gone_at >= 0 and shown_at < pick_gone_at:
		bad.append("界面（第 %d 帧）比选牌收起（第 %d 帧）早" % [shown_at, pick_gone_at])
	return [bad.is_empty(), bad]
