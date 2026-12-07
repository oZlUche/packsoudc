// 468：百科编辑器（独立程序版）。左：页面列表；中：和游戏一样的那张纸，直接在上面改；右：页面属性；下：状态栏
import { api, startSession, h, esc, ICONS, tbButton, tbSep, tbSpace, menubar, dialog, confirmBox, pick, toast, popover, chooseImages, readDataUrl } from "./app.js";
import { textToHtml, htmlToText, figure, itemChip, linkChip, colorOf, visibleLength } from "./format.js";

const $ = (id) => document.getElementById(id);
const S = {
  meta: null, ctx: null,
  saved: {},     // id → 盘上的页
  drafts: {},    // key → 改过没存的页（key：盘上的页 = id；新建的 = new:n）
  cur: null, lang: "zh", newCount: 0,
  errors: [], touched: 0, importing: false, online: true,
  collapsed: JSON.parse(localStorage.getItem("codex-collapsed") || "{}"),
  query: "",
};
const BACKUP_KEY = "codex-drafts";

// ---------- 数据 ----------
const page = (key) => S.drafts[key] || S.saved[key];
const isNew = (key) => key.startsWith("new:");
const clone = (o) => JSON.parse(JSON.stringify(o));
const titleOf = (p, lang = "zh") => (lang === "en" ? p.display_names?.en : p.display_name) || "";
const textOf = (p, lang = "zh") => (lang === "en" ? p.texts?.en : p.text) || "";

// 和导出器一样：默认值不写（比较「改没改」、发给后台都用它）
function norm(p) {
  const out = {};
  for (const [k, v] of Object.entries(p)) {
    if (v === "" || v === false || v === null || v === undefined) continue;
    if (k === "order" && v === 0) continue;
    if (Array.isArray(v) && v.length === 0) continue;
    if (typeof v === "object" && !Array.isArray(v)) {
      const inner = Object.fromEntries(Object.entries(v).filter(([, x]) => x !== "" && x !== null && x !== undefined));
      if (Object.keys(inner).length === 0) continue;
      out[k] = inner;
      continue;
    }
    out[k] = v;
  }
  return out;
}
const same = (a, b) => JSON.stringify(sortKeys(norm(a))) === JSON.stringify(sortKeys(norm(b)));
function sortKeys(o) {
  if (Array.isArray(o)) return o.map(sortKeys);
  if (o && typeof o === "object") return Object.fromEntries(Object.keys(o).sort().map((k) => [k, sortKeys(o[k])]));
  return o;
}

function edit(key, fn) {
  if (!S.drafts[key]) S.drafts[key] = clone(S.saved[key]);
  fn(S.drafts[key]);
  if (!isNew(key) && same(S.drafts[key], S.saved[key])) delete S.drafts[key];
  changed();
}

function setLangField(p, field, lang, value) {
  if (lang === "zh") { p[field === "title" ? "display_name" : "text"] = value; return; }
  const k = field === "title" ? "display_names" : "texts";
  p[k] = { ...(p[k] || {}) };
  if (value === "") delete p[k].en; else p[k].en = value;
}

function setSaved(list) {
  S.saved = {};
  for (const p of list) S.saved[p.id] = p;
  S.ctx.pages = Object.fromEntries(list.map((p) => [p.id, p.display_name]));
}

// ---------- 启动 ----------
async function boot() {
  const [meta, pages] = await Promise.all([api("codex/meta"), api("codex/pages")]);
  S.meta = meta;
  const items = Object.fromEntries(meta.items.map((it) => [it.id, it]));
  S.ctx = { styles: meta.styles, rarity: meta.rarity, items, pages: {}, raw: {}, textColor: meta.page.text,
    imgUrl: (n) => `/res/assets/help/shots/zh/${n}.png` };
  S.charset = new Set(meta.charset.split("\n"));
  setSaved(pages.pages);
  await loadRawTokens();
  const root = document.documentElement.style;
  root.setProperty("--page-bg", meta.page.bg); root.setProperty("--page-text", meta.page.text);
  root.setProperty("--page-link", meta.page.link); root.setProperty("--page-edge", meta.page.edge);
  root.setProperty("--page-w", meta.page.width + "px"); root.setProperty("--page-pad", meta.page.pad + "px");
  root.setProperty("--body-size", meta.page.body_size + "px"); root.setProperty("--heading-size", meta.page.heading_size + "px");
  buildMenus(); buildToolbar(); bindEditor();
  const first = sortedKeys()[0];
  open(new URLSearchParams(location.search).get("page") || first);
  offerRestore();
  startSession((r, ok) => { S.online = ok; if (r) { S.touched = r.touched; S.importing = r.importing; } renderStatus(); });
}

// 占位符（{key:…}{zone:…} 等）在版面上显示成游戏里的样子
async function loadRawTokens() {
  const set = new Set();
  for (const p of Object.values(S.saved)) for (const t of [textOf(p), textOf(p, "en")]) for (const m of t.matchAll(/\{[a-z_]+:[^{}\n]*\}|\{[a-z_]+\}/g)) set.add(m[0]);
  try { const r = await api("codex/tokens", { tokens: [...set] }); S.ctx.raw = r.tokens || {}; } catch (e) { S.ctx.raw = {}; }
}

