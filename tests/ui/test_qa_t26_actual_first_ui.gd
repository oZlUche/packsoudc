## QA-Faithless-Scout T26 首动说明（Codex clock-26 方案 A，修复线）：预计首动常显、标「预计」；实际首动只随已揭晓的自主出手更新，
## 持续伤害不算出手，未揭晓写「未到」，全程未出手写「未自主出手」，两方同刻写同刻；r_diff、h_who 标「预计」。中英各一组。
extends RefCounted

const U := preload("res://tests/ui/test_p07_trial_initiative.gd")
const T := preload("res://core/run/faith/p07_trial_initiative.gd")
const W := preload("res://ui/game/p07_trial_initiative_window.gd")


static func frame_t26_actual_first(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Scout T26 · 首动分预计与实际（中、英）：持续伤害样本不说敌先动；普通样本实际与预计一致；未揭晓写未到")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var host := U._host(root)
		U._mute(root, true)
		var w := P07TrialInitiativeWindow.open(host)
		if w == null:
			t.check(false, "%s：开窗" % lang)
			continue
		var sec := func(x: String) -> String: return W.tx("at_sec") % x
		# 持续伤害样本，普通偷袭
		U._press(w.scene_keys[T.SC_DOT])
		U._press(w.pick_keys["plain"])
		U._press(w.step_key)
		var r := w.result()
		t.check(w.report_text().contains(W.tx("r_actual") % [W.tx("not_yet"), W.tx("not_yet")]), "%s：只揭晓偷袭：实际首动两边都写未到" % lang)
		U._press(w.all_key)
		r = w.result()
		var m: Dictionary = r["mine"]
		t.eq([int(m["first_me"]), int(m["first_foe"])], [24, -1], "%s：持续伤害样本：我 2.4 秒自主出手，敌方没有自主出手" % lang)
		var dot_actual := W.tx("r_actual") % [sec.call("2.4"), W.tx("no_act")] + W.tx("r_actual_who") % W.tx("who_me")
		t.eq(w.actual_line(m), dot_actual, "%s：实际首动：我 2.4 秒 · 敌未自主出手（我先出手）" % lang)
		t.check(w.report_text().contains(dot_actual), "%s：右栏写出这一行" % lang)
		t.check(not w.actual_line(m).contains(W.tx("lead_foe") % "1.2"), "%s：实际行不写敌早 1.2 秒" % lang)
		t.eq(w.first_line(m), W.tx("r_first") % ["2.4", "1.2", W.tx("lead_foe") % "1.2"], "%s：预计行照时刻表写，前缀标预计" % lang)
		t.check(W.tx("r_first").begins_with("预计") if lang == "zh" else W.tx("r_first").begins_with("Expected"), "%s：预计行标明预计" % lang)
		# 普通样本：实际与预计一致
		U._press(w.scene_keys[T.SC_MAIN])
		U._press(w.pick_keys["plain"])
		U._press(w.all_key)
		m = w.result()["mine"]
		t.eq(w.actual_line(m), W.tx("r_actual") % [sec.call("2.4"), sec.call("1.2")] + W.tx("r_actual_who") % (W.tx("lead_foe") % "1.2"),
			"%s：普通样本：实际首动 我 2.4 秒 · 敌 1.2 秒（敌早 1.2 秒）" % lang)
		U._press(w.try_key)     # 提示在「试一试」里给（同原流程测试）
		U._press(w.pick_keys["plain"])
		U._press(w.all_key)
		U._press(w.hint_key)
		t.check(w.report_text().contains(W.tx("h_who") % ["1.2", "2.4"]) and (W.tx("h_who").contains("预计") or W.tx("h_who").contains("Expected")), "%s：提示一标预计" % lang)
		t.check(W.tx("r_diff").contains("预计") or W.tx("r_diff").contains("expected"), "%s：两栏对照的首动差标预计" % lang)
		w.queue_free()
		host.free()
		U._mute(root, false)
	UiText.lang = keep
