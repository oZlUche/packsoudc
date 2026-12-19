## MOD-498：地图生成失败重试与重放定位；隔离生成器按计划逐轮安排结果，与 MapGenerator.generate 的轮次、种子、累计表、说明对照；正式生成器独立重放命中轮
## 会用尽的情形原入口要报错，只在工具子进程里跑；这里只核独立推算。
extends RefCounted

const X := preload("res://core/run/mod_498/mod498_retry.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod498Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod498Config.from({"map.retry_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod498Config.from({"map.retry_detail": 1})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod498Config.from({"map.retry_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod498Run.restore(JSON.parse_string(JSON.stringify(Mod498Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：轮数、种子、失败轮数与同轮条数、累计表、build_note、最后一次说明与独立推算一致")
	var by := {}
	for r: Dictionary in X.run_all():
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(int(by["首轮成功"]["host"]["used"]), 1, "首轮成功：1 轮")
	t.eq(by["首轮成功"]["host"]["tally"], {}, "首轮成功：累计表空")
	var b: Dictionary = by["先失败后成功"]
	t.eq(int(b["host"]["used"]), 5, "先失败后成功：第 5 轮命中")
	t.eq(int(b["mine"]["failed_rounds"]), 4, "失败 4 轮")
	t.eq(b["host"]["tally"], {"build": 2, "isolated": 5, "goals": 1}, "累计表按条数：isolated 两轮共 5 条")
	t.eq(b["mine"]["rounds"][1], {"isolated": 3, "goals": 1}, "同一轮内 isolated 3 条")
	t.eq(String(b["host"]["note"]), "", "成功后 build_note 是命中那轮的（空）")
	t.eq(String(b["host"]["last_text"]), "✓ 没有问题", "命中那轮的说明")
	t.eq(int(by["次数为 0"]["host"]["used"]), 1, "次数 0 当 1 轮")
	t.eq(int(by["次数为负且首轮成功"]["host"]["used"]), 1, "次数为负当 1 轮")
	var big: Dictionary = by["超过摘要上限"]
	t.eq(big["host"]["tally"], {"isolated": 9}, "超过上限：9 条都计入")
	var lines := String(X.my_text(X._msgs(X.scene("超过摘要上限")["plan"][0]))).split("\n")
	t.eq(lines.size(), 7, "说明只列 6 条 + 1 行余数")
	t.eq(lines[6], "…… 另有 3 条", "余数行")
	var neg: Dictionary = by["负种子"]
	t.eq(neg["host"]["seeds"], [MapGenerator.derive_seed(-4987, 0), MapGenerator.derive_seed(-4987, 1)], "负种子：每轮可单独复现")
	t.check(str(neg["host"]["seeds"]) != str(by["正种子对照"]["host"]["seeds"]), "负种子与正种子的轮次种子不同")
	for name in ["全败", "次数为负且首轮失败", "超过摘要上限且用尽", "末轮空图用尽"]:
		t.check(bool(by[name]["skipped"]), "%s：原入口会报错，只在工具子进程跑" % name)
		t.check(not bool(by[name]["mine"]["ok"]), "%s：独立推算返回空" % name)
	t.eq(int(by["全败"]["mine"]["used"]), 3, "全败：用满 3 轮")
	t.eq(int(by["次数为负且首轮失败"]["mine"]["used"]), 1, "次数为负且失败：只试 1 轮")
	t.eq(String(by["末轮空图用尽"]["mine"]["note"]), "出生点放不下", "末轮空图：build_note 留末轮说明")


static func run_repeats(t: TestCase) -> void:
	t.begin("同一生成器再次调用：轮数、累计表、说明不串局")
	var by := {}
	for r: Dictionary in X.run_repeats():
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(by["成功后再调"]["host"]["tally"], {"goals": 1}, "第二次只计自己的 1 条")
	t.eq(int(by["成功后再调首轮成功"]["host"]["used"]), 1, "第二次首轮成功：1 轮")
	t.eq(by["成功后再调首轮成功"]["host"]["tally"], {}, "第二次首轮成功：累计表清空")
	t.check(bool(by["用尽后再调"]["skipped"]), "用尽后再调只在工具子进程")


static func run_real(t: TestCase) -> void:
	t.begin("正式生成器：命中那轮用新实例独立重放 build + validate，图与累计表一致")
	for r: Dictionary in X.look()["real"]:
		t.eq(r["bad"], [], "%s（%s）种子 %d 用 %d 轮" % [r["chapter"], r["generator"], r["base"], r["used"]])
		t.check(int(r["nodes"]) > 0, "有节点")
		t.check(bool((r["rounds"] as Array).back()["ok"]), "末轮通过")