// ---------- 列表 ----------
function sortedKeys() {
  const keys = [...new Set([...Object.keys(S.saved), ...Object.keys(S.drafts)])];
  const cats = S.meta.categories.map((c) => c.id);
  return keys.sort((a, b) => {
    const pa = page(a), pb = page(b);
    const ca = cats.indexOf(pa.category || "flow"), cb = cats.indexOf(pb.category || "flow");
    if (ca !== cb) return ca - cb;
    if (isNew(a) !== isNew(b)) return isNew(a) ? 1 : -1;
    return (pa.order || 0) - (pb.order || 0) || String(pa.id).localeCompare(String(pb.id));
  });
}

function renderTree() {
  const tree = $("tree");
  const q = S.query.toLowerCase();
  const groups = new Map(S.meta.categories.map((c) => [c.id, []]));
  for (const key of sortedKeys()) {
    const p = page(key);
    if (q && !(titleOf(p) + " " + titleOf(p, "en") + " " + p.id).toLowerCase().includes(q)) continue;
    (groups.get(p.category || "flow") || groups.get("flow")).push(key);
  }
  const out = [];
  for (const c of S.meta.categories) {
    const keys = groups.get(c.id);
    if (!keys.length) continue;
    const closed = S.collapsed[c.id] && !q;
    const g = h("div", { class: "group" + (closed ? " closed" : ""), html: ICONS.chev });
    g.append(h("span", {}, c.name), h("span", { class: "count" }, keys.length));
    g.addEventListener("click", () => { S.collapsed[c.id] = !S.collapsed[c.id]; localStorage.setItem("codex-collapsed", JSON.stringify(S.collapsed)); renderTree(); });
    out.push(g);
    if (closed) continue;
    for (const key of keys) {
      const p = page(key);
      const row = h("div", { class: "row" + (key === S.cur ? " sel" : ""), title: p.id },
        S.drafts[key] ? h("span", { class: "dot", title: "有没存的改动" }) : null,
        h("span", { class: "name" }, titleOf(p) || "（没有标题）"),
        h("span", { class: "id" }, isNew(key) ? "未保存" : p.id),
        textOf(p, "en").trim() === "" ? h("span", { class: "badge", title: "英文正文空着" }, "缺英文") : null);
      row.addEventListener("click", () => open(key));
      out.push(row);
    }
  }
  tree.replaceChildren(...(out.length ? out : [h("div", { class: "empty" }, "没有找到")]));
  tree.querySelector(".row.sel")?.scrollIntoView({ block: "nearest" });
}

// ---------- 打开一页 ----------
function open(key) {
  if (!key || !page(key)) return;
  S.cur = key;
  renderPage();
  renderTree();
  validateSoon(0);
}

function renderPage() {
  const p = page(S.cur);
  $("title").value = titleOf(p, S.lang);
  $("title").placeholder = S.lang === "en" ? "英文标题（空着 = 游戏里用中文）" : "页标题";
  const body = $("body");
  const text = textOf(p, S.lang);
  body.replaceChildren(...(text === "" ? [] : textToHtml(text, S.ctx)));
  body.classList.toggle("is-empty", text === "");
  body.dataset.placeholder = S.lang === "en" ? "英文正文空着 = 游戏里用中文。直接在这里写英文。" : "在这里写正文……";
  decorateFigures();
  renderShots();
  renderProps();
  renderNote();
  renderTitle();
  renderStatus();
}

function renderShots() {
  const p = page(S.cur);
  $("shots").replaceChildren(...(p.shots || []).map((n) => h("img", { src: S.ctx.imgUrl(n), alt: n, title: "页头图 " + n })));
}

function renderNote() {
  const p = page(S.cur);
  const parts = [];
  if (!isNew(S.cur) && p.id !== S.cur) parts.push(`改了 id：保存后会另存成新的一页「${p.id}」，原来的「${S.cur}」还在（不要的话用 文件 → 删除这一页）。`);
  parts.push("正文里出现的词条词，游戏里会自动变成链接，这里不画。");
  $("paperNote").textContent = parts.join(" ");
}

function renderTitle() {
  const p = page(S.cur);
  document.title = `${titleOf(p) || p.id}${S.drafts[S.cur] ? " *" : ""} — 百科编辑器`;
}

// 正文的图：悬停出「删除这张图」
function decorateFigures() {
  for (const f of $("body").querySelectorAll("figure[data-img]")) {
    if (f.querySelector(".fig-del")) continue;
    const b = h("button", { class: "fig-del", type: "button", contenteditable: "false" }, "删除这张图");
    b.addEventListener("mousedown", (e) => e.preventDefault());
    b.addEventListener("click", () => { f.remove(); bodyChanged(); });
    f.append(b);
  }
}

// ---------- 改正文 / 标题 ----------
function bodyChanged() {
  const text = htmlToText($("body"), S.ctx);
  $("body").classList.toggle("is-empty", text === "");
  edit(S.cur, (p) => setLangField(p, "body", S.lang, text));
}

function changed() {
  renderTitle();
  renderTree();
  renderStatus();
  validateSoon();
  backupSoon();
}

let validateTimer = 0;
function validateSoon(ms = 500) {
  clearTimeout(validateTimer);
  validateTimer = setTimeout(async () => {
    const key = S.cur;
    try { const r = await api("codex/validate", { page: norm(page(key)) }); if (key === S.cur) { S.errors = r.errors; renderStatus(); } }
    catch (e) { /* 后台断了：状态栏会写 */ }
  }, ms);
}

let backupTimer = 0;
function backupSoon() {
  clearTimeout(backupTimer);
  backupTimer = setTimeout(() => {
    if (Object.keys(S.drafts).length) localStorage.setItem(BACKUP_KEY, JSON.stringify({ at: Date.now(), drafts: S.drafts }));
    else localStorage.removeItem(BACKUP_KEY);
  }, 800);
}

