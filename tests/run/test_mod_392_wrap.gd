extends RefCounted
## MOD-392：通用效果说明的折行与数值保真。真实局内 buff 说明（中英）与合成短句；临界宽度两侧、百分比、带符号小数、括号、
## 连续空行、超长术语；核不可拆块、标点行首、收窄是否加行；单个不可拆块超宽与断行错误分列。量宽用模型，不当实屏像素。

const K := preload("res://core/run/mod_392/mod392_keys.gd")
const W := preload("res://core/run/mod_392/mod392_wrap.gd")


static func _clean(t: TestCase, c: Dictionary, tag: String) -> void:
	t.check(c["same_text"] and (c["broken_atoms"] as Array).is_empty() and (c["punct_start"] as Array).is_empty() and (c["wrap_over"] as Array).is_empty() and not c["narrowing_added"],
		"%s：文字不丢不多、不可拆块完整、无标点行首、无断行超宽、收窄不加行（%s）" % [tag, str(c["lines"])])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-392 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "no"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(W.detail("生命 +10", 100.0, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(W.detail("生命 +10", 100.0)["lines"], ["生命 +10"], "缺键：一行放得下不动")


static func run_atoms(t: TestCase) -> void:
	t.begin("MOD-392 · 独立找出的不可拆块与分句边界")
	t.eq(W.atoms("每 10 秒获得 5 层【灼伤】，伤害 +12.5%，冷却 -0.5 秒").map(func(a: Dictionary) -> String: return a["text"]), ["10 秒", "5 层", "【灼伤】", "+12.5%", "-0.5 秒"], "数 + 单位、术语、带符号小数与百分比")
	t.eq(W.clause_marks("甲，乙；丙。"), [1, 3, 5], "分句边界")
	t.eq(W.model_width("生命 +10"), 14.0 * 2 + 7.0 * 4, "量宽模型：汉字 14、其余 7")


static func run_cases(t: TestCase) -> void:
	t.begin("MOD-392 · 合成短句：百分比、带符号小数、括号、显式与连续空行、超长术语、临界宽度两侧")
	_clean(t, W.check("受到伤害后，记录 3 秒内受到的所有伤害，时间结束后获得等于 50% 的护甲，有 10 秒冷却", 200.0), "百分比与数 + 单位")
	_clean(t, W.check("攻击速度 +1.5 秒，暴击率 -2.25%，伤害 ×1.2", 120.0), "带符号小数")
	var par := W.check("若你的背包里没有任何武器，视为拥有【拳头】（伤害 6，耐力消耗 1，每 1 秒一次，受效果加成影响）", 110.0)
	_clean(t, par, "括号")
	t.check((par["lines"] as Array).any(func(l: String) -> bool: return l.begins_with("（")), "括号里的补充另起一行")
	var blank := W.check("第一句\n\n第二句，很短", 300.0)
	t.eq([blank["lines"], blank["explicit"], blank["same_text"]], [["第一句", "", "第二句，很短"], 2, true], "连续空行原样留着")
	var long := W.check("获得【一个非常非常长的术语名字一二三四五】，持续 3 秒", 120.0)
	t.eq([long["over_atoms"], long["lone_over"].size(), long["wrap_over"], long["broken_atoms"]], [["【一个非常非常长的术语名字一二三四五】"], 1, [], []], "超长术语：块本身超宽单列，不算断行错误，也不被拆开")
	var e := W.edge("受到伤害后，记录 3 秒内受到的所有伤害", 400.0)
	t.eq([(e["at"]["lines"] as Array).size(), (e["below"]["lines"] as Array).size()], [1, 2], "临界宽度：正好放得下一行，少 1 就两行（最宽 %d）" % int(e["w"]))
	_clean(t, e["below"], "临界宽度以下")
	var en := W.check("After taking damage, record all damage taken for 3 seconds, then gain Armor equal to 50% of it", 160.0)
	_clean(t, en, "英文")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-392 · 真实局内 buff 说明（中英）× 四种宽度（含极窄 42）：文字保真、不可拆块、标点行首、断行超宽、收窄加行")
	for lang in ["zh", "en"]:
		var texts := W.real_texts(lang)
		t.check(texts.size() > 20, "%s：真实说明 %d 条" % [lang, texts.size()])
		for width in [42.0, 110.0, 160.0, 240.0]:
			var lost: Array = []
			var broken: Array = []
			var punct: Array = []
			var wrap_over: Array = []
			var lone := 0
			var added: Array = []
			for row in texts:
				var c := W.check(String(row["text"]), width)
				if not c["same_text"]:
					lost.append(row["id"])
				if not (c["broken_atoms"] as Array).is_empty():
					broken.append([row["id"], c["broken_atoms"]])
				if not (c["punct_start"] as Array).is_empty():
					punct.append(row["id"])
				if not (c["wrap_over"] as Array).is_empty():
					wrap_over.append(row["id"])
				lone += (c["lone_over"] as Array).size()
				if c["narrowing_added"]:
					added.append(row["id"])
			t.eq(lost, [], "%s %d：文字不丢不多" % [lang, int(width)])
			t.eq(broken, [], "%s %d：不可拆块没被拆开" % [lang, int(width)])
			t.eq(punct, [], "%s %d：没有标点行首" % [lang, int(width)])
			t.eq(added, [], "%s %d：收窄均衡不加行" % [lang, int(width)])
			print("  · " + "%s %d：断行超宽 %s；块本身超宽 %d 行" % [lang, int(width), str(wrap_over), lone])
