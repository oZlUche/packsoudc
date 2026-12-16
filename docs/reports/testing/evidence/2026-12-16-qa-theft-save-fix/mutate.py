# QA-Action-Ledger L1-17 theft-save mutations: edit one file, run the QA suite (+hand suite), restore with git checkout.
import subprocess, sys, os
W = "/home/user/wt-theft"
GF = "core/run/game_flow.gd"; HF = "core/run/faith/p07_theft_pool_hand.gd"
MUT = {
  "steal_ignore_save": (GF, "and not bool(res.get(\"replay\", false)) and not save():", "and not bool(res.get(\"replay\", false)) and not (save() or true):"),
  "pick_ignore_save": (GF, "\tif not save():\n\t\t_theft_restore(snap)     # QA-Action-Ledger（L1-17）：没写成档 = 没拿", "\tif not (save() or true):\n\t\t_theft_restore(snap)     # QA-Action-Ledger（L1-17）：没写成档 = 没拿"),
  "no_theft_restore": (GF, "\trun.theft_settlement = (snap[\"theft\"] as Dictionary).duplicate(true)\n", ""),
  "no_loot_restore": (GF, "\trun.pending_loot = snap[\"loot\"]\n", ""),
  "no_tidy_first": (GF, "\tif run != null and run.pending_loot != null and P07TheftSettlement.tidying(run) != \"\":\n", "\tif false:\n"),
  "no_tidy_save": (GF, "\t\tif tidy != \"\":\n\t\t\tsave()", "\t\tif false:\n\t\t\tsave()"),
  "old_hand_check": (HF, "if int(seen[\"enc\"]) != enc or int(q.get(\"hand\", -1)) != int(seen[\"hand\"]):", "if int(seen[\"enc\"]) != enc:"),
}
for name in sys.argv[1:]:
    f, old, new = MUT[name]
    src = open(os.path.join(W, f)).read(); assert src.count(old) == 1, name
    open(os.path.join(W, f), "w").write(src.replace(old, new))
    try:
        for suite in ["test_qa_theft_save", "test_p07_theft_pool_hand"]:
            p = subprocess.run("godot --headless --path . --script res://tests/run_tests.gd -- /%s.gd" % suite, cwd=W, shell=True, capture_output=True, text=True, timeout=900)
            out = p.stdout + p.stderr
            summ = [l for l in out.splitlines() if l.startswith("通过") or l.startswith("失败")]
            print("== %s / %s exit %d %s" % (name, suite, p.returncode, summ[-1] if summ else "?"))
    finally:
        subprocess.run("git checkout HEAD -- " + f, cwd=W, shell=True)
