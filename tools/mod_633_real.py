# MOD-633 real-window driver: launches Godot (tools/mod_633_real.gd) in an X window and sends
# pointer / focus / grab events through the X server (XTest + Xlib via ctypes), not push_input.
#   xvfb-run -s "-screen 0 2000x1300x24" python3 tools/mod_633_real.py <tmpdir> [--copy]
# Writes <tmpdir>/rows.json (per-frame rows from Godot) and <tmpdir>/godot.log.
#   python3 tools/mod_633_real.py --table <orig tmpdir> <copy tmpdir>   -> markdown tables
import ctypes, json, os, subprocess, sys, time

WATCH = ("普通路 · 中键先清候选再右键", "普通路 · 重开时左键仍按着")


def judge(rows):
    by = {}
    for x in rows:
        j = by.setdefault(x["case"], {"case": x["case"], "want": x["want"], "cancel": [], "removed": [], "added": [], "sw": 0, "lock": False})
        if x["phase"] == "取消":
            j["cancel"] += ["删 " + e for e in x["removed"]] + ["连 " + e for e in x["added"]]
        else:
            j["removed"] += x["removed"]
            j["added"] += x["added"]
        if x["swallow"]:
            j["sw"] += int(x["swallow"].split()[1])
            j["lock"] = j["lock"] or x["phase"] == "后续"
    for j in by.values():
        once = (len(j["removed"]) == 1 and not j["added"]) if j["want"] == "删" else (len(j["added"]) == 1 and not j["removed"])
        j["ok"] = not j["cancel"] and once and not j["lock"]
    return list(by.values())


def lst(a):
    return "—" if not a else "、".join(a)


def table(od, cd):
    o = judge(json.load(open(os.path.join(od, "rows.json"))))
    c = judge(json.load(open(os.path.join(cd, "rows.json"))))
    out = ["| 情形 | 要的后续 | 原：取消期改动 | 原：后续删 / 连 | 原 | 副本：取消期改动 | 副本：吞掉几下 | 副本：后续删 / 连 | 副本 |",
           "|---|---|---|---|---|---|---|---|---|"]
    ok = True
    for a, b in zip(o, c):
        w = b["case"] in WATCH
        ok = ok and (w or b["ok"])
        out.append("| %s%s | %s 一次 | %s | %s / %s | %s | %s | %d | %s / %s | %s |" % (b["case"], "（观察）" if w else "", b["want"],
                   lst(a["cancel"]), lst(a["removed"]), lst(a["added"]), "对" if a["ok"] else "错",
                   lst(b["cancel"]), b["sw"], lst(b["removed"]), lst(b["added"]), "对" if b["ok"] else "错"))
    print("\n".join(out))
    for name, d in (("原入口", od), ("副本", cd)):
        print("\n### 逐帧（%s）\n" % name)
        print("| 情形 | 段 | 帧 | 视图收到 / 输入单例 / 焦点 | 点边信号 | 道路 | 吞 | 挡着 | 候选 |")
        print("|---|---|---|---|---|---|---|---|---|")
        for x in json.load(open(os.path.join(d, "rows.json"))):
            road = ["删 " + e for e in x["removed"]] + ["连 " + e for e in x["added"]]
            print("| %s | %s | %d | %s | %s | %s | %s | %s | %s |" % (x["case"], x["phase"], x["frame"], lst(x["events"]), lst(x["signals"]), lst(road),
                  x["swallow"] or "—", "—" if x["held"] is None else ("挡着" if x["held"] else "—"), "候选" if x["left_down"] else "—"))
    print("\nMOD633 REAL %s" % ("OK" if ok else "FAIL"))
    return 0 if ok else 1


if sys.argv[1] == "--table":
    sys.exit(table(sys.argv[2], sys.argv[3]))

TMP = sys.argv[1]
COPY = "--copy" in sys.argv[2:]
GODOT = os.environ.get("GODOT", "godot")
STEP = 0.12

X = ctypes.CDLL("libX11.so.6")
XT = ctypes.CDLL("libXtst.so.6")
P, UL, I, UI = ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_uint
X.XOpenDisplay.restype = P
X.XDefaultRootWindow.restype = UL
X.XDefaultRootWindow.argtypes = [P]
X.XCreateSimpleWindow.restype = UL
X.XCreateSimpleWindow.argtypes = [P, UL, I, I, UI, UI, UI, UL, UL]
X.XMapWindow.argtypes = [P, UL]
X.XSync.argtypes = [P, I]
X.XSelectInput.argtypes = [P, UL, ctypes.c_long]
X.XSetInputFocus.argtypes = [P, UL, I, UL]
X.XGrabPointer.argtypes = [P, UL, I, UI, I, I, UL, UL, UL]
X.XUngrabPointer.argtypes = [P, UL]
XT.XTestFakeMotionEvent.argtypes = [P, I, I, I, UL]
XT.XTestFakeButtonEvent.argtypes = [P, UI, I, UL]

d = X.XOpenDisplay(None)
if not d:
    sys.exit("no X display")
root = X.XDefaultRootWindow(d)
other = X.XCreateSimpleWindow(d, root, 1820, 1170, 160, 110, 0, 0, 0)
X.XSelectInput(d, other, (1 << 2) | (1 << 3))
X.XMapWindow(d, other)
X.XSync(d, 0)
pt = [0, 0]


