#!/usr/bin/env python3
"""把写代码的活交给 DeepSeek：pro 读仓库、拆任务，flash 逐块写，结果是一份补丁，由 Claude 看过再用。

用法见 docs/collaboration/推进/DeepSeek写代码.md。

    python3 tools/deepseek.py plan  任务.md --out /tmp/ds/卡号
    python3 tools/deepseek.py write /tmp/ds/卡号              # 按 plan.json 写，出 draft.patch
    python3 tools/deepseek.py fix   /tmp/ds/卡号 --log 报错.txt  # 补丁已用上、跑红了，把报错交回去
    python3 tools/deepseek.py cost                            # 各线一共花了多少

模型只有四样工具：搜、读、改、建，都落在内存里的一份副本上。它碰不到工作区，也不能跑命令。
只在云端线程能用：密钥由网络代理附上，脚本不读也不带密钥。
"""
import argparse
import concurrent.futures
import datetime
import difflib
import json
import pathlib
import re
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
URL = "https://api.deepseek.com/chat/completions"
PRO = "deepseek-v4-pro"
FLASH = "deepseek-flash"

# 每百万 token 的美元价（平时）：命中缓存的输入、没命中的输入、输出。高峰时段翻倍。
# 2026-12-24 查到，并用账户余额核对过：按它算 $0.99，实扣 $0.99。
PRICE = {PRO: (0.022, 0.66, 1.98), FLASH: (0.003, 0.15, 0.60)}
PEAK_HOURS = (1, 2, 3, 6, 7, 8, 9)     # UTC，周一到周五；中国法定假日没有高峰，这里不管，只会多估


def peak(now):
	return now.weekday() < 5 and now.hour in PEAK_HOURS


LEDGER = pathlib.Path("/mnt/project-files/deepseek/usage")
RULES = ["docs/必读/1-核心思想.md", "docs/必读/2-改动分层.md", "docs/必读/3-给玩家看的文字.md"]
READ_LINES = 400
SEARCH_HITS = 60
EMAIL = re.compile(r"[\w.+-]+@[\w-]+(?:\.[\w-]+)+")

# 这些地方坏了会连累别的功能，草稿不许改（docs/必读/2-改动分层.md 第 5 层里最要紧的几处）
PROTECTED = ("core/battle/", "core/save/", "core/authoring/", "core/run/run_save.gd", "core/run/run_migrations.gd",
	"core/run/run_state.gd", "core/run/game_flow.gd", "project.godot",
	"tools/", ".claude/", ".github/", "docs/必读/", "CLAUDE.md", "AGENTS.md")

COMMON = """你在一个 Godot 4.7 的 GDScript 项目里干活。只能用给你的工具看代码，不能运行任何东西。
- 先搜再读，只读需要的段落。一轮里把要搜、要读的一起发出来，不要一轮只看一处。
- 没在代码里看到的函数、字段、常量，不要用。
- 沿用旁边代码的写法：制表符缩进、带类型、注释用中文且只写必要的。
- 只做要求的事，不顺手重构，不改没提到的行为。能用现有函数就不新写。
- 警告必须是零：Variant 要写明类型，不要用 := 接 Variant；没用到的参数加下划线。
- 道具和武器的说明一律留空。"""

PLANNER = COMMON + """

你的工作是拆任务，不写代码。读完相关代码后调用 submit_plan。
- 小任务就一块，不要硬拆；一块约一个文件加它的测试，互相依赖的用 after 标先后。
- 同一个文件只归一块。每块写明：改哪些文件、在哪个函数、怎么改、为什么，和怎么算做对。
- 写代码的人看不到你读过的东西，所以把关键的函数签名、行为、易错处写进 how。
- 要求含糊或和代码对不上，写进 questions，不要自己编。"""

WRITER = COMMON + """

你的工作是把下面这一块写完。用 edit 改已有文件，用 create 建新文件，都写完后调用 done。
- 只能改「可以改的文件」。
- edit 的 old 要和文件里的原文逐字相同（含制表符），并且只出现一次；不要带行号。
- 改完重读一遍改过的地方，确认括号、缩进和调用都对，再 done。
- done 里用一两句话说清改了什么、哪里没把握。"""


def tool(name, desc, props, required=None):
	return {"type": "function", "function": {"name": name, "description": desc, "parameters": {
		"type": "object", "properties": props, "required": list(props) if required is None else required}}}


