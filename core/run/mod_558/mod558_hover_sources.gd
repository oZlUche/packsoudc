## MOD-558：地图悬停浮窗各段的独立状态表。地图屏悬停一个点时，浮窗可能由这几段拼成：
## base 普通说明（节点浮窗开关）、stash 地面清单、preview 行动预览（MOD-09 assist.preview）、fallback 侵蚀预告（预览没给出字时的回退）、
## hunt 已知猎手提示。这里不读界面，只按输入的状态和各段原文，独立判这一次悬停该「收 / 放手 / 显示」、出哪几段、是不是沿用旧窗。
## 各段原文由调用方从来源取（core 里能取的走 [method sources]）。只读，不改宿主。
class_name Mod558HoverSources
extends RefCounted

const HIDE := "hide"     # 整串收掉（背包 / 确认 / 暂停开着：钉住的也收）
const RELEASE := "release"     # 放手：没钉住就收，钉住了留着
const SHOW := "show"


## core 里取得到的几段原文：地面清单、预览（未换金币图的原始行；开关关 / 没路 = 空）、侵蚀预告、普通说明
static func sources(run: RunState, id: int, path: Array[int]) -> Dictionary:
	var node := run.map.get_node(id) if run != null and run.map.has_node(id) else null
	if node == null:
		return {"stash": "", "preview_raw": "", "fallback": "", "base": ""}
	var raw := ""
	if run.progress_on(Mod09Keys.PREVIEW) and not path.is_empty():
		raw = ActionPreview.lines(ActionPreview.of(run, path))
	return {"stash": NodeTooltip.stash_text(run, node), "preview_raw": raw,
		"fallback": ItemErosion.entry_warning(run, node), "base": NodeTooltip.text_for(run, run.chapter, node)}


## 独立判定。[param st]：
## blocked（背包 / 确认 / 暂停开着）、valid（悬停的是图上的点）、tips（节点浮窗开）、pv_on（预览开关）、path_n（预览路线几步）、
## preview（已换好金币图的预览字）、fallback、stash、hunt、base（各段原文）、pinned / showing（悬停前浮窗钉住 / 开着）、old（悬停前的字）
## 返回 {action, segs（按出现次序）, bb（该显示的字，沿用旧窗时 = old）, visible, reuse_old}
static func decide(st: Dictionary) -> Dictionary:
	var pinned := bool(st.get("pinned", false)) and bool(st.get("showing", false))
	var old := String(st.get("old", ""))
	if bool(st.get("blocked", false)):
		return {"action": HIDE, "segs": [] as Array[String], "bb": "", "visible": false, "reuse_old": false}
	if not bool(st.get("valid", true)):
		return _release(pinned, old)
	var segs: Array[String] = []
	var parts: Array[String] = []
	if String(st.get("stash", "")) != "":
		segs.append("stash")
		parts.append(String(st["stash"]))
	# 预览：开关开、有路、算出了字才算「预览」；否则才轮到侵蚀预告（回退，不等于预览没关）
	var pv := String(st.get("preview", "")) if bool(st.get("pv_on", false)) and int(st.get("path_n", 0)) > 0 else ""
	if pv != "":
		segs.append("preview")
		parts.append(pv)
	elif String(st.get("fallback", "")) != "":
		segs.append("fallback")
		parts.append(String(st["fallback"]))
	if String(st.get("hunt", "")) != "":
		segs.append("hunt")
		parts.append(String(st["hunt"]))
	var extra := "\n".join(parts)
	var bb := extra
	if bool(st.get("tips", false)):
		segs.push_front("base")
		bb = String(st.get("base", "")) + ("\n" + extra if extra != "" else "")
	elif extra == "":
		return _release(pinned, old)
	if pinned:
		return {"action": SHOW, "segs": segs, "bb": old, "visible": true, "reuse_old": true}
	return {"action": SHOW, "segs": segs, "bb": bb, "visible": true, "reuse_old": false}


static func _release(pinned: bool, old: String) -> Dictionary:
	if pinned:
		return {"action": RELEASE, "segs": [] as Array[String], "bb": old, "visible": true, "reuse_old": true}
	return {"action": RELEASE, "segs": [] as Array[String], "bb": "", "visible": false, "reuse_old": false}


## 悬停不该动的东西：时钟、已付步数、最近花费、钱、已知地点、路程 / 探索、随机数各流
static func snap(run: RunState) -> Dictionary:
	var tv := run.travel
	return {"clock": tv.clock.total, "paid": tv.paid_steps, "last": tv.last_cost, "at": tv.current_id,
		"arrivals": tv.arrivals.size(), "distance": tv.distance, "exploration": tv.exploration,
		"wallet": run.wallet.balance if run.wallet != null else 0,
		"rng": run.rng.to_dict() if run.rng != null else {}}