def wait(s=STEP):
    X.XSync(d, 0)
    time.sleep(s)


def mv(p):
    pt[:] = [int(p[0]), int(p[1])]
    XT.XTestFakeMotionEvent(d, -1, pt[0], pt[1], 0)
    wait()


def btn(b, down):
    XT.XTestFakeButtonEvent(d, b, 1 if down else 0, 0)
    wait()


L, M, R = 1, 2, 3
SHIFT = 50  # keycode of Shift_L on the default xvfb keymap
XT.XTestFakeKeyEvent.argtypes = [P, UI, I, UL]


def shift(down):
    XT.XTestFakeKeyEvent(d, SHIFT, 1 if down else 0, 0)
    wait()


def focus_away():
    X.XSetInputFocus(d, other, 1, 0)
    wait(0.3)


def focus_back():
    X.XSetInputFocus(d, 1, 1, 0)  # PointerRoot
    wait(0.3)


def lose_left_up():
    # another client grabs the pointer, so the release goes there, then lets go
    X.XGrabPointer(d, other, 0, (1 << 2) | (1 << 3), 1, 1, 0, 0, 0)
    wait()
    btn(L, False)
    X.XUngrabPointer(d, 0)
    wait()


n = [0]


def cmd(*words, timeout=20.0):
    n[0] += 1
    with open(os.path.join(TMP, "cmd"), "w") as f:
        f.write("%d %s" % (n[0], " ".join(words)))
    t0 = time.time()
    ack = os.path.join(TMP, "ack")
    while time.time() - t0 < timeout:
        try:
            if int(open(ack).read().strip() or 0) >= n[0]:
                wait()
                return
        except (OSError, ValueError):
            pass
        time.sleep(0.05)
    raise SystemExit("no ack for %s" % (words,))


for f in ("cmd", "ack", "geom.json", "rows.json"):
    try:
        os.remove(os.path.join(TMP, f))
    except OSError:
        pass
args = [GODOT, "--rendering-driver", "opengl3", "--path", ".", "--script", "res://tools/mod_633_real.gd", "--", "--dir=" + TMP]
if COPY:
    args.append("--copy")
log = open(os.path.join(TMP, "godot.log"), "w")
proc = subprocess.Popen(args, stdout=log, stderr=subprocess.STDOUT)
t0 = time.time()
while not os.path.exists(os.path.join(TMP, "geom.json")):
    if proc.poll() is not None or time.time() - t0 > 90:
        proc.kill()
        sys.exit("godot did not come up")
    time.sleep(0.2)
time.sleep(0.3)
g = json.load(open(os.path.join(TMP, "geom.json")))
c, A, B = g["c"], g["a"], g["b"]
win = g["win"]
outside = [win[0] + win[2] + 60, win[1] + win[3] + 60]  # off the Godot window
drag = [c[0] + 60, c[1] + 30]


def cancel():
    btn(L, True); btn(R, True); btn(R, False)


def again():
    btn(R, True); btn(R, False)


def case(name, target, want="删"):
    cmd("case", name.replace(" ", "_"), target, want)
    mv(A if target == "ab" else c)


def follow():
    cmd("follow")


for t, key in (("普通路", "normal"), ("传送", "portal"), ("交叉处", "cross")):
    case(t + " · 取消后第二下右键", key); cancel(); again(); btn(L, False); follow(); mv(c); again()
case("普通路 · 拖动后取消再右键", "normal"); btn(L, True); mv(drag); btn(R, True); btn(R, False); again(); btn(L, False); follow(); mv(c); again()
case("普通路 · 窗口外松开", "normal"); cancel(); mv(outside); again(); btn(L, False); mv(c); follow(); again()
case("普通路 · 松开丢了", "normal"); cancel(); lose_left_up(); mv([c[0] + 1, c[1]]); follow(); again()
case("普通路 · 失焦切回仍按着", "normal"); cancel(); focus_away(); focus_back(); again(); btn(L, False); follow(); mv(c); again()
case("普通路 · 失焦时松开丢了再切回", "normal"); cancel(); focus_away(); lose_left_up(); focus_back(); follow(); again()
case("普通路 · 中键介入", "normal"); cancel(); btn(M, True); mv(drag); mv(c); btn(M, False); again(); btn(L, False); follow(); mv(c); again()
case("普通路 · 中键先清候选再右键", "normal"); btn(L, True); btn(M, True); btn(M, False); again(); btn(L, False); follow(); mv(c); again()
case("普通路 · 重开编辑器（关时松开丢了）", "normal"); cancel(); lose_left_up(); cmd("reopen", timeout=60); mv(c); follow(); again()
case("普通路 · 重开时左键仍按着", "normal"); cancel(); cmd("reopen", timeout=60); mv(c); again(); btn(L, False); follow(); mv(c); again()
case("连线 · 取消后第二下右键", "ab", "连"); cancel(); again(); btn(L, False); follow(); btn(L, True); btn(L, False); mv(B); shift(True); btn(L, True); btn(L, False); shift(False)
cmd("end")
proc.wait(timeout=60)
sys.exit(proc.returncode)