function offerRestore() {
  let saved;
  try { saved = JSON.parse(localStorage.getItem(BACKUP_KEY) || "null"); } catch (e) { saved = null; }
  if (!saved || !saved.drafts) return;
  const keys = Object.keys(saved.drafts).filter((k) => isNew(k) || !S.saved[k] || !same(saved.drafts[k], S.saved[k]));
  if (!keys.length) { localStorage.removeItem(BACKUP_KEY); return; }
  const when = new Date(saved.at).toLocaleString("zh-CN", { hour12: false });
  const banner = $("banner");
  banner.replaceChildren(h("span", {}, `上次（${when}）有 ${keys.length} 页没存的改动。`), h("span", { class: "space" }),
    h("button", { class: "btn primary small", type: "button", onclick: () => {
      for (const k of keys) { S.drafts[k] = saved.drafts[k]; if (isNew(k)) S.newCount = Math.max(S.newCount, Number(k.slice(4)) || 0); }
      banner.hidden = true; open(keys[0]); changed(); toast("已恢复，记得保存");
    } }, "恢复"),
    h("button", { class: "btn small", type: "button", onclick: () => { localStorage.removeItem(BACKUP_KEY); banner.hidden = true; } }, "丢掉"));
  banner.hidden = false;
}

// ---------- 版面编辑 ----------
function bindEditor() {
  document.execCommand("defaultParagraphSeparator", false, "p");
  document.execCommand("styleWithCSS", false, false);
  const body = $("body");
  body.addEventListener("focus", ensureParagraph);
  body.addEventListener("beforeinput", ensureParagraph);
  body.addEventListener("input", () => { decorateFigures(); bodyChanged(); });
  body.addEventListener("paste", async (e) => {
    const files = [...(e.clipboardData?.files || [])].filter((f) => f.type.startsWith("image/"));
    e.preventDefault();
    if (files.length) { for (const f of files) await insertImage(await readDataUrl(f)); return; }
    const text = e.clipboardData.getData("text/plain");
    if (text) document.execCommand("insertText", false, text);
  });
  addEventListener("dragover", (e) => e.preventDefault());
  addEventListener("drop", async (e) => {
    e.preventDefault();
    const files = [...(e.dataTransfer?.files || [])].filter((f) => f.type.startsWith("image/"));
    if (!files.length) return;
    const r = document.caretRangeFromPoint?.(e.clientX, e.clientY);
    if (r && body.contains(r.startContainer)) { const sel = getSelection(); sel.removeAllRanges(); sel.addRange(r); }
    for (const f of files) await insertImage(await readDataUrl(f));
  });
  $("title").addEventListener("input", () => edit(S.cur, (p) => setLangField(p, "title", S.lang, $("title").value)));
  $("title").addEventListener("keydown", (e) => { if (e.key === "Enter") { e.preventDefault(); body.focus(); } });
  $("search").addEventListener("input", () => { S.query = $("search").value.trim(); renderTree(); });
  $("newPage").addEventListener("click", newPage);
  document.addEventListener("selectionchange", updateToolbarState);
  addEventListener("keydown", onKey);
  addEventListener("beforeunload", (e) => { if (Object.keys(S.drafts).length) { e.preventDefault(); e.returnValue = ""; } });
}

let lastRange = null;
document.addEventListener("selectionchange", () => {
  const sel = getSelection();
  if (sel.rangeCount && $("body").contains(sel.getRangeAt(0).startContainer)) lastRange = sel.getRangeAt(0).cloneRange();
});
function restoreRange() {
  const body = $("body");
  const sel = getSelection();
  // 光标本来就在正文里（点工具栏不抢焦点）：别动它
  if (document.activeElement === body && sel.rangeCount && body.contains(sel.getRangeAt(0).startContainer)) return;
  body.focus();
  if (lastRange && body.contains(lastRange.startContainer)) { sel.removeAllRanges(); sel.addRange(lastRange); }
  else { const r = document.createRange(); r.selectNodeContents(body); r.collapse(false); sel.removeAllRanges(); sel.addRange(r); }
}

// 空的正文先放一个空段落再打字（不然 Chrome 把第一行打成光秃秃的字，不在段落里）
function ensureParagraph() {
  const body = $("body");
  const bare = !body.firstChild || [...body.childNodes].every((n) => n.nodeName === "BR" || (n.nodeType === Node.TEXT_NODE && n.textContent === ""));
  if (!bare) return;
  const p = document.createElement("p");
  p.append(document.createElement("br"));
  body.replaceChildren(p);
  const r = document.createRange();
  r.setStart(p, 0);
  r.collapse(true);
  getSelection().removeAllRanges();
  getSelection().addRange(r);
}

