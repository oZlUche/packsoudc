"""QA-Star-Reroll 重放第 6 步 r2（fix-03）：逐个打变异、中文中号 --replay、记结果，git checkout 还原。
用法（仓库根目录）：python3 -I "docs/collaboration/推进/evidence/2026-12-16-qa-star-reroll-replay/mutate_r2.py" <输出文件>"""
import os, subprocess, sys, pathlib
WIN = "ui/game/p07_star_reroll_window.gd"
TOOL = "tools/p07/p07_star_reroll.gd"
LINE = '_line_in(_list, tx("skill_off") % why_text(w), 14, INK)'
MUTANTS = [
    ("suffix_more（后缀多字：句尾加「（仍可选择 1 个地点）」）", WIN, LINE, '_line_in(_list, tx("skill_off") % why_text(w) + "（仍可选择 1 个地点）", 14, INK)'),
    ("prefix_more（前缀多字：句首加「注意：」）", WIN, LINE, '_line_in(_list, "注意：" + tx("skill_off") % why_text(w), 14, INK)'),
    ("twice（同一句写两行）", WIN, LINE, LINE + "\n\t\t" + LINE),
    ("wrong_text（换成另一个原因）", WIN, LINE, '_line_in(_list, tx("skill_off") % why_text(R.W_NO_USES), 14, INK)'),
    ("empty_text（原因写空）", WIN, LINE, '_line_in(_list, tx("skill_off") % "", 14, INK)'),
    ("no_line（不写这一句）", WIN, LINE, 'pass'),
    ("extra_points（不能改星时也列可改的点）", WIN, 'if String(row["why"]) != "" or w == R.W_NO_USES:', 'if w == R.W_NO_USES:'),
    ("old_substring（工具退回整栏子串检查）", TOOL,
     '_line_is(W.tx("skill_off").get_slice("%s", 0), W.tx("skill_off") % W.why_text(R.W_NO_TARGET))',
     '_lists(W.tx("skill_off") % W.why_text(R.W_NO_TARGET))'),
]
out = []
for name, path, old, new in MUTANTS:
    src = pathlib.Path(path).read_text(encoding="utf-8")
    assert src.count(old) == 1, (name, src.count(old))
    pathlib.Path(path).write_text(src.replace(old, new), encoding="utf-8")
    try:
        p = subprocess.run(["timeout", "600", "godot", "--headless", "--path", ".", "--script", "res://tools/p07/p07_star_reroll.gd", "--", "--replay", "--lang=zh"],
                           capture_output=True, text=True, env=dict(os.environ, PACKSDC_TEXT_SIZE="medium"))
    finally:
        subprocess.run(["git", "checkout", "--", path], check=True)
    log = p.stdout + p.stderr
    summary = [l for l in log.splitlines() if "REPLAY" in l][-1:] or ["(no summary)"]
    bad = [l.strip() for l in log.splitlines() if l.strip().startswith("BAD")]
    out.append(f"{name} exit={p.returncode} {summary[0].strip()} | " + " | ".join(bad))
    print(out[-1])
pathlib.Path(sys.argv[1]).write_text("# r2 · 每个只改一处，跑完还原；中文中号 --replay\n" + "\n".join(out) + "\n", encoding="utf-8")
