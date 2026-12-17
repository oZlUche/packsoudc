## P07-T30 A1 ([P07TrialDrawtwo]): the two same-named swords' slots, the free preview, the reveal through L2-12 with
## 08S2, the three endings, the goal on the receipts and the hints.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_drawtwo.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")


static func run_table(t: TestCase) -> void:
	var got := {}
	for row in T.table():
		got["%s:%d" % [row["key"], row["slot"]]] = [row["orig"], row["legal"], row["why"]]
	t.eq(got["sw_a:0"], ["flat", 3, ""], "A slot 0: three legal options, can reveal two")
	t.eq(got["sw_b:0"][1], 2, "B slot 0: two legal options")
	t.eq(got["sw_b:0"][2], "", "B slot 0: can reveal two")
	t.eq(got["sw_b:1"][1], 1, "B slot 1: one legal option")
	t.eq(got["sw_b:1"][2], A.X_S2_FEW, "B slot 1: cannot make two")
	var ids: Array = T.table().filter(func(r: Dictionary) -> bool: return r["key"] == "sw_b" and int(r["slot"]) == 0)[0]["ids"]
	ids.sort()
	t.eq(ids, ["flat", "room"], "B slot 0: flat and room")


static func run_same_name(t: TestCase) -> void:
	var s := T.fresh()
	var rows: Array = T.pieces(s).filter(func(r: Dictionary) -> bool: return r["id"] == "bone_broadsword")
	t.eq(rows.map(func(r: Dictionary) -> String: return r["tag"]), ["A", "B", "C"], "same-named swords tagged A / B / C")
	t.check(T.uid_of(s, T.SW_A) != T.uid_of(s, T.SW_B), "different uids")
	t.eq(rows[0]["name"], rows[1]["name"], "same name")


static func run_preview_free(t: TestCase) -> void:
	var s0 := T.fresh()
	var u := T.uid_of(s0, T.SW_A)
	var r := T.select(s0, u, 0)
	t.check(r["ok"], "select")
	var pv: Dictionary = r["res"]
	t.eq([pv["orig"], pv["legal"], pv["left"], pv["why"]], ["flat", 3, 1, ""], "preview: original, 3 legal, 1 left, ok")
	var ps := 0.0
	var twos := 0.0
	for row in pv["rows"]:
		ps += float(row["p"])
		twos += float(row["two"])
		t.check(float(row["two"]) >= float(row["p"]), "%s: among-two at least the first-draw chance" % row["id"])
	t.check(absf(ps - 1.0) < 0.0001, "first-draw chances add to 1")
	t.check(absf(twos - 2.0) < 0.0001, "among-two chances add to 2")
	var s: Dictionary = r["state"]
	t.eq(T.practice_of(s).record, T.practice_of(s0).record, "preview: the practice record unchanged (nothing drawn, nothing spent)")
	s = T.back(s)["state"]
	t.eq([T.practice_of(s).record, s["sel"]], [T.practice_of(s0).record, {}], "back: free")
	t.eq(T.judge(s)["met"], false, "a preview and a back do not meet the goal")
	t.eq(T.judge(s)["gap"], T.G_UNTRIED, "still untried")


static func run_reveal_keep(t: TestCase) -> void:
	var s := T.fresh()
	var u := T.uid_of(s, T.SW_A)
	t.eq(T.reveal(s)["why"], T.X_NO_SEL, "no selection: refused")
	s = T.select(s, u, 0)["state"]
	var r := T.reveal(s)
	t.check(r["ok"], "reveal")
	var rc: Dictionary = r["res"]
	t.eq((rc["shown"] as Array).size(), 2, "two shown")
	t.check(rc["shown"][0] != rc["shown"][1], "two different")
	t.check(not (rc["shown"] as Array).has("flat"), "the original is not among them")
	for id in rc["shown"]:
		t.check((rc["legal"] as Array).has(id), "%s is legal" % id)
	t.eq(rc["used"], [false, true], "the trip's appraisal is spent at the reveal")
	s = r["state"]
	t.eq(T.judge(s)["gap"], T.G_SHOWN, "shown, not chosen")
	t.eq(T.select(s, T.uid_of(s, T.SW_B), 0)["why"], T.X_SHOWN, "no other selection while shown")
	t.eq(T.back(s)["why"], T.X_SHOWN, "back does not choose for the player")
	t.eq(T.choose(s, 2)["why"], A.X_PICK, "no third result")
	t.eq(T.choose(s, -2)["why"], A.X_PICK, "no such index")
	var c := T.choose(s, T.KEEP)
	t.check(c["ok"], "keep the original")
	s = c["state"]
	var cr: Dictionary = c["res"]
	t.eq(cr["after"], cr["before"], "the piece is as it was (affixes, processing, history)")
	t.check(bool(cr["others_same"]), "other pieces untouched")
	t.eq(T.judge(s)["met"], true, "goal met")
	t.eq(T.gap_text(s), T.text("met"), "met line")
	t.eq(T.hint(s, 1), "", "no hint once met")
	t.eq(T.choose(s, T.KEEP)["why"], A.X_NOT_SHOWN, "no second choice")
	t.check(not T.reveal(T.select(s, T.uid_of(s, T.SW_B), 0)["state"])["ok"], "no second reveal this trip")


static func run_endings(t: TestCase) -> void:
	var e := T.endings()
	t.eq(e[0]["shown"], e[1]["shown"], "same start, same two shown")
	t.eq(e[1]["shown"], e[2]["shown"], "same start, same two shown (2)")
	t.eq([e[0]["met"], e[1]["met"], e[2]["met"]], [true, false, false], "only keeping meets the goal")
	t.eq(e[0]["after"], ["flat"], "kept: flat")
	t.eq(e[1]["after"], [e[1]["shown"][0]], "first taken")
	t.eq(e[2]["after"], [e[2]["shown"][1]], "second taken")
	t.eq([e[0]["proc"], e[1]["proc"], e[2]["proc"]], [0, 1, 1], "taking counts one processing; keeping none")
	t.eq([e[1]["gap"], e[2]["gap"]], [T.G_TOOK, T.G_TOOK], "taken: gap took")


static func run_hints(t: TestCase) -> void:
	var s := T.fresh()
	t.eq(T.hint(s, 1), T.text("h_untried"), "level 1 before a reveal: reveal two")
	t.eq(T.hint(s, 2), T.text("h_count"), "level 2: spent at the reveal")
	var u := T.uid_of(s, T.SW_A)
	var took: Dictionary = T.choose(T.reveal(T.select(s, u, 0)["state"])["state"], 0)["state"]
	t.eq(T.hint(took, 1), T.text("h_took"), "level 1 after taking: the affix changed")
	t.eq(T.hint(s, 0), "", "level 0: none")
	for k in (T.TEXT["zh"] as Dictionary):
		t.check((T.TEXT["en"] as Dictionary).has(k), "en has %s" % k)


static func run_contrast(t: TestCase) -> void:
	var s := T.fresh(T.S_NO_CARD)
	var u := T.uid_of(s, T.SW_A)
	s = T.select(s, u, 0)["state"]
	t.eq(T.preview(s)["why"], R.X_NOT_HELD, "no card: preview says not held")
	var r := T.reveal(s)
	t.eq(r["why"], R.X_NOT_HELD, "no card: reveal refused")
	t.eq(T.practice_of(r["state"]).record, T.practice_of(s).record, "nothing spent")
	t.eq(T.judge(s)["goal"], false, "no goal")
	t.eq(T.gap_text(s), T.text("no_goal"), "no-goal line")