// 列表自己做（Chrome 的 insertUnorderedList 会在 <p> 里套 <ul>，回车后光标乱跑）：选中的每一行进 / 出列表
function toggleList() {
  restoreRange();
  const body = $("body");
  const sel = getSelection();
  if (!sel.rangeCount) return;
  const range = sel.getRangeAt(0);
  const lines = [];
  for (const b of [...body.children]) {
    if (!range.intersectsNode(b) && !b.contains(range.startContainer)) continue;
    if (b.tagName === "UL" || b.tagName === "OL") { for (const li of b.children) if (range.intersectsNode(li)) lines.push(li); }
    else if (!b.dataset.img) lines.push(b);
  }
  if (!lines.length) return;
  const allList = lines.every((l) => l.tagName === "LI");
  let last = null;
  if (allList) {
    for (const li of lines) {
      const ul = li.parentNode;
      const p = document.createElement("p");
      p.append(...li.childNodes);
      if (!p.firstChild) p.append(document.createElement("br"));
      // 把列表从这一项断开：前面的留在原列表，后面的挪进新列表
      const rest = [];
      for (let n = li.nextSibling; n; n = n.nextSibling) rest.push(n);
      li.remove();
      ul.after(p);
      if (rest.length) { const tail = document.createElement(ul.tagName); tail.append(...rest); p.after(tail); }
      if (!ul.children.length) ul.remove();
      last = p;
    }
  } else {
    for (const b of lines) {
      if (b.tagName === "LI") { last = b; continue; }
      const li = document.createElement("li");
      li.append(...b.childNodes);
      if (!li.firstChild) li.append(document.createElement("br"));
      const prev = b.previousElementSibling;
      if (prev && prev.tagName === "UL") { prev.append(li); b.remove(); }
      else { const ul = document.createElement("ul"); ul.append(li); b.replaceWith(ul); }
      const next = li.parentNode.nextElementSibling;
      if (next && next.tagName === "UL") { li.parentNode.append(...next.children); next.remove(); }
      last = li;
    }
  }
  if (last) {
    const r = document.createRange();
    r.selectNodeContents(last);
    r.collapse(false);
    sel.removeAllRanges();
    sel.addRange(r);
    lastRange = r.cloneRange();
  }
  bodyChanged();
  updateToolbarState();
}

function cmd(name, arg) {
  restoreRange();
  document.execCommand(name, false, arg);
  decorateFigures();
  bodyChanged();
  updateToolbarState();
}

function currentBlock() {
  const sel = getSelection();
  if (!sel.rangeCount) return null;
  let n = sel.getRangeAt(0).startContainer;
  const body = $("body");
  while (n && n.parentNode !== body) n = n.parentNode;
  return n && n.parentNode === body ? n : null;
}

function toggleHeading() {
  restoreRange();
  const b = currentBlock();
  cmd("formatBlock", b && b.tagName === "H3" ? "<p>" : "<h3>");
}

function applyColor(name) {
  restoreRange();
  if (name === null) { document.execCommand("foreColor", false, S.meta.page.text); }
  else document.execCommand("foreColor", false, S.meta.styles[name]);
  // foreColor 出来的是 <font color>：换成带颜色名的（同色的名字不止一个时，记住作者挑的那个）
  for (const f of [...$("body").querySelectorAll("font[color]")]) {
    const span = document.createElement("span");
    if (name !== null) { span.dataset.c = name; span.style.color = S.meta.styles[name]; }
    span.append(...f.childNodes);
    f.replaceWith(span);
  }
  bodyChanged();
}

// 在光标处放一个不可拆的小块（道具名、页链接）
function insertNodeAtCaret(node) {
  restoreRange();
  const sel = getSelection();
  const r = sel.getRangeAt(0);
  r.deleteContents();
  r.insertNode(node);
  const after = document.createRange();
  after.setStartAfter(node);
  after.collapse(true);
  sel.removeAllRanges();
  sel.addRange(after);
  lastRange = after.cloneRange();
  bodyChanged();
}

// 图单独一行：插在光标那一行下面（那一行是空的就换掉它）
async function insertImage(dataUrl, forWhat = "inline") {
  const r = await api("codex/image", { data: dataUrl, page: page(S.cur).id, for: forWhat });
  if (!r.ok) { toast(r.text || "图没存成"); return; }
  if (forWhat === "shot") { edit(S.cur, (p) => { p.shots = [...(p.shots || []), r.name]; }); renderShots(); renderProps(); return; }
  restoreRange();
  const body = $("body");
  const block = currentBlock();
  const fig = figure(r.name, S.ctx);
  if (block && block.tagName === "P" && block.textContent === "" ) block.replaceWith(fig);
  else if (block) block.after(fig);
  else body.append(fig);
  if (!fig.nextSibling) { const p = document.createElement("p"); p.append(document.createElement("br")); fig.after(p); }
  decorateFigures();
  bodyChanged();
  toast(`已插入图 ${r.name}（${r.width}×${r.height}）`);
}

async function pickImage(forWhat) {
  const urls = await chooseImages(forWhat === "inline");
  for (const u of urls) await insertImage(u, forWhat);
}

async function insertItem() {
  const id = await pick("引用道具", S.meta.items.map((it) => ({ id: it.id, name: it.name || it.id, sub: it.id, color: rarityText(it.rarity) })));
  if (id) insertNodeAtCaret(itemChip(id, S.ctx));
}
async function insertLink() {
  const id = await pick("链接到页", Object.values(S.saved).map((p) => ({ id: p.id, name: p.display_name, sub: p.id })));
  if (id) insertNodeAtCaret(linkChip(id, S.ctx));
}
const rarityText = (r) => ["#5c5c5c", "#2e7d32", "#1565c0", "#7b3fa0", "#a26b00", "#c62828"][r] || "#5c5c5c";

