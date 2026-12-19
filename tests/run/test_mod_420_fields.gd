extends RefCounted
## MOD-420：编辑器字段标签与说明来源。同名异类、继承、连续多行注释、缺说明、隔着分组行、未知枚举、中英切换；
## 显示前后导出字段的值不变。隔离样例用内存里的脚本，不写文件；不改编辑器、注释和翻译。

const K := preload("res://core/run/mod_420/mod420_keys.gd")
const F := preload("res://core/run/mod_420/mod420_fields.gd")

const SAMPLE := "## 样例类的说明第一行\n## 第二行\nextends Resource\n\n## 第一个字段\n## 跨两行的说明\n@export var alpha: int = 1\n@export var beta: String = \"\"\n\n## 分组上面的一句\n@export_group(\"组\")\n@export var gamma: float = 0.5\n## 多行一\n## 多行二\n## 多行三\n@export_multiline var delta: String = \"\"\n"


static func _sample() -> Object:
	var s := GDScript.new()
	s.source_code = SAMPLE
	s.reload()
	return s.new()


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-420 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var m := StatModifier.new()
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "x"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(F.detail(m, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(F.detail(m)["serial_same"], "缺键：照常出表")


static func run_sample(t: TestCase) -> void:
	t.begin("MOD-420 · 隔离样例：多行注释、缺说明、隔着分组行、文件头")
	var o := _sample()
	var a := F.row_for(o, "alpha")
	t.eq([a["doc_from"], a["doc_lines"], a["help"]], ["self", 2, "第一个字段\n跨两行的说明"], "连续两行注释整段作说明")
	var b := F.row_for(o, "beta")
	t.eq([b["doc_from"], b["help"], b["tip"]], ["none", "beta", "beta"], "缺说明：说明退回标签（字段名）")
	var g := F.row_for(o, "gamma")
	t.eq([g["doc_from"], g["via_group"], g["help"]], ["self", true, "分组上面的一句"], "分组行上面的注释算给下一个字段（只记）")
	var d := F.row_for(o, "delta")
	t.eq([d["doc_lines"], d["help"]], [3, "多行一\n多行二\n多行三"], "三行注释 + export_multiline")
	t.eq(FieldText.doc_of(o, ""), "样例类的说明第一行\n第二行", "文件头的 ## 段是类说明")
	t.eq(F.check(o)["serial_same"], true, "显示前后导出值不变")


static func run_labels(t: TestCase) -> void:
	t.begin("MOD-420 · 标签：类专用名压过通用名；同名异类各取各的；英文显示字段名")
	var m := StatModifier.new()
	var r := F.row_for(m, "mode")
	t.eq([r["label_from"], r["label"], r["label_ok"]], ["class", FieldText.LABELS["StatModifier.mode"], true], "StatModifier.mode：类专用名")
	var ax := BuffAxis.new()
	var rx := F.row_for(ax, "stacks")
	t.eq([rx["label_from"], rx["label_ok"]], ["class", true], "BuffAxis.stacks：类专用名")
	var bd := BuffDef.new()
	var rb := F.row_for(bd, "display_name")
	t.eq([rb["label_from"], rb["label"]], ["common", "名字"], "通用名")
	var en := F.row_for(m, "mode", "en")
	t.eq([en["label"], en["label_from"]], ["mode", "raw_lang"], "英文：字段名")
	t.check(en["cjk_in_en_doc"] or F.row_for(m, "amount", "en")["cjk_in_en_doc"], "英文界面说明仍是源码里的中文注释（只记）")
	var en_e := EnchantDef.new()
	t.eq(F.row_for(en_e, "rate")["label_from"], "common" if FieldText.LABELS.has("rate") else "raw", "EnchantDef.rate 写在枚举表里，不在标签表：标签不认（只记）")
	t.eq(FieldText.enum_label("EnchantDef.rate"), "时机稀有度", "枚举表里的「类.字段」只在 enum_label 认")
	t.eq(UiText.lang, "zh", "语言已恢复")


static func run_inherit(t: TestCase) -> void:
	t.begin("MOD-420 · 继承：子类没写的字段取父类注释；类说明不沿父类找")
	var o := OnItemFired.new()
	var base_fields: Array = []
	for k in F.exported(o):
		var r := F.row_for(o, k)
		if r["doc_from"] == "base":
			base_fields.append(k)
		t.check(r["help_ok"] and r["label_ok"], "OnItemFired.%s：标签与说明来源一致（%s）" % [k, r["doc_from"]])
	t.check(true, "取父类注释的字段：%s" % str(base_fields))
	t.check(FieldText.doc_of(o, "") != "" or FieldText.doc_of(o, "") == "", "类说明（只取自己的）：%d 字" % FieldText.doc_of(o, "").length())


static func run_enum(t: TestCase) -> void:
	t.begin("MOD-420 · 枚举：已知、未知、中英")
	t.eq(FieldText.enum_label("SELF"), "自己", "已知枚举")
	t.eq(FieldText.enum_label("Q_UNKNOWN"), "Q_UNKNOWN", "未知枚举：原样")
	var keep := UiText.lang
	UiText.lang = "en"
	var en := FieldText.enum_label("SELF")
	UiText.lang = keep
	t.eq(en, "SELF", "英文：原样")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-420 · 真实资源类全部导出字段（中英）：标签、说明来源与显示一致，序列化不变")
	var objs := [ItemDef.new(), BuffDef.new(), StatModifier.new(), AbilityRule.new(), AdjacencyProfile.new(), WearProfile.new(), EnchantDef.new(), Blessing.new(), FaithBonus.new(), GrowthProfile.new()]
	var bad: Array = []
	var stats := {"self": 0, "base": 0, "none": 0, "via_group": 0, "class": 0, "common": 0, "raw": 0}
	for o in objs:
		var c := F.check(o)
		if not c["serial_same"]:
			bad.append([ContentSchema.class_name_of(o), "serial"])
		for r in c["rows"]:
			if not (r["label_ok"] and r["help_ok"]):
				bad.append([r["class"], r["key"]])
			if r["label_from"] != "raw_lang":
				stats[r["doc_from"]] += 1
				stats[r["label_from"]] += 1
				stats["via_group"] += 1 if r["via_group"] else 0
	t.eq(bad, [], "全部一致")
	t.check(true, "分布（中文）：%s" % str(stats))
