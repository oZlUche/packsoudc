# QA-Nature-Graft L1-11 Rebirth mutations: put old English back, run the suite, restore with git checkout.
import subprocess, sys, os
W = "/home/user/wt-reb"
T = "core/battle/faith/p07_nature_graft_run_text.gd"
R = "core/run/p07/p07_nature_graft_run.gd"
MUT = {
  "old_text_file": (T, None, None),
  "old_preview": (R, '"For that heal: you keep %d Rebirth and the foe gets %d as Wither."', '"For that heal: you keep %d Renewal stacks and %d go to the foe as Wither."'),
  "old_no_target": (T, '"Graft had no one to take it: the Rebirth stays."', '"Graft had no one to take it: the Renewal stays."'),
  "stacks_last_found": (R, '"%d Rebirth went to the foe, who took %d Wither."', '"%d Rebirth went to the foe, who took %d Wither stacks."'),
  "lead_drops_rebirth": (R, 'brings at least 2 Rebirth gives', 'brings at least 2 Bloom gives'),
}
for name in sys.argv[1:]:
    f, old, new = MUT[name]
    if old is None:
        subprocess.run("git checkout 9d66f44ea -- " + f, cwd=W, shell=True, check=True)
    else:
        src = open(os.path.join(W, f)).read(); assert src.count(old) == 1, name
        open(os.path.join(W, f), "w").write(src.replace(old, new))
    try:
        p = subprocess.run("godot --headless --path . --script res://tests/run_tests.gd -- /test_p07_nature_graft_run.gd", cwd=W, shell=True, capture_output=True, text=True, timeout=900)
        out = p.stdout + p.stderr
        print("== %s exit %d" % (name, p.returncode))
        for l in [l for l in out.splitlines() if "✗" in l or "通过" in l or "失败" in l][:4]: print("  " + l[:160])
    finally:
        subprocess.run("git checkout HEAD -- " + f, cwd=W, shell=True)