// ---------- 页面属性 ----------
function renderProps() {
  const p = page(S.cur);
  const props = $("props");
  const field = (label, ctl) => h("div", { class: "field" }, h("label", {}, label), h("div", { class: "ctl" }, ctl));
  const input = (value, onInput, attrs = {}) => { const el = h("input", { value: value ?? "", ...attrs }); el.addEventListener("input", () => onInput(el.value)); return el; };
  const cat = h("select", {}, ...S.meta.categories.map((c) => h("option", { value: c.id, selected: (p.category || "flow") === c.id }, c.name)));
  cat.addEventListener("change", () => edit(S.cur, (q) => { q.category = cat.value; }));
  const faith = h("input", { type: "checkbox", id: "needsFaith", checked: !!p.needs_faith });
  faith.addEventListener("change", () => edit(S.cur, (q) => { q.needs_faith = faith.checked; }));
  const up = h("button", { class: "btn small", type: "button", title: "在这一类里往前挪一位（马上保存）", html: ICONS.up, onclick: () => movePage(-1) });
  const down = h("button", { class: "btn small", type: "button", title: "往后挪一位（马上保存）", html: ICONS.down, onclick: () => movePage(1) });
  const relChips = (p.related || []).map((r) => chipTag(S.saved[r]?.display_name || r, () => edit(S.cur, (q) => { q.related = q.related.filter((x) => x !== r); renderProps(); })));
  const itemChips = (p.see_items || []).map((r) => chipTag(S.ctx.items[r]?.name || r, () => edit(S.cur, (q) => { q.see_items = q.see_items.filter((x) => x !== r); renderProps(); })));
  const thumbs = (p.shots || []).map((n) => h("div", { class: "thumb" }, h("img", { src: S.ctx.imgUrl(n) }), h("div", { class: "cap" }, n),
    h("button", { type: "button", title: "去掉这张页头图", onclick: () => { edit(S.cur, (q) => { q.shots = q.shots.filter((x) => x !== n); }); renderShots(); renderProps(); } }, "×")));
  props.replaceChildren(h("div", { class: "props" },
    h("h3", {}, "页面"),
    field("id", input(p.id, (v) => { edit(S.cur, (q) => { q.id = v.trim(); }); renderNote(); }, { spellcheck: "false" })),
    field("中文标题", input(p.display_name, (v) => { edit(S.cur, (q) => { q.display_name = v; }); if (S.lang === "zh") $("title").value = v; })),
    field("英文标题", input(p.display_names?.en, (v) => { edit(S.cur, (q) => setLangField(q, "title", "en", v)); if (S.lang === "en") $("title").value = v; }, { placeholder: "空着 = 用中文" })),
    field("分类", cat),
    field("位置", h("span", { style: { flex: 1 } }, `这一类的第 ${(p.order || 0) + 1} 页`), up, down),
    field("", h("label", { style: { display: "flex", gap: "8px", alignItems: "center" } }, faith, "奉神之后才列出")),
    h("h3", {}, "相关"),
    h("div", { class: "hint" }, "页尾「相关」里列出的页或词条"),
    h("div", { class: "chips" }, ...relChips, h("button", { class: "btn small", type: "button", onclick: addRelated }, "＋ 添加")),
    h("h3", {}, "相关道具"),
    h("div", { class: "chips" }, ...itemChips, h("button", { class: "btn small", type: "button", onclick: addSeeItem }, "＋ 添加")),
    h("h3", {}, "页头图"),
    h("div", { class: "hint" }, "页标题下面的大图。正文里的图用工具栏的「图片」，或直接把图拖进来、Ctrl+V 粘贴截图。"),
    h("div", { class: "thumbs" }, ...thumbs),
    h("div", {}, h("button", { class: "btn small", type: "button", onclick: () => pickImage("shot") }, "＋ 添加页头图")),
  ));
}

function chipTag(text, onRemove) {
  return h("span", { class: "chip-tag" }, text, h("button", { type: "button", title: "去掉", onclick: onRemove }, "×"));
}

async function addRelated() {
  const rows = Object.values(S.saved).map((p) => ({ id: p.id, name: p.display_name, sub: p.id })).concat(S.meta.terms.map((t) => ({ id: t, name: t, sub: "词条" })));
  const id = await pick("添加相关的页或词条", rows);
  if (id) { edit(S.cur, (q) => { q.related = [...new Set([...(q.related || []), id])]; }); renderProps(); }
}
async function addSeeItem() {
  const id = await pick("添加相关道具", S.meta.items.map((it) => ({ id: it.id, name: it.name || it.id, sub: it.id, color: rarityText(it.rarity) })));
  if (id) { edit(S.cur, (q) => { q.see_items = [...new Set([...(q.see_items || []), id])]; }); renderProps(); }
}

// ---------- 存、删、新建、挪、同步 ----------
async function save(key = S.cur, quiet = false) {
  if (!S.drafts[key]) { if (!quiet) toast("没有改动"); return true; }
  const p = page(key);
  if (!isNew(key) && p.id !== key && !(await confirmBox("另存成新的一页？", `改了 id：会存成新的一页「${p.id}」，原来的「${key}」还在。不要原来那页的话，之后用 文件 → 删除这一页。`, "另存"))) return false;
  let r;
  try { r = await api("codex/save", { page: norm(p) }); } catch (e) { toast("后台没有响应，没存成"); return false; }
  if (!r.ok) {
    if (key === S.cur) { S.errors = r.errors; renderStatus(); showProblems(); }
    toast(`「${titleOf(p) || p.id}」有 ${r.errors.length} 个问题，没存`);
    return false;
  }
  delete S.drafts[key];
  setSaved(r.pages);
  S.touched = r.touched;
  if (S.cur === key) S.cur = r.page.id;
  backupSoon();
  if (!quiet) toast(`已保存「${titleOf(r.page)}」`);
  if (S.cur === r.page.id) { renderProps(); renderNote(); renderTitle(); }
  renderTree(); renderStatus();
  return true;
}