STR = {"type": "string"}
INT = {"type": "integer"}
STRS = {"type": "array", "items": STR}
LOOK = [
	tool("search", "在仓库里按正则搜，返回 文件:行号:内容。path 是目录或文件，不填就搜 core、ui、tests、data",
		{"pattern": STR, "path": STR}, ["pattern"]),
	tool("read", "读文件的一段，带行号。一次最多 %d 行" % READ_LINES, {"path": STR, "start": INT, "end": INT}, ["path"]),
]
EDIT = [
	tool("edit", "把文件里唯一的一段 old 换成 new", {"path": STR, "old": STR, "new": STR}),
	tool("create", "新建一个文件", {"path": STR, "content": STR}),
	tool("done", "这一块写完了", {"note": STR}),
]
SUBMIT = [tool("submit_plan", "交出拆好的任务", {
	"summary": STR,
	"questions": STRS,
	"steps": {"type": "array", "items": {"type": "object", "required": ["id", "goal", "how", "files", "accept", "after"], "properties": {
		"id": STR, "goal": STR, "how": STR, "accept": STR,
		"files": dict(STRS, description="可以改或新建的文件"),
		"after": dict(STRS, description="要等哪几块先写完")}}},
})]


class Stop(Exception):
	"""说得清原因的停下，不打印调用栈。"""


