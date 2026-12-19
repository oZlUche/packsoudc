## MOD-602：营地与普通事件选项的耗时说明，按当前起点（累计行动、倒计时状态）现算，中英文各一份。只读：
## 选项模板与占位符取值规则（TextTemplate / TextParams）照原样用，只在独立副本里换显示参数 —— 上下文副本里的 {pass_time_actions}
## 换成实扣倒计时（几个原地耗时合计后再算），没有倒计时时把模板副本里「倒计时 −{…}」那一段换成「耗时 {…}」。原选项、原模板不动。
## 基础行动与实扣分列：耗时 = 各原地耗时 actions 之和；倒计时 = CountdownModule.spent_at 前后差，与 ActionPreview.waiting 双向核对。
class_name Mod602Text
extends RefCounted

const PARAM := "pass_time_actions"
## 模板里「倒计时 −{pass_time_actions}」那一段（中英两种写法），没有倒计时时整段换掉
const CD_SEG := {"zh": "倒计时 −{pass_time_actions}", "en": "Countdown −{pass_time_actions}"}
const TIME_SEG := {"zh": "耗时 {pass_time_actions}", "en": "Time {pass_time_actions}"}
## 分列的说明行（耗时用行动预览已有的「耗时」一词）
const WORDS := {
	"zh": {"time": "耗时 %d", "cd": "倒计时 −%d", "extra": "（多扣 %d）", "sep": " · ", "then": "之后另算：%s", "join": "、", "paused": "倒计时暂停"},
	"en": {"time": "Time %d", "cd": "Countdown −%d", "extra": " (+%d extra)", "sep": " · ", "then": "Then: %s", "join": ", ", "paused": "Countdown paused"},
}
## 之后另算的后果（不写成确定扣时）
const FOLLOW := {
	"NextEvent": {"zh": "接下一个事件", "en": "another event"}, "NextEventRandom": {"zh": "随机接下一个事件", "en": "a random event"},
	"OpenSearch": {"zh": "开搜索", "en": "a search"}, "StartBattle": {"zh": "开战", "en": "a battle"}, "HunterFight": {"zh": "和猎手打", "en": "a hunter fight"},
	"OpenShop": {"zh": "开店", "en": "a shop"}, "OpenAltar": {"zh": "开神坛", "en": "the altar"}, "OpenForge": {"zh": "开铸炉", "en": "the forge"},
	"OpenSafe": {"zh": "开保险箱", "en": "a safe"}, "Teleport": {"zh": "传送", "en": "a teleport"},
}


## 选项原始耗时：{base, first, count, follow[类名]}
static func parts(opt: EventOption) -> Dictionary:
	var base := 0
	var first := -1
	var count := 0
	var follow: Array[String] = []
	if opt != null:
		for o in opt.outcomes:
			if o is PassTime:
				var a := maxi(0, (o as PassTime).actions)
				base += a
				count += 1
				if first < 0:
					first = a
			else:
				var cls := _cls(o)
				if FOLLOW.has(cls) and not follow.has(cls):
					follow.append(cls)
	return {"base": base, "first": maxi(0, first), "count": count, "follow": follow}


static func _cls(o: Object) -> String:
	var s: Script = o.get_script() if o != null else null
	return String(s.get_global_name()) if s != null else ""


## 同一起点要是现在原地耗 [param n]：{base, has_cd, countdown（无 -1）, extra, preview, preview_cd, preview_actions, agree}
## countdown 按 spent_at 前后差；preview 是 ActionPreview.waiting；agree = 两条路得数一致（无倒计时时预览也报 -1）
static func cost(run: RunState, n: int) -> Dictionary:
	var out := {"base": n, "has_cd": false, "countdown": -1, "extra": 0, "preview": {}, "preview_cd": -1, "preview_actions": 0, "agree": true}
	if run == null or run.travel == null or run.travel.clock == null or n <= 0:
		return out
	var total := run.travel.clock.total
	var cd := CountdownModule.of(run)
	if cd != null and cd.has_countdown():
		out["has_cd"] = true
		out["countdown"] = cd.spent_at(total + n) - cd.spent_at(total)
		out["extra"] = int(out["countdown"]) - n
	var pv := ActionPreview.waiting(run, n)
	out["preview"] = pv
	if not pv.is_empty():
		out["preview_cd"] = int(pv.get(ActionPreview.COUNTDOWN, -1))
		out["preview_actions"] = int(pv.get(ActionPreview.ACTIONS, 0))
		out["agree"] = int(out["preview_cd"]) == int(out["countdown"]) and int(out["preview_actions"]) == n
	return out


