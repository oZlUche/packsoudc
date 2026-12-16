# QA-Action-Ledger L1-16 escape-save mutations: edit one file, run the two QA suites, restore with git checkout.
import subprocess, sys, os
W = "/home/user/wt-esc"
GF = "core/run/game_flow.gd"; EA = "core/run/p07/p07_encounter_actions.gd"
MUT = {
  "ignore_save": (GF, "\t\tif not save():\n", "\t\tif not (save() or true):\n"),
  "no_restore": (GF, "\t\t\tP07EncounterActions.restore(run, snap)\n", "\t\t\tpass\n"),
  "no_skill_restore": (EA, "\t\trun.skills.uses_left = (snap[\"uses\"] as Dictionary).duplicate(true)\n", ""),
  "no_pending_restore": (EA, "\t\trun.events.pending_battle = (snap[\"pending\"] as Dictionary).duplicate(true)\n", "\t\tpass\n"),
  "req_only": (EA, "\t\tif String(was.get(\"act\", \"\")) != String(view.get(\"act\", \"\")) or", "\t\tif false and"),
  "no_ver_check": (EA, "\t\t\t\tor int(was.get(\"at\", -1)) != int(view.get(\"ver\", -2)):", "\t\t\t\tor false:"),
  "no_reenable": ("ui/game/prebattle_screen.gd", "\t\t_escape_btn.disabled = false", "\t\tpass"),
}
for name in sys.argv[1:]:
    f, old, new = MUT[name]
    src = open(os.path.join(W, f)).read(); assert src.count(old) == 1, name
    open(os.path.join(W, f), "w").write(src.replace(old, new))
    try:
        for suite in ["test_qa_escape_save", "test_qa_escape_save_ui"]:
            p = subprocess.run("godot --headless --path . --script res://tests/run_tests.gd -- /%s.gd" % suite, cwd=W, shell=True, capture_output=True, text=True, timeout=900)
            out = p.stdout + p.stderr
            summ = [l for l in out.splitlines() if l.startswith("通过") or l.startswith("失败")]
            print("== %s / %s exit %d %s" % (name, suite, p.returncode, summ[-1] if summ else "?"))
    finally:
        subprocess.run("git checkout HEAD -- " + f, cwd=W, shell=True)
