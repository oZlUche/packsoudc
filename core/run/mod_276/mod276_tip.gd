## MOD-276：地图浮窗的模板来源与敌情可见，只读。
##
## [method view] 按原优先级（节点自带 → 章节自定义 → 内置默认，搜索点再按种类换句）说明这一点用哪份模板，
## 给出渲染好的文字与「能否展示敌方棋盘」。敌情可见只读已有的已见集合（与 MOD-147 同一份 intel_seen），
## 不重算、不写入，所以不会顺手揭示；未见时走原「敌情不明」那一路，节点自带的战斗占位也不渲染。
## 每份结果带 stamp：换点、切语言、重读之后用 [method still_valid] 判旧。
class_name Mod276Tip
extends RefCounted

const K := preload("res://core/run/mod_276/mod276_keys.gd")


## 已有侦察结论：看得见吗（不触发揭示）。pending = 站的点变了、原版下次问的时候会再揭示一圈
static func intel_of(run: RunState, node: MapNode) -> Dictionary:
	var has_enemy := node != null and EnemyKit.has_enemy(node.content)
	if run == null or node == null or not has_enemy:
		return {"has_enemy": has_enemy, "seen": true, "why": "no_enemy" if node != null else "no_node", "pending": false}
	if run.difficulty == null or run.difficulty.intel_range <= 0 or (run.chapter != null and run.chapter.profile != &""):
		return {"has_enemy": true, "seen": true, "why": "open", "pending": false}
	var pending: bool = run.travel != null and run.map != null and run.travel.current_id >= 0 and run.travel.current_id != run._intel_at
	return {"has_enemy": true, "seen": run.intel_seen.has(node.id), "why": "seen" if run.intel_seen.has(node.id) else "unseen", "pending": pending}


## 模板从哪来：{source: node|chapter|default|kind, category, template}
static func source_of(chapter: ChapterDef, node: MapNode) -> Dictionary:
	var cat := NodeTooltip.category_of(node)
	var src := "default"
	if node != null and String(node.content.get("tooltip", "")) != "":
		src = "node"
	elif chapter != null and chapter.tooltip_mode == "custom" and chapter.tooltip_texts.has(cat):
		src = "chapter"
	var tpl := NodeTooltip.template_for(chapter, node)
	if cat == "search" and node != null:
		var key := "node.hint.search_resource" if ResourceNodes.is_resource(node) else "node.hint.search_%s" % String(node.content.get("search_kind", ""))
		if UiText.TEXT.has(key) and tpl == NodeTooltip.default_for("search"):
			src = "kind"
	return {"source": src, "category": cat, "template": tpl}


## 一个点的浮窗说明。开关关了只给 {on: false, why}
static func view(run: RunState, chapter: ChapterDef, node: MapNode, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var intel := intel_of(run, node)
	var hidden: bool = bool(intel["has_enemy"]) and not bool(intel["seen"])
	var src := source_of(chapter, node)
	var text := ""
	if hidden:
		text = NodeTooltip._countdown_line(run, node, NodeTooltip._guard_line(run, node, TextTemplate.render(UiText.t("node.tip.unknown_enemy"), TextTemplate.context_for(run, null))))
	elif node != null:
		text = _render_quiet(run, chapter, node)
	var out := {
		"on": true, "why": k["why"],
		"node": node.id if node != null else -1,
		"category": src["category"],
		"source": "hidden" if hidden else src["source"],
		"template": "" if hidden else src["template"],
		"hidden": hidden, "intel": intel,
		"board": bool(intel["has_enemy"]) and not hidden,
		"text": text, "lang": UiText.lang,
	}
	out["stamp"] = stamp_of(run, chapter, node)
	return out


## 原 text_for 会问一次 intel_visible，站的点变了就顺手揭示一圈。这里先把「上次揭示在哪」对齐脚下，渲染完原样放回：
## 只拿已经看见的结论，已见集合不变。
static func _render_quiet(run: RunState, chapter: ChapterDef, node: MapNode) -> String:
	if run == null:
		return NodeTooltip.text_for(run, chapter, node)
	var was: int = run._intel_at
	if run.travel != null:
		run._intel_at = run.travel.current_id
	var text := NodeTooltip.text_for(run, chapter, node)
	run._intel_at = was
	return text


## 判旧用：语言、点、用过没、看得见没、模板来源、敌人与装备、章节模板方式
static func stamp_of(run: RunState, chapter: ChapterDef, node: MapNode) -> String:
	if node == null:
		return "%s@none" % UiText.lang
	var intel := intel_of(run, node)
	var foe := "%s|%s" % [String(node.content.get("enemy", "")), String(node.content.get("title", "")) + JSON.stringify(node.content.get("items", []))]
	return "%s@%d@%s@%s@%s@%s@%s@%s" % [UiText.lang, node.id, str(node.is_visited()), str(intel["seen"]), String(node.content.get("tooltip", "")), chapter.tooltip_mode if chapter != null else "", foe, str(run.travel.current_id if run != null and run.travel != null else -1)]


static func still_valid(run: RunState, chapter: ChapterDef, node: MapNode, old: Dictionary) -> bool:
	return bool(old.get("on", false)) and String(old.get("stamp", "")) == stamp_of(run, chapter, node)