## 分列说明行：耗时 N · 倒计时 −M（多扣 k）；无倒计时只列耗时；之后另算的另起一段
static func line(c: Dictionary, follow: Array, lang: String) -> String:
	var w: Dictionary = WORDS[lang if WORDS.has(lang) else "zh"]
	var bits: Array[String] = []
	if int(c["base"]) > 0:
		bits.append(String(w["time"]) % int(c["base"]))
		if bool(c["has_cd"]):
			var s := String(w["cd"]) % int(c["countdown"])
			if int(c["extra"]) > 0:
				s += String(w["extra"]) % int(c["extra"])
			bits.append(s)
	if not follow.is_empty():
		var names: Array[String] = []
		for f in follow:
			names.append(String((FOLLOW.get(String(f), {}) as Dictionary).get(lang, String(f))))
		bits.append(String(w["then"]) % String(w["join"]).join(names))
	return String(w["sep"]).join(bits)


## 选项文字的副本：模板按 [param lang] 取（Names.pick），上下文是 [param ctx] 的副本，只换 {pass_time_actions}。
## 返回 {text, template, params, swapped（换没换）, segment（无倒计时时换段没换上）}
static func label(opt: EventOption, ctx: Dictionary, c: Dictionary, lang: String) -> Dictionary:
	var tpl := opt.label_for(lang) if opt != null else ""
	var params := ctx.duplicate()
	var swapped := false
	var segment := false
	if opt != null and int(c["base"]) > 0 and tpl.contains("{" + PARAM):
		if bool(c["has_cd"]):
			params[PARAM] = int(c["countdown"])
		else:
			var from := String(CD_SEG.get(lang, CD_SEG["zh"]))
			if tpl.contains(from):
				tpl = tpl.replace(from, String(TIME_SEG.get(lang, TIME_SEG["zh"])))
				segment = true
			params[PARAM] = int(c["base"])
		swapped = int(params[PARAM]) != int(ctx.get(PARAM, -1)) or segment
	return {"text": TextTemplate.plain(tpl, params), "template": tpl, "params": params, "swapped": swapped, "segment": segment}


## 原文（宿主同一条路）：[param lang] 的模板、上下文原样
static func original(opt: EventOption, ctx: Dictionary, lang: String) -> String:
	return TextTemplate.plain(opt.label_for(lang), ctx) if opt != null else ""


## 文字里看得见的数：「倒计时 −N」/「Countdown −N」/「耗时 N」/「Time N」→ {cd:[], time:[]}（样式码先剥）
static func numbers(text: String) -> Dictionary:
	var plain := RegEx.create_from_string("\\[[^\\]]*\\]").sub(text, "", true)
	var out := {"cd": [] as Array[int], "time": [] as Array[int]}
	for m in RegEx.create_from_string("(?:倒计时|Countdown)\\s*[−\\-]\\s*(\\d+)").search_all(plain):
		(out["cd"] as Array[int]).append(int(m.get_string(1)))
	for m in RegEx.create_from_string("(?:耗时|Time)\\s+(\\d+)").search_all(plain):
		(out["time"] as Array[int]).append(int(m.get_string(1)))
	return out


## 一行字在 [param width] 宽、[param px] 号下排几行、最宽多少（宽 ≤ 0 = 不折行）
static func measure(font: Font, text: String, px: int, width: float) -> Dictionary:
	if font == null:
		return {"lines": -1, "w": 0.0}
	var one := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var lines := 1
	if width > 0.0:
		var sz := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, px)
		var lh := font.get_height(px)
		lines = maxi(1, roundi(sz.y / lh)) if lh > 0.0 else 1
	return {"lines": lines, "w": one.x}


## 事件选项按钮的缩字规则（宿主 _fit_option：一行，从原字号往下缩到放得下，最小 [param floor_px]，还放不下就裁）：{px, clipped}
static func fit_one_line(font: Font, text: String, base_px: int, room: float, floor_px: int = 14) -> Dictionary:
	var px := base_px
	if font == null or room <= 0.0:
		return {"px": px, "clipped": false, "w": 0.0}
	while px > floor_px and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	var w := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return {"px": px, "clipped": w > room, "w": w}