class Files:
	"""仓库的一份内存副本：读得到 git 管着的文件，改动只记在这里。"""

	def __init__(self):
		out = subprocess.run(["git", "-c", "core.quotepath=off", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
			cwd=ROOT, capture_output=True, check=True).stdout.decode()
		self.known = {p for p in out.split("\0") if p}
		self.new = {}
		self.lock = threading.Lock()

	def disk(self, path):
		full = ROOT / path
		if path not in self.known or full.is_symlink() or not full.is_file():
			return None
		return full.read_bytes().decode("utf-8")

	def text(self, path):
		return self.new[path] if path in self.new else self.disk(path)

	def search(self, pattern, path=""):
		where = [path.strip("/")] if path.strip("/.") else ["core", "ui", "tests", "data"]
		if any(p.startswith("-") or ".." in p for p in where):
			return "路径不对"
		run = subprocess.run(["git", "-c", "core.quotepath=off", "grep", "--untracked", "-nIE", "-e", pattern, "--"] + where,
			cwd=ROOT, capture_output=True)
		if run.returncode > 1:
			return "搜索出错：" + run.stderr.decode(errors="replace")[:300]
		# 改过的文件以副本为准，磁盘上的那几行去掉
		lines = [ln for ln in run.stdout.decode(errors="replace").splitlines() if ln.split(":", 1)[0] not in self.new]
		try:
			rx = re.compile(pattern)
		except re.error:
			rx = None
		for p, body in list(self.new.items()):
			if rx and any(p == w or p.startswith(w + "/") for w in where):
				lines += ["%s:%d:%s" % (p, i, ln) for i, ln in enumerate(body.splitlines(), 1) if rx.search(ln)]
		if not lines:
			return "没有找到"
		more = "\n……还有 %d 处，把范围缩小" % (len(lines) - SEARCH_HITS) if len(lines) > SEARCH_HITS else ""
		return "\n".join(ln[:240] for ln in lines[:SEARCH_HITS]) + more

	def read(self, path, start=1, end=0):
		body = self.text(path)
		if body is None:
			return "没有这个文件"
		lines = body.split("\n")
		start = max(1, start)
		end = min(len(lines), end or len(lines), start + READ_LINES - 1)
		return "共 %d 行\n" % len(lines) + "\n".join("%d\t%s" % (i, lines[i - 1]) for i in range(start, end + 1))

	def edit(self, path, old, new, allowed):
		why = refuse(path, allowed)
		if why:
			return why
		with self.lock:
			body = self.text(path)
			if body is None:
				return "没有这个文件，新文件用 create"
			count = body.count(old) if old else 0
			if count != 1:
				return "old 在文件里出现了 %d 次，要正好 1 次。重读这一段再试" % count
			self.new[path] = body.replace(old, new, 1)
		return "已改"

	def create(self, path, content, allowed):
		why = refuse(path, allowed)
		if why:
			return why
		with self.lock:
			if self.text(path) is not None:
				return "文件已经有了，用 edit"
			self.new[path] = content if content.endswith("\n") else content + "\n"
		return "已建"

	def patch(self):
		out = []
		for path in sorted(self.new):
			old = self.disk(path)
			if old == self.new[path]:
				continue
			out.append("diff --git a/%s b/%s\n" % (path, path))
			if old is None:
				out.append("new file mode 100644\n")
			diff = difflib.unified_diff((old or "").splitlines(True), self.new[path].splitlines(True),
				"/dev/null" if old is None else "a/" + path, "b/" + path)
			for line in diff:
				out.append(line if line.endswith("\n") else line + "\n\\ No newline at end of file\n")
		return "".join(out)


def refuse(path, allowed):
	if path.startswith("/") or ".." in path.split("/") or path not in allowed:
		return "这个文件不在可以改的名单里：" + "、".join(sorted(allowed))
	return ""


def protected(path):
	return any(path == p or (p.endswith("/") and path.startswith(p)) for p in PROTECTED)


class Bill:
	"""一次运行的账：每次请求的用量都记下，超过预算就停。"""

	def __init__(self, label, budget):
		self.label, self.budget = label, budget
		self.rows, self.began, self.lock = [], time.time(), threading.Lock()

	def add(self, model, usage):
		hit = usage.get("prompt_cache_hit_tokens", 0)
		row = {"model": model, "hit": hit, "miss": usage.get("prompt_tokens", 0) - hit, "out": usage.get("completion_tokens", 0)}
		row["usd"] = sum(n * p for n, p in zip((row["hit"], row["miss"], row["out"]), PRICE[model])) / 1e6
		if peak(datetime.datetime.now(datetime.timezone.utc)):
			row["usd"] *= 2
		with self.lock:
			self.rows.append(row)

	def usd(self):
		return sum(r["usd"] for r in self.rows)

	def check(self):
		if self.usd() >= self.budget:
			raise Stop("花到预算 $%.2f 了，停下。任务可能太大，先拆小；确实要继续就加 --budget" % self.budget)

	def by_model(self):
		out = {}
		for r in self.rows:
			m = out.setdefault(r["model"], {"calls": 0, "hit": 0, "miss": 0, "out": 0, "usd": 0.0})
			m["calls"] += 1
			for k in ("hit", "miss", "out", "usd"):
				m[k] += r[k]
		return out

	def save(self, out):
		if not self.rows:
			return
		now = datetime.datetime.now(datetime.timezone.utc)
		record = {"label": self.label, "at": now.isoformat(timespec="seconds"), "seconds": round(time.time() - self.began),
			"usd": round(self.usd(), 6), "models": self.by_model()}
		body = json.dumps(record, ensure_ascii=False, indent="\t")
		name = now.strftime("%Y%m%d-%H%M%S-%f") + ".json"
		(out / "usage").mkdir(exist_ok=True)
		(out / "usage" / name).write_text(body, encoding="utf-8")
		if LEDGER.parent.parent.is_dir():
			LEDGER.mkdir(parents=True, exist_ok=True)
			(LEDGER / name).write_text(body, encoding="utf-8")
		for model, m in record["models"].items():
			print("%s：%d 次请求，输入 %d（另有缓存 %d），输出 %d，约 $%.4f" % (model, m["calls"], m["miss"], m["hit"], m["out"], m["usd"]))
		print("用时 %d 秒，约 $%.4f" % (record["seconds"], record["usd"]))


def ask(model, messages, tools, effort, bill):
	bill.check()
	body = {"model": model, "messages": messages, "tools": tools, "max_tokens": 64000, "reasoning_effort": effort}
	# 发出去之前把邮箱地址抹掉
	data = EMAIL.sub("[邮箱]", json.dumps(body, ensure_ascii=False)).encode()
	for attempt in range(4):
		try:
			req = urllib.request.Request(URL, data, {"Content-Type": "application/json"})
			with urllib.request.urlopen(req, timeout=900) as res:
				got = json.load(res)
			break
		except urllib.error.HTTPError as err:
			why = err.read().decode(errors="replace")[:500]
			if err.code == 402:
				raise Stop("DeepSeek 账户余额不足，告诉作者") from None
			if err.code not in (429, 500, 502, 503, 504) or attempt == 3:
				raise Stop("DeepSeek 回 %d：%s" % (err.code, why)) from None
		except (urllib.error.URLError, TimeoutError, ConnectionError, json.JSONDecodeError) as err:
			if attempt == 3:
				raise Stop("连不上 DeepSeek：%s" % err) from None
		time.sleep(5 * 2 ** attempt)
	bill.add(model, got.get("usage", {}))
	choice = got["choices"][0]
	if choice.get("finish_reason") == "length":
		raise Stop("模型写到长度上限被截断，把任务拆小")
	return choice["message"]


def talk(model, system, user, tools, finish, handle, effort, bill, turns, tag, out):
	"""来回对话，直到模型调用 finish 那个工具；返回它的参数。全程记在 out/talk-<tag>.json。"""
	messages = [{"role": "system", "content": system}, {"role": "user", "content": user}]
	for turn in range(turns):
		closing = turn >= turns - 5     # 模型常常一直读下去：最后几轮不给看，只能收尾
		msg = ask(model, messages, tools, effort, bill)
		messages.append(msg)
		calls = msg.get("tool_calls") or []
		if not calls:
			messages.append({"role": "user", "content": "请用工具继续，做完后调用 %s。" % finish})
		ended = None
		for call in calls:
			name = call["function"]["name"]
			try:
				args = json.loads(call["function"]["arguments"] or "{}")
				if name == finish:
					answer, ended = "收到", args
				elif closing and name in ("search", "read"):
					answer = "看得够多了，不能再看。按已经知道的收尾，调用 %s；没弄清的如实写出来" % finish
				else:
					answer = handle(name, args)
			except (json.JSONDecodeError, TypeError, KeyError, ValueError) as err:
				answer = "参数不对：%s" % err
			messages.append({"role": "tool", "tool_call_id": call["id"], "content": answer})
		(out / ("talk-%s.json" % re.sub(r"[^\w-]", "_", tag))).write_text(json.dumps(messages, ensure_ascii=False, indent="\t"), encoding="utf-8")
		if ended is not None:
			return ended
		left = turns - turn - 1
		if left == 5:
			messages.append({"role": "user", "content": "看代码到此为止，还剩 %d 轮，请收尾并调用 %s。" % (left, finish)})
		print("  [%s] 第 %d 轮，已花约 $%.4f" % (tag, turn + 1, bill.usd()), flush=True)
	raise Stop("%s 用完 %d 轮还没做完" % (tag, turns))


def look(files, name, args):
	if name == "search":
		return files.search(args["pattern"], args.get("path", ""))
	if name == "read":
		return files.read(args["path"], int(args.get("start", 1)), int(args.get("end", 0)))
	return "没有这个工具"


def rules():
	return "\n\n".join((ROOT / p).read_text(encoding="utf-8") for p in RULES)


def check_plan(plan, allow_core):
	"""计划可能是模型写的，也可能被人改过，动手前核一遍。"""
	steps, owner = plan["steps"], {}
	ids = [s["id"] for s in steps]
	if not steps or len(set(ids)) != len(ids):
		raise Stop("计划里没有步骤，或编号重复")
	for s in steps:
		if set(s["after"]) - set(ids):
			raise Stop("%s 要等的步骤不存在" % s["id"])
		for f in s["files"]:
			if f in owner:
				raise Stop("%s 同时归 %s 和 %s，改 plan.json，一个文件只归一块" % (f, owner[f], s["id"]))
			owner[f] = s["id"]
			if protected(f) and not allow_core:
				raise Stop("%s 是底层或规则文件，不交给 DeepSeek。这一块由 Claude 自己写，从 plan.json 删掉" % f)


def do_plan(args, bill):
	files = Files()
	task = pathlib.Path(args.task).read_text(encoding="utf-8")
	user = "# 项目规矩\n%s\n\n# 任务\n%s" % (rules(), task)
	plan = talk(args.model, PLANNER, user, LOOK + SUBMIT, "submit_plan", lambda n, a: look(files, n, a), args.effort, bill, args.turns, "拆任务", args.dir)
	(args.dir / "task.md").write_text(task, encoding="utf-8")
	(args.dir / "plan.json").write_text(json.dumps(plan, ensure_ascii=False, indent="\t"), encoding="utf-8")
	print("\n" + plan["summary"])
	for q in plan["questions"]:
		print("要先答：" + q)
	for s in plan["steps"]:
		print("\n[%s] %s\n  文件：%s\n  先等：%s\n  做法：%s\n  做对：%s" % (s["id"], s["goal"], "、".join(s["files"]), "、".join(s["after"]) or "无", s["how"], s["accept"]))
	print("\n计划在 %s，看过、改好再 write" % (args.dir / "plan.json"))
	check_plan(plan, args.allow_core)


def write_step(files, step, task, extra, args, bill):
	allowed = set(step["files"])

	def handle(name, a):
		if name == "edit":
			return files.edit(a["path"], a["old"], a["new"], allowed)
		if name == "create":
			return files.create(a["path"], a["content"], allowed)
		return look(files, name, a)

	user = "# 整个任务（供你了解背景）\n%s\n\n# 你这一块\n%s\n\n做法：%s\n\n怎样算做对：%s\n\n可以改的文件：%s%s" % (
		task, step["goal"], step["how"], step["accept"], "、".join(step["files"]), extra)
	return talk(args.model, WRITER, user, LOOK + EDIT, "done", handle, args.effort, bill, args.turns, step["id"], args.dir)["note"]


def do_write(args, bill):
	plan = json.loads((args.dir / "plan.json").read_text(encoding="utf-8"))
	check_plan(plan, args.allow_core)
	task = (args.dir / "task.md").read_text(encoding="utf-8")
	files, notes = Files(), {}
	left = {s["id"]: s for s in plan["steps"]}
	try:
		while left:
			ready = [s for s in left.values() if set(s["after"]) <= set(notes)]
			if not ready:
				raise Stop("步骤互相等着，改 plan.json 的 after")
			with concurrent.futures.ThreadPoolExecutor(4) as pool:
				jobs = {s["id"]: pool.submit(write_step, files, s, task, "", args, bill) for s in ready}
			for sid, job in jobs.items():
				notes[sid] = job.result()
				del left[sid]
	finally:
		deliver(files, args.dir, notes)


def do_fix(args, bill):
	plan = json.loads((args.dir / "plan.json").read_text(encoding="utf-8"))
	check_plan(plan, args.allow_core)
	log = pathlib.Path(args.log).read_text(encoding="utf-8", errors="replace")[-12000:]
	names = sorted({f for s in plan["steps"] for f in s["files"]})
	step = {"id": "返修", "goal": "代码已经写进仓库，但有下面的问题。找到原因，改到对为止，不删断言、不绕开检查。",
		"how": "\n".join("%s：%s" % (s["goal"], s["how"]) for s in plan["steps"]), "accept": "下面的问题都消失", "files": names}
	files = Files()
	notes = {}
	try:
		task = (args.dir / "task.md").read_text(encoding="utf-8")
		notes["返修"] = write_step(files, step, task, "\n\n# 问题\n" + log, args, bill)
	finally:
		deliver(files, args.dir, notes)


def deliver(files, out, notes):
	patch = files.patch()
	(out / "draft.patch").write_text(patch, encoding="utf-8")
	for sid, note in notes.items():
		print("\n[%s] %s" % (sid, note))
	print("\n草稿 %d 行：%s\n看过再用：git apply %s" % (patch.count("\n"), out / "draft.patch", out / "draft.patch"))


def do_cost(_args, _bill):
	total, by = 0.0, {}
	for p in sorted(LEDGER.glob("*.json")):
		r = json.loads(p.read_text(encoding="utf-8"))
		row = by.setdefault(r["label"], [0, 0.0])
		row[0] += 1
		row[1] += r["usd"]
		total += r["usd"]
	for label, (n, usd) in by.items():
		print("%s：%d 次，约 $%.4f" % (label, n, usd))
	print("合计约 $%.4f" % total)
	with urllib.request.urlopen("https://api.deepseek.com/user/balance", timeout=30) as res:
		for b in json.load(res)["balance_infos"]:
			print("账户余额 %s %s" % (b["total_balance"], b["currency"]))


def main():
	ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
	sub = ap.add_subparsers(dest="cmd", required=True)
	for name, fn in (("plan", do_plan), ("write", do_write), ("fix", do_fix), ("cost", do_cost)):
		p = sub.add_parser(name)
		p.set_defaults(fn=fn, dir=None)
		if name == "cost":
			continue
		if name == "plan":
			p.add_argument("task", help="写好要求的文件")
			p.add_argument("--model", default=PRO, choices=[PRO, FLASH])
			p.add_argument("--out", dest="dir", required=True, type=pathlib.Path, help="这张卡的目录，放在仓库外面")
		else:
			p.add_argument("dir", type=pathlib.Path)
			p.add_argument("--model", default=FLASH, choices=[FLASH, PRO])
		if name == "fix":
			p.add_argument("--log", required=True, help="报错，或审查意见")
		p.add_argument("--effort", default="high", choices=["low", "high", "max"])
		p.add_argument("--budget", type=float, default=0.5, help="这一次最多花多少美元")
		p.add_argument("--turns", type=int, default=25 if name == "plan" else 40, help="最多来回几轮")
		p.add_argument("--allow-core", action="store_true", help="作者点过头才用：允许改底层文件")
	args = ap.parse_args()
	if args.dir:
		args.dir = args.dir.resolve()
		if args.dir.is_relative_to(ROOT):
			ap.error("目录放在仓库外面，草稿不进仓库")
		args.dir.mkdir(parents=True, exist_ok=True)
	bill = Bill("%s %s" % (args.dir.name if args.dir else "", args.cmd), getattr(args, "budget", 0))
	try:
		args.fn(args, bill)
	except Stop as why:
		print("停下：%s" % why, file=sys.stderr)
		return 1
	finally:
		if args.dir:
			bill.save(args.dir)
	return 0


if __name__ == "__main__":
	sys.exit(main())