async function saveAll() {
  for (const key of Object.keys(S.drafts)) if (!(await save(key, true))) { open(key); return false; }
  toast("全部已保存");
  return true;
}

async function sync() {
  if (Object.keys(S.drafts).length && !(await saveAll())) return;
  toast("正在推到仓库……", 8000);
  const r = await api("sync", { message: "百科编辑器同步" });
  S.touched = r.ok ? 0 : S.touched;
  toast(r.text, 6000);
  renderStatus();
}

function newPage() {
  S.newCount += 1;
  const key = "new:" + S.newCount;
  const cur = S.cur ? page(S.cur) : null;
  let id = "new_page", n = 1;
  const taken = new Set([...Object.keys(S.saved), ...Object.values(S.drafts).map((p) => p.id)]);
  while (taken.has(id)) id = `new_page_${++n}`;
  const catPages = Object.values(S.saved).filter((p) => (p.category || "flow") === (cur?.category || "flow"));
  S.drafts[key] = { id, display_name: "新的一页", category: cur?.category || "flow", order: catPages.length, text: "" };
  open(key);
  changed();
  $("title").focus();
  $("title").select();
}

async function deletePage() {
  const p = page(S.cur);
  if (isNew(S.cur)) { delete S.drafts[S.cur]; changed(); open(sortedKeys()[0]); return; }
  if (!(await confirmBox("删除这一页？", `「${titleOf(p)}」（${S.cur}）的 JSON、.tres 和只有这一页用的图都会删掉。同步之前还能从仓库找回。`, "删除", true))) return;
  const r = await api("codex/delete", { id: S.cur });
  if (!r.ok) { toast(r.text); return; }
  delete S.drafts[S.cur];
  setSaved(r.pages);
  S.touched = r.touched;
  open(sortedKeys()[0]);
  toast("已删除");
}

function discard() {
  if (!S.drafts[S.cur]) { toast("这一页没有改动"); return; }
  if (isNew(S.cur)) { deletePage(); return; }
  delete S.drafts[S.cur];
  changed();
  renderPage();
  toast("已放弃这一页的改动");
}

async function movePage(step) {
  const key = S.cur;
  const p = page(key);
  if (isNew(key)) { toast("先保存这一页"); return; }
  const to = Math.max(0, (p.order || 0) + step);
  if (to === (p.order || 0)) return;
  edit(key, (q) => { q.order = to; });
  if (await save(key, true)) toast(`挪到第 ${to + 1} 页，已保存`);
  renderProps();
}

// ---------- 查找替换（全部页） ----------
async function findReplace() {
  const find = h("input", { placeholder: "找什么（标题、中英正文都找）" });
  const repl = h("input", { placeholder: "换成" });
  const hits = h("div", { class: "pick-list", style: { height: "260px" } });
  const collect = () => {
    const q = find.value;
    const out = [];
    if (!q) return out;
    for (const key of sortedKeys()) {
      const p = page(key);
      for (const [field, lang] of [["title", "zh"], ["title", "en"], ["body", "zh"], ["body", "en"]]) {
        const s = field === "title" ? titleOf(p, lang) : textOf(p, lang);
        let at = s.indexOf(q);
        while (at >= 0) { out.push({ key, field, lang, snippet: s.slice(Math.max(0, at - 14), at + q.length + 14).replace(/\n/g, " ") }); at = s.indexOf(q, at + q.length); }
      }
    }
    return out;
  };
  const fill = () => {
    const list = collect();
    hits.replaceChildren(...list.slice(0, 300).map((x) => h("div", { class: "opt", onclick: () => { open(x.key); } },
      h("span", {}, titleOf(page(x.key)) || x.key), h("span", { class: "sub" }, `${x.lang === "en" ? "英" : "中"}${x.field === "title" ? "标题" : "正文"}：…${x.snippet}…`))));
    count.textContent = find.value ? `${list.length} 处，${new Set(list.map((x) => x.key)).size} 页` : "";
  };
  const count = h("div", { class: "hint" });
  find.addEventListener("input", fill);
  const go = await dialog({ title: "在全部页里查找替换", width: "640px", body: [find, repl, count, hits],
    buttons: [{ label: "全部替换并保存", value: "all", cls: "primary" }, { label: "关闭", value: null }] });
  if (go !== "all" || !find.value) return;
  const list = collect();
  const keys = [...new Set(list.map((x) => x.key))];
  for (const key of keys) edit(key, (p) => {
    for (const lang of ["zh", "en"]) {
      setLangField(p, "title", lang, titleOf(p, lang).split(find.value).join(repl.value));
      setLangField(p, "body", lang, textOf(p, lang).split(find.value).join(repl.value));
    }
  });
  renderPage();
  if (await saveAll()) toast(`替换了 ${list.length} 处（${keys.length} 页），已保存`);
}

// ---------- 状态栏 ----------
function missingGlyphs() {
  const p = page(S.cur);
  const seen = new Set();
  let out = "";
  for (const ch of titleOf(p) + textOf(p) + titleOf(p, "en") + textOf(p, "en")) {
    if (ch.codePointAt(0) < 0x80 || ch === "\n" || seen.has(ch) || S.charset.has(ch)) continue;
    seen.add(ch); out += ch;
  }
  return out;
}

function showProblems() {
  const cell = document.querySelector("#statusbar .problems");
  if (!cell || !S.errors.length) return;
  popover(cell, h("div", {}, ...S.errors.map((e) => h("div", { class: "row" }, h("b", {}, e.path), e.message))));
}

