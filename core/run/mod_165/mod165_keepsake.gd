## MOD-165：章节纪念物取得、原能力资格与地图提示显示许可三层分开（候选；正式入口由一线接）。
##
## 持有事实 = 局外 keepsakes（只由原 _grant_keepsakes / skip_prologue 写）；能力资格 = 原 has_ability 的判断
## （持有且道具定义的 keepsake_abilities 写了这项）；显示许可 = 候选键 assist.node_tooltips，只管地图节点浮窗显不显示。
## 关显示许可不擦已得物、不影响其他能力、不改教程固定奖励；本卡从不往 keepsakes 里加东西。
class_name Mod165Keepsake
extends RefCounted

const KEY := "assist.node_tooltips"
const TOOLTIPS := &"node_tooltips"

const WHY_ON := ""
const WHY_OFF := "off"
const WHY_BAD := "bad_value"
const WHY_NO_RUN := "no_run"
const WHY_NOT_HELD := "not_held"

const SRC_PREVIEW := "preview"      # 设置里的作者预览（原逻辑最先看）
const SRC_ABILITY := "ability"      # 持有带 node_tooltips 的纪念物
const SRC_CHAPTER := "chapter"      # 章节自己的 node_tooltips 开关
const SRC_NONE := ""


## 显示许可：{on, why}。缺 = 开；false = 关；非布尔 = 只停这一项
static func allow(cfg: Variant = {}) -> Dictionary:
	var c: Dictionary = cfg if cfg is Dictionary else {}
	if not c.has(KEY):
		return {"on": true, "why": WHY_ON}
	if not (c[KEY] is bool):
		return {"on": false, "why": WHY_BAD}
	return {"on": bool(c[KEY]), "why": WHY_ON if c[KEY] else WHY_OFF}


## 持有事实：[{id, def, abilities, from}]，按局外记录顺序；def = 道具库里找得到；from = 哪些章节的 starting_keepsakes 发它
static func held(flow: GameFlow) -> Array:
	var out: Array = []
	if flow == null or flow.meta == null:
		return out
	for id in flow.meta.keepsakes:
		var def := flow.items.get_def(id) if flow.items != null else null
		var from: Array = []
		for c in flow.chapters:
			if c != null and c.starting_keepsakes.has(id):
				from.append(String(c.id))
		out.append({"id": String(id), "def": def != null, "abilities": (def.keepsake_abilities.map(func(x): return String(x)) if def != null else []), "from": from})
	return out


## 能力集合：{能力: [给它的纪念物 id]}（与原 has_ability 同判断：持有 + 定义写了）
static func abilities(flow: GameFlow) -> Dictionary:
	var out := {}
	for row in held(flow):
		for a in row["abilities"]:
			if not out.has(a):
				out[a] = []
			(out[a] as Array).append(row["id"])
	return out


static func has(flow: GameFlow, tag: StringName) -> bool:
	return abilities(flow).has(String(tag))


## 地图节点浮窗：{show, source, why}。先按原 tooltips_enabled 的顺序找来源，再看显示许可；
## 作者预览设置不受许可约束（开发期看效果用）
static func tooltips(flow: GameFlow, cfg: Variant = {}) -> Dictionary:
	if flow == null or flow.run == null:
		return {"show": false, "source": SRC_NONE, "why": WHY_NO_RUN}
	if flow.settings != null and flow.settings.node_tooltips_preview:
		return {"show": true, "source": SRC_PREVIEW, "why": WHY_ON}
	var src := SRC_NONE
	if has(flow, TOOLTIPS):
		src = SRC_ABILITY
	elif flow.run.chapter != null and flow.run.chapter.node_tooltips:
		src = SRC_CHAPTER
	if src == SRC_NONE:
		return {"show": false, "source": SRC_NONE, "why": WHY_NOT_HELD}
	var a := allow(cfg)
	return {"show": bool(a["on"]), "source": src, "why": String(a["why"])}


## 开局发放的只读预演：[{id, def, held, grant, notify_tooltips}]；不写局外、不攒通知
static func grant_preview(flow: GameFlow, chapter: ChapterDef) -> Array:
	var out: Array = []
	if flow == null or flow.meta == null or chapter == null:
		return out
	var seen := {}
	for id in chapter.starting_keepsakes:
		var def := flow.items.get_def(id) if flow.items != null else null
		var have := flow.meta.keepsakes.has(id) or seen.has(id)
		out.append({"id": String(id), "def": def != null, "held": have, "grant": def != null and not have and id != &"",
			"notify_tooltips": def != null and def.keepsake_abilities.has(TOOLTIPS)})
		seen[id] = true
	return out


## 待取通知条数（只看不取）
static func pending_notes(flow: GameFlow) -> int:
	return flow._notes.size() if flow != null else 0


## 调一次原 _grant_keepsakes，核对预演：{got, notes, preview, matches}
static func grant(flow: GameFlow, chapter: ChapterDef) -> Dictionary:
	var pre := grant_preview(flow, chapter)
	if flow == null:
		return {"got": [], "notes": 0, "preview": pre, "matches": pre.is_empty()}
	var n0 := pending_notes(flow)
	var got: Array = flow._grant_keepsakes(chapter).map(func(d: ItemDef) -> String: return String(d.id))
	var want: Array = pre.filter(func(r): return r["grant"]).map(func(r): return r["id"])
	var notes := pending_notes(flow) - n0
	return {"got": got, "notes": notes, "preview": pre, "matches": got == want and notes == want.size()}
