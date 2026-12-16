# QA-Brute-Delay L1-10 mutations: each mutant edits one file, runs a check, then restores with git checkout.
import subprocess, sys, os
W = "/home/user/wt-l111"
MS = "ui/game/map_screen.gd"
TOOL = "tools/p07/p07_brute_delay_run_shot.gd"
FIX = "\t\tlv.picked.connect(box.queue_free.unbind(1), CONNECT_ONE_SHOT)"
EQ = "\t\t\tif rows[i].strip_edges() == whole:"
MUT = {
  "lambda": (MS, FIX, "\t\tlv.picked.connect(func(_c): if is_instance_valid(box): box.queue_free(), CONNECT_ONE_SHOT)"),
  "no_one_shot": (MS, FIX, "\t\tlv.picked.connect(box.queue_free.unbind(1))"),
  "old_head": (TOOL, EQ, "\t\t\tif rows[i].find(whole.get_slice(\"  \", 1).get_slice(\" \", 0)) >= 0:"),
  "wrong_time": (TOOL, "StatMath.to_float(int(row[\"t\"])))", "StatMath.to_float(int(row[\"t\"]) + 1000))"),
  "sentence_only": (TOOL, EQ, "\t\t\tif rows[i].strip_edges().ends_with(whole.get_slice(\"  \", 1)):"),
}
def run(cmd, env=None):
    e = dict(os.environ); e.update(env or {})
    p = subprocess.run(cmd, cwd=W, shell=True, capture_output=True, text=True, env=e, timeout=900)
    return p.returncode, p.stdout + p.stderr
for name in sys.argv[1:]:
    f, old, new = MUT[name]
    src = open(os.path.join(W, f)).read()
    assert src.count(old) == 1, (name, src.count(old))
    open(os.path.join(W, f), "w").write(src.replace(old, new))
    try:
        if f == MS:
            rc, out = run("godot --headless --path . --script res://tests/run_tests.gd -- /test_qa_brute_l110_pick.gd")
            lines = [l for l in out.splitlines() if "✗" in l or "通过" in l or "失败" in l]
        else:
            rc, out = run('xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_brute_delay_run_shot.gd -- /tmp/l110m/out_%s en' % name, {"PACKSDC_TEXT_SIZE": "medium"})
            lines = [l for l in out.splitlines() if "LOGLINE" in l or "Lambda capture" in l]
        print("== %s exit %d" % (name, rc))
        for l in lines[:8]: print("  " + l)
    finally:
        subprocess.run("git checkout -- " + f, cwd=W, shell=True)