function renderStatus() {
  if (!S.meta || !S.cur) return;
  const bar = $("statusbar");
  const p = page(S.cur);
  const dirty = Object.keys(S.drafts).length;
  const cells = [];
  const cell = (cls, text, title, onclick) => { const c = h("span", { class: "cell " + cls + (onclick ? " click" : ""), title: title || "" }, h("span", { class: "led" }), text); if (onclick) c.addEventListener("click", onclick); return c; };
  cells.push(dirty ? cell("warn", S.drafts[S.cur] ? `这一页没存 · 共 ${dirty} 页没存` : `${dirty} 页没存`, "Ctrl+S 保存这一页", () => save()) : cell("", "已保存"));
  cells.push(S.errors.length ? cell("bad problems", `${S.errors.length} 个问题`, "点开看", showProblems) : cell("", "校验没问题"));
  if (S.touched) cells.push(cell("warn", `待同步 ${S.touched} 个文件`, "文件 → 保存并同步（Ctrl+Shift+S）推到仓库分支 editor-sync", sync));
  if (S.importing) cells.push(cell("warn", "正在导入新图……"));
  const miss = missingGlyphs();
  if (miss) cells.push(cell("warn", `字体缺 ${miss.length} 个字：${miss.slice(0, 12)}`, "游戏的字体只带用到的字。合并前要在云端补字（font_charset.py + subset_fonts.sh），游戏里才显示得出来"));
  cells.push(h("span", { class: "space" }));
  cells.push(h("span", { class: "cell" }, `${S.lang === "en" ? "英文" : "中文"}正文 ${visibleLength(textOf(p, S.lang))} 字`));
  cells.push(S.online ? cell("", "后台已连接") : cell("bad", "后台断开了：关掉窗口重新双击打开"));
  bar.replaceChildren(...cells);
}

// ---------- 菜单、工具栏、快捷键 ----------
function setLang(lang) { S.lang = lang; renderPage(); buildToolbar(); }
function togglePanel(cls) { $("main").classList.toggle(cls); localStorage.setItem("codex-" + cls, $("main").classList.contains(cls) ? "1" : ""); }
for (const cls of ["no-left", "no-right"]) if (localStorage.getItem("codex-" + cls)) document.getElementById("main")?.classList.add(cls);

// 颜色按游戏里的顺序：常用色 / 伤害类型 / 元素状态，各一组
function colorItems() {
  const out = [{ label: "默认颜色", action: () => applyColor(null) }, "-"];
  for (const name of S.meta.style_order) {
    if (!S.meta.styles[name]) continue;
    out.push({ label: COLOR_NAMES[name] || name, swatch: S.meta.styles[name], action: () => applyColor(name) });
    if (name === "faith" || name === "true") out.push("-");
  }
  return out;
}
let openColorMenu = () => {};
const COLOR_NAMES = { fg: "正文", dim: "暗", hp: "生命", armor: "护甲", stamina: "耐力", mana: "法力", heal: "治疗", grant: "增益", receive: "受益",
  warn: "警告", danger: "危险", good: "好", faith: "信仰", fire: "火焰", frost: "冰霜", thunder: "雷电", toxin: "毒素", true: "真实",
  scorch: "灼烧", chill: "冰冷", shock: "感电", poison: "中毒", bleed: "流血" };

function buildMenus() {
  const main = () => $("main").classList;
  menubar($("menubar"), [
    { title: "文件", items: () => [
      { label: "新建页", action: newPage },
      { label: "保存", key: "Ctrl+S", action: () => save() },
      { label: "全部保存", action: saveAll, disabled: !Object.keys(S.drafts).length },
      { label: "保存并同步", key: "Ctrl+Shift+S", action: sync }, "-",
      { label: "放弃这一页的改动", action: discard, disabled: !S.drafts[S.cur] },
      { label: "删除这一页…", action: deletePage }, "-",
      { label: "关闭", action: () => window.close() }] },
    { title: "编辑", items: () => [
      { label: "撤销", key: "Ctrl+Z", action: () => cmd("undo") },
      { label: "重做", key: "Ctrl+Y", action: () => cmd("redo") }, "-",
      { label: "在全部页里查找替换…", key: "Ctrl+H", action: findReplace }, "-",
      { label: "这一页往前挪", action: () => movePage(-1) },
      { label: "这一页往后挪", action: () => movePage(1) }] },
    { title: "插入", items: () => [
      { label: "图片…", action: () => pickImage("inline") },
      { label: "页头图…", action: () => pickImage("shot") }, "-",
      { label: "引用道具…", action: insertItem },
      { label: "链接到页…", action: insertLink }] },
    { title: "格式", items: () => [
      { label: "正文", action: () => cmd("formatBlock", "<p>") },
      { label: "小标题", action: () => cmd("formatBlock", "<h3>") }, "-",
      { label: "加粗", key: "Ctrl+B", action: () => cmd("bold") },
      { label: "斜体", key: "Ctrl+I", action: () => cmd("italic") },
      { label: "下划线", key: "Ctrl+U", action: () => cmd("underline") },
      { label: "删除线", action: () => cmd("strikeThrough") }, "-",
      { label: "列表", action: () => toggleList() },
      { label: "清除格式", action: () => cmd("removeFormat") }, "-",
      { label: "颜色…", action: () => openColorMenu() }] },
    { title: "视图", items: () => [
      { label: "页面列表", checked: !main().contains("no-left"), action: () => togglePanel("no-left") },
      { label: "页面属性", checked: !main().contains("no-right"), action: () => togglePanel("no-right") }, "-",
      { label: "中文", checked: S.lang === "zh", action: () => setLang("zh") },
      { label: "English", checked: S.lang === "en", action: () => setLang("en") }] },
  ]);
}

