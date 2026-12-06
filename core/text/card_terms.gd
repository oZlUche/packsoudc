## 效果牌的关键词（作者 12-05：「给带关键词的效果牌（包括质变牌）也加入悬浮窗」，尤其是额外机制）。
## 牌面（[LevelPickPanel]）、神恩区（[FavorPanel]）和顶栏小牌的悬浮窗都从这里取：一段牌面文字里有哪些词能开说明窗、各自说什么。
##
## 词从这几处来，先到先得（同名的只认第一处）：
## 1. 神的机制词（[constant MECHANICS]）：怒气、连击、白昼、黑夜、枯萎、新生、生息、大地、穹顶、支柱、基石 ——
##    说明优先取这位神核心效果的那一句（[method FaithPerk.describe]，数从数据读），没有核心效果的写死一句
## 2. 固定词条（[constant Glossary.TERMS]，`tip` 关掉的不弹）
## 3. 状态（buff 库里说明不空的：灼伤、寒冷、日光、月光……）
## 4. 能弹的标签（血肉、种子、自然……，[method Glossary.tag_terms]）
## 5. 别的神牌的名字（困兽、死斗、收割……）：说明就是那张牌的牌面文字
##
## 返回的格式同 [method Glossary.terms_in]：`[{"name", "text", "id", "style"?}]`；[method dict] 换成悬浮窗要的 `{id: {"name", "text", "style"?}}`
class_name CardTerms
extends RefCounted

## 机制词：id → {name: UiText 键, perk: 核心效果的脚本（取它的说明）, text: 没有核心效果时的说明（UiText 键）}
const MECHANICS := {
	"rage": {"name": "kw.rage", "perk": "BruteRagePerk"},
	"combo": {"name": "kw.combo", "perk": "SkillMomentumPerk"},
	"day": {"name": "kw.day", "perk": "SunCyclePerk"},
	"night": {"name": "kw.night", "perk": "SunCyclePerk"},
	"wither": {"name": "kw.wither", "perk": "NatureCyclePerk"},
	"rebirth": {"name": "kw.rebirth", "perk": "NatureCyclePerk"},
	"regrowth": {"name": "kw.regrowth", "perk": "NatureRegrowthPerk"},
	"ground": {"name": "tip.role_ground", "text": "tip.role_ground_text"},
	"dome": {"name": "tip.role_dome", "text": "tip.role_dome_text"},
	"pillar": {"name": "tip.role_pillar", "text": "tip.role_pillar_text"},
	"stone": {"name": "tip.role_stone", "text": "tip.role_stone_text"},
}
const MECH_PREFIX := "mech:"
const CARD_PREFIX := "card:"


## 机制词的名字（当前语言）
static func mechanic_name(id: String) -> String:
	return UiText.t(String(MECHANICS[id]["name"]))


## 机制词的说明：核心效果那一句（信仰库里找第一条是这个脚本的效果），找不到用写死的那句
static func mechanic_text(id: String) -> String:
	var row: Dictionary = MECHANICS[id]
	var cls := String(row.get("perk", ""))
	if cls != "":
		var defs := FaithDef.load_all()
		var fids: Array = defs.keys()
		fids.sort()
		for fid in fids:
			var def: FaithDef = defs[fid]
			for p in def.perks:
				if p != null and p.get_script() != null and p.get_script().get_global_name() == StringName(cls):
					var s := p.describe()
					if s != "":
						return s
	var key := String(row.get("text", ""))
	return UiText.t(key) if key != "" else ""


## 一段牌面文字里认得的关键词（[param level] 给了才认别的神牌的名字；[param self_id] 是这张牌自己，名字不标）
static func found_in(text: String, level: LevelModule = null, self_id: StringName = &"") -> Array:
	var extra := known(level)
	if level != null and self_id != &"":
		var own_def := level.card_def(self_id)
		var own := Names.of(own_def) if own_def != null else ""
		if own != "" and String((extra.get(own, {}) as Dictionary).get("id", "")).begins_with(CARD_PREFIX):
			extra = extra.duplicate()
			extra.erase(own)
	return Glossary.terms_in(text, extra)


## 同一帧里重复查（选牌窗一次排三张、神恩区一格一格停）不重算：语言 + 等级模块 + 帧号相同就用上回的
static var _cache_key := ""
static var _cache: Dictionary = {}


## 认得的全部词（不含固定词条，那些 [method Glossary.terms_in] 自己会认）：名字 → `{"id", "text", "style"?}`
static func known(level: LevelModule = null) -> Dictionary:
	var key := "%s|%d|%d" % [UiText.lang, level.get_instance_id() if level != null else 0, Engine.get_process_frames()]
	if key == _cache_key:
		return _cache
	var extra := {}
	for id in MECHANICS:
		var t := mechanic_text(String(id))
		if t != "":
			extra[mechanic_name(String(id))] = {"id": MECH_PREFIX + String(id), "text": t}
	var buffs := ContentLibrary.buffs()
	var bids: Array = buffs.keys()
	bids.sort()
	for bid in bids:
		var b: BuffDef = buffs[bid]
		var bname := Names.of(b)
		if bname.length() < 2 or extra.has(bname) or Glossary.term_key(bname) != "":
			continue
		if Glossary.buff_body(b).strip_edges() == "":
			continue
		extra[bname] = {"id": "buff:" + String(bid), "text": Glossary.describe_buff(b), "style": Glossary.status_style(b)}
	var tags := Glossary.tag_terms(TagRegistry.ids())
	for tname in tags:
		if not extra.has(tname) and Glossary.term_key(String(tname)) == "":
			extra[tname] = tags[tname]
	if level != null:
		for cid in level.rules().card_ids():
			if level.rules().god_of(cid) == &"" or String(level.rules().card(cid).get("upgrade_of", "")) != "":
				continue
			var cdef := level.card_def(cid)
			var cname := Names.of(cdef) if cdef != null else ""
			if cname.length() < 2 or extra.has(cname) or Glossary.term_key(cname) != "":
				continue
			var ctext := level.card_text(cid)
			if ctext != "":
				extra[cname] = {"id": CARD_PREFIX + String(cid), "text": ctext}
	_cache_key = key
	_cache = extra
	return extra


## 悬浮窗要的格式：`{id: {"name", "text", "style"?}}`
static func dict(found: Array) -> Dictionary:
	var out := {}
	for f in found:
		var d := f as Dictionary
		var e := {"name": d["name"], "text": d["text"]}
		if d.has("style"):
			e["style"] = d["style"]
		out[String(d["id"])] = e
	return out
