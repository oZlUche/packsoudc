## 455（作者 2026-12-05）：说明用词规范。规则文本、百科与教程里不再出现口语或旧叫法；
## 台词、事件剧情、NPC 这类叙事文本不查（人说话本来就口语）。词表见 docs/reports/455-description-wording-standard.md
extends RefCounted

## 禁用词 → 标准写法（只用于报错信息）
const BANNED := {
	"掉血": "失去生命", "扣血": "失去生命", "回血": "恢复 / 生命回复", "满血": "生命全满", "血量": "生命",
	"回耐力": "耐力回复", "回法力": "法力回复", "耗耐力": "耐力消耗", "耗法力": "法力消耗", "花耐力": "消耗耐力",
	"攻速": "急速", "出手速度": "急速", "生命值": "生命", "最大生命": "生命上限", "BOSS": "首领",
	"灼烧": "【灼伤】", "火伤": "火焰伤害", "毒伤": "毒素伤害", "吃格挡": "受格挡影响", "吃护甲": "受护甲影响",
	"吃庇护": "受庇护影响", "吃乘区": "受乘区影响", "挨打": "受到攻击", "打中": "命中", "掉光": "层数归零",
	"回满": "达到上限", "扣体力": "失去体力", "回体力": "恢复体力", "进入战斗时": "开战时", "护盾": "庇护 / 格挡",
	"护甲上限": "护甲", "回气": "耐力回复",
}
## 查这些作者数据目录里的全部字符串
const KINDS: Array[String] = ["help_pages", "coach", "reactions", "damage_types", "tags", "difficulties", "techs",
	"characters", "belt_skills", "achievements", "rule_parts"]
## 只查这些字段（名字是作者起的，另说；说明 description 是作者写的道具说明，不在 items 里查）
const FIELDS_BY_KIND := {"faiths": ["core_line"], "run_buffs": ["description"], "buffs": ["description"]}


static func _strings(v: Variant, out: Array[String]) -> void:
	if v is String:
		out.append(v)
	elif v is Dictionary:
		for k in v:
			if String(k) in ["en", "texts", "aliases"]:     # 英文不查；别名只给搜索用、不显示，正该收玩家的口语叫法
				continue
			_strings(v[k], out)
	elif v is Array:
		for x in v:
			_strings(x, out)


static func _hits(where: String, text: String, bad: Array[String]) -> void:
	var s := text.replace("消耗耐力", "").replace("消耗法力", "")     # 「消耗耐力」是标准写法，别误认成「耗耐力」
	for w in BANNED:
		if s.contains(w):
			bad.append("%s：「%s」→ %s" % [where, w, BANNED[w]])


static func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


static func run_rule_and_help_texts(t: TestCase) -> void:
	t.begin("455 · 规则文本、百科与教程不出现口语或旧叫法（台词、剧情不查）")
	var bad: Array[String] = []
	var root := "res://data/authoring/"
	for kind in KINDS:
		for f in DirAccess.get_files_at(root + kind):
			if not f.ends_with(".json"):
				continue
			var out: Array[String] = []
			_strings(_json(root + kind + "/" + f), out)
			for s in out:
				_hits(kind + "/" + f, s, bad)
	for kind in FIELDS_BY_KIND:
		for f in DirAccess.get_files_at(root + kind):
			if not f.ends_with(".json"):
				continue
			var d: Variant = _json(root + kind + "/" + f)
			if d is Dictionary:
				for field in FIELDS_BY_KIND[kind]:
					_hits(kind + "/" + f, String((d as Dictionary).get(field, "")), bad)
	for f in DirAccess.get_files_at(root + "events"):
		if f.begins_with("tut") and f.ends_with(".json"):     # 只查教程事件：别的事件是剧情
			var out: Array[String] = []
			_strings(_json(root + "events/" + f), out)
			for s in out:
				_hits("events/" + f, s, bad)
	# 界面文字：UiText 表里的中文
	for key in UiText.TEXT:
		var entry: Variant = UiText.TEXT[key]
		if entry is Dictionary and (entry as Dictionary).has("zh"):
			_hits("UiText " + String(key), String(entry["zh"]), bad)
	# 词条、属性名
	for name in Glossary.TERMS:
		_hits("词条「%s」" % name, String(name) + String(Glossary.TERMS[name].get("text", "")), bad)
	for key in Glossary.STAT_NAMES:
		_hits("属性名 " + String(key), String(Glossary.STAT_NAMES[key]["zh"]), bad)
	for key in Glossary.SENTENCE_NAMES:
		_hits("句中属性名 " + String(key), String(Glossary.SENTENCE_NAMES[key]["zh"]), bad)
	t.eq(bad, [] as Array[String], "没有禁用词")
	# 乘号写 ×，不写 *
	var star: Array[String] = []
	for key in UiText.TEXT:
		var entry: Variant = UiText.TEXT[key]
		if entry is Dictionary and String((entry as Dictionary).get("zh", "")).contains("*"):
			star.append(String(key))
	t.eq(star, [] as Array[String], "乘号写 ×")