let tbState = {};
function buildToolbar() {
  const tb = $("toolbar");
  const fmt = (glyph, title, action, style) => tbButton({ glyph, title, action, glyphStyle: style });
  const colorBtn = tbButton({ glyph: "A", title: "颜色", glyphStyle: { borderBottom: "3px solid #c0392b", lineHeight: "16px" }, action: () => openColorMenu() });
  openColorMenu = () => {
    document.querySelector(".dropdown.colors")?.remove();
    const r = colorBtn.getBoundingClientRect();
    const drop = h("div", { class: "dropdown colors", style: { left: r.left + "px", top: r.bottom + 2 + "px" } });
    for (const it of colorItems()) {
      if (it === "-") { drop.append(h("div", { class: "sep" })); continue; }
      const row = h("div", { class: "item" }, it.swatch ? h("span", { class: "swatch", style: { background: it.swatch } }) : null, h("span", {}, it.label));
      row.addEventListener("mousedown", (e) => e.preventDefault());
      row.addEventListener("click", () => { drop.remove(); it.action(); });
      drop.append(row);
    }
    document.body.append(drop);
    setTimeout(() => document.addEventListener("mousedown", function off(e) { if (!drop.contains(e.target)) { drop.remove(); document.removeEventListener("mousedown", off); } }), 0);
  };
  const para = h("select", { class: "tb-select", title: "段落样式" }, h("option", { value: "p" }, "正文"), h("option", { value: "h3" }, "小标题"));
  para.addEventListener("change", () => cmd("formatBlock", `<${para.value}>`));
  tbState = {
    bold: fmt("B", "加粗（Ctrl+B）", () => cmd("bold"), { fontWeight: 700 }),
    italic: fmt("I", "斜体（Ctrl+I）", () => cmd("italic"), { fontStyle: "italic" }),
    underline: fmt("U", "下划线（Ctrl+U）", () => cmd("underline"), { textDecoration: "underline" }),
    strikeThrough: fmt("S", "删除线", () => cmd("strikeThrough"), { textDecoration: "line-through" }),
    insertUnorderedList: tbButton({ icon: "list", title: "列表（行首「· 」）", action: () => toggleList() }),
    para,
  };
  const seg = h("div", { class: "segmented", title: "编辑哪种语言" },
    h("button", { type: "button", class: S.lang === "zh" ? "on" : "", onclick: () => setLang("zh") }, "中文"),
    h("button", { type: "button", class: S.lang === "en" ? "on" : "", onclick: () => setLang("en") }, "English"));
  tb.replaceChildren(
    tbButton({ icon: "newpage", label: "新建页", action: newPage }),
    tbButton({ icon: "save", label: "保存", title: "保存这一页（Ctrl+S）", action: () => save() }),
    tbButton({ icon: "sync", label: "保存并同步", title: "保存，再把这次存过的文件推到仓库分支 editor-sync（Ctrl+Shift+S）", action: sync }),
    tbSep(),
    tbButton({ icon: "undo", title: "撤销（Ctrl+Z）", action: () => cmd("undo") }),
    tbButton({ icon: "redo", title: "重做（Ctrl+Y）", action: () => cmd("redo") }),
    tbSep(),
    para, tbState.bold, tbState.italic, tbState.underline, tbState.strikeThrough, colorBtn, tbState.insertUnorderedList,
    tbButton({ icon: "clear", title: "清除格式", action: () => cmd("removeFormat") }),
    tbSep(),
    tbButton({ icon: "image", label: "图片", title: "插一张图（也可以直接拖进来、Ctrl+V 粘贴截图）", action: () => pickImage("inline") }),
    tbButton({ icon: "item", label: "道具", title: "引用道具：游戏里显示成按稀有度上色的道具名", action: insertItem }),
    tbButton({ icon: "link", label: "链接", title: "链接到别的百科页", action: insertLink }),
    tbSpace(),
    seg,
    tbButton({ icon: "nav", title: "页面列表", action: () => togglePanel("no-left") }),
    tbButton({ icon: "panel", title: "页面属性", action: () => togglePanel("no-right") }),
  );
}

function updateToolbarState() {
  if (!tbState.bold) return;
  const inBody = $("body").contains(getSelection().anchorNode);
  for (const k of ["bold", "italic", "underline", "strikeThrough"]) tbState[k].classList.toggle("on", inBody && document.queryCommandState(k));
  const b = inBody ? currentBlock() : null;
  tbState.insertUnorderedList.classList.toggle("on", !!b && b.tagName === "UL");
  tbState.para.value = b && b.tagName === "H3" ? "h3" : "p";
}

function onKey(e) {
  const k = e.key.toLowerCase();
  if ((e.ctrlKey || e.metaKey) && k === "s") { e.preventDefault(); e.shiftKey ? sync() : save(); }
  else if ((e.ctrlKey || e.metaKey) && k === "h") { e.preventDefault(); findReplace(); }
  else if ((e.ctrlKey || e.metaKey) && !e.shiftKey && ["b", "i", "u"].includes(k) && $("body").contains(document.activeElement || null)) {
    e.preventDefault(); cmd({ b: "bold", i: "italic", u: "underline" }[k]);
  }
}

// 测试用
window.__codex = { S, htmlToText, textToHtml, page, save, open, norm };
boot().catch((e) => { document.body.prepend(h("div", { class: "banner" }, "打不开：" + e.message)); console.error(e); });
