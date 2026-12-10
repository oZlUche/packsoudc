// 468：事件编辑器（独立程序版）。左：事件列表；中：游戏里那本事件书，标题、正文、选项直接在书页上改；
// 右：事件属性（场景、配图、挂在哪、事件链）和选中选项的条件 / 后果（字段表从游戏的类里读，见 form.js）；下：状态栏
import { api, startSession, h, ICONS, tbButton, tbSep, tbSpace, menubar, confirmBox, pick, toast, popover, chooseImages, readDataUrl } from "./app.js";
import { textToHtml, htmlToText, itemChip, visibleLength } from "./format.js";
import { RichText, colorItems, colorMenu } from "./richtext.js";
import { renderForm, canon } from "./form.js";

const $ = (id) => document.getElementById(id);
const S = {
  meta: null, schema: null, ctx: null,
  saved: {}, drafts: {}, used: {},
  cur: null, lang: "zh", newCount: 0,
  tab: "event", opt: null,
  check: { errors: [], warnings: [], options: [], chain: [], placement: [] },
  touched: 0, importing: false, online: true, query: "",
  zoom: localStorage.getItem("events-zoom") || "fit",
};
const BACKUP_KEY = "events-drafts";
let rt = null;

// ---------- 数据 ----------
const ev = (key) => S.drafts[key] || S.saved[key];
const isNew = (key) => key.startsWith("new:");
const clone = (o) => JSON.parse(JSON.stringify(o));
const titleOf = (e, lang = "zh") => (lang === "zh" ? e.title : e.titles?.[lang]) || "";
const textOf = (e, lang = "zh") => (lang === "zh" ? e.text : e.texts?.[lang]) || "";
const labelOf = (o, lang = "zh") => (lang === "zh" ? o.label : o.labels?.[lang]) || "";

// 和导出器一样：默认值不写（比较「改没改」、发给后台都用它）。事件自己的字段默认都是空的；选项按字段表比（空字符串不一定是默认）
function norm(e) {
  const out = {};
  for (const [k, v] of Object.entries(e || {})) {
    if (v === "" || v === null || v === undefined) continue;
    if (Array.isArray(v) && !v.length) continue;
    if (typeof v === "object" && !Array.isArray(v) && !Object.keys(v).length) continue;
    out[k] = k === "options" && Array.isArray(v) ? v.map((o) => canon(S.schema, "EventOption", o)) : v;
  }
  return out;
}
function sortKeys(o) {
  if (Array.isArray(o)) return o.map(sortKeys);
  if (o && typeof o === "object") return Object.fromEntries(Object.keys(o).sort().map((k) => [k, sortKeys(o[k])]));
  return o;
}
const same = (a, b) => JSON.stringify(sortKeys(norm(a))) === JSON.stringify(sortKeys(norm(b)));

// 草稿可以在、但和盘上一样（右栏的表单一直改同一份草稿，改回原样时不能把它扔掉）：「没存」按内容比
const isDirty = (key) => !!S.drafts[key] && (isNew(key) || !same(S.drafts[key], S.saved[key]));
const dirtyKeys = () => Object.keys(S.drafts).filter(isDirty);
function draftOf(key) { if (!S.drafts[key]) S.drafts[key] = clone(S.saved[key]); return S.drafts[key]; }
function edit(key, fn) { fn(draftOf(key)); changed(); }

// 中文写原字段，别的语言写进 titles / texts / labels（空 = 用中文）
function setLang(obj, base, table, lang, value) {
  if (lang === "zh") { obj[base] = value; return; }
  obj[table] = { ...(obj[table] || {}) };
  if (value === "") delete obj[table][lang]; else obj[table][lang] = value;
  if (!Object.keys(obj[table]).length) delete obj[table];
}

function setSaved(list, used) {
  S.saved = {};
  for (const e of list) S.saved[e.id] = e;
  if (used) S.used = used;
}

// ---------- 启动 ----------
async function boot() {
  const [meta, list] = await Promise.all([api("events/meta"), api("events/list")]);
  S.meta = meta;
  S.schema = meta.schema;
  const items = Object.fromEntries(meta.items.map((it) => [it.id, it]));
  S.ctx = { styles: meta.styles, rarity: meta.rarity, items, pages: {}, raw: {}, textColor: meta.book.ink, imgUrl: () => "" };
  S.charset = new Set(meta.charset.split("\n"));
  setSaved(list.events, list.used);
  await loadRawTokens();
  const b = meta.book, root = document.documentElement.style;
  root.setProperty("--ink", b.ink);
  root.setProperty("--body-size", b.body_size + "px");
  root.setProperty("--key-art", `url("${b.key_art}")`);
  root.setProperty("--key-hover-art", `url("${b.key_hover_art}")`);
  root.setProperty("--key-h", (b.key_height || 56) + "px");
  root.setProperty("--key-size", (b.key_label?.size || 22) + "px");
  root.setProperty("--key-ink", b.key_label?.colors?.normal || b.ink);
  root.setProperty("--key-indent", b.option_indent + "px");
  $("book").style.backgroundImage = `url("${b.art}")`;
  const L = b.layout;
  $("book").style.width = L.size[0] + "px"; $("book").style.height = L.size[1] + "px";
  $("panel").style.left = L.panel_at[0] + "px"; $("panel").style.top = L.panel_at[1] + "px";
  $("panel").style.width = b.panel[0] + "px"; $("panel").style.height = b.panel[1] + "px";
  rt = new RichText($("body"), { ctx: S.ctx, defaultColor: b.ink, onChange: (text) => edit(S.cur, (e) => setLang(e, "text", "texts", S.lang, text)) });
  buildMenus(); buildToolbar(); bindEditor();
  addEventListener("resize", layoutBook);
  const want = new URLSearchParams(location.search).get("event");
  open(want && S.saved[want] ? want : sortedKeys()[0]);
  offerRestore();
  startSession((r, ok) => { S.online = ok; if (r) { S.touched = r.touched; S.importing = r.importing; } renderStatus(); });
}

async function loadRawTokens() {
  const set = new Set();
  for (const e of Object.values(S.saved)) for (const t of [titleOf(e), textOf(e), textOf(e, "en")]) for (const m of t.matchAll(/\{[a-z_]+:[^{}\n]*\}|\{[a-z_]+(\|[a-z_]+)?\}/g)) set.add(m[0]);
  try { const r = await api("events/tokens", { tokens: [...set] }); S.ctx.raw = r.tokens || {}; } catch (e) { S.ctx.raw = {}; }
}

// 标题里的记号（{enemy:…}{item:…}）换成游戏里显示的字（列表、窗口标题用）
const shownTitle = (t) => t.replace(/\{item:([a-z0-9_]+)\}/g, (m, id) => S.ctx.items[id]?.name || m).replace(/\{[a-z_]+:[^{}\n]*\}|\{[a-z_]+(\|[a-z_]+)?\}/g, (m) => S.ctx.raw[m] || m);

// ---------- 列表 ----------
function sortedKeys() {
  const keys = [...new Set([...Object.keys(S.saved), ...Object.keys(S.drafts)])];
  return keys.sort((a, b) => (isNew(a) !== isNew(b) ? (isNew(a) ? 1 : -1) : String(ev(a).id).localeCompare(String(ev(b).id))));
}

function renderTree() {
  const q = S.query.toLowerCase();
  const rows = [];
  for (const key of sortedKeys()) {
    const e = ev(key);
    if (q && !(titleOf(e) + " " + titleOf(e, "en") + " " + e.id).toLowerCase().includes(q)) continue;
    const row = h("div", { class: "row" + (key === S.cur ? " sel" : ""), title: e.id },
      isDirty(key) ? h("span", { class: "dot", title: "有没存的改动" }) : null,
      h("span", { class: "name" }, shownTitle(titleOf(e)) || "（没有标题）"),
      h("span", { class: "id" }, isNew(key) ? "未保存" : e.id),
      !isNew(key) && !S.used[e.id] ? h("span", { class: "badge", title: "节点规则、别的事件、预设图、章节都没用它（代码里直接调的事件也显示这个）" }, "没引用") : null);
    row.addEventListener("click", () => open(key));
    rows.push(row);
  }
  $("tree").replaceChildren(...(rows.length ? rows : [h("div", { class: "empty" }, "没有找到")]));
  $("tree").querySelector(".row.sel")?.scrollIntoView({ block: "nearest" });
}

// ---------- 打开 ----------
function open(key) {
  if (!key || !ev(key)) return;
  S.cur = key;
  S.tab = "event";
  S.opt = null;
  S.check = { errors: [], warnings: [], options: [], chain: [], placement: [] };
  renderAll();
  checkSoon(0);
}

function renderAll() {
  renderBook();
  renderProps();
  renderTree();
  renderTitle();
  renderStatus();
}

// 书页：有配图 = 左页图、右页标题正文选项；没配图 = 左页标题正文、右页只放选项（和事件屏一样）
function renderBook() {
  const e = ev(S.cur);
  const L = S.meta.book.layout;
  const hasArt = !!e.image;
  const place = (el, r) => Object.assign(el.style, { left: r[0] + "px", top: r[1] + "px", width: r[2] + "px", height: r[3] + "px" });
  const art = $("art"), col = $("textCol"), opts = $("options");
  art.hidden = !hasArt;
  if (hasArt) {
    place(art, L.image_rect);
    art.replaceChildren(h("img", { src: "/res/" + e.image.replace(/^res:\/\//, "") + "?v=" + (S.imgVer || 0), alt: "" }),
      h("div", { class: "art-tools" },
        h("button", { type: "button", onclick: pickImage }, "换图"),
        h("button", { type: "button", onclick: clearImage }, "去掉配图")));
  }
  place(col, hasArt ? L.text_rect : L.image_rect);
  col.classList.toggle("no-art", !hasArt);
  $("book").querySelector(".add-art")?.remove();
  if (!hasArt) $("panel").append(h("button", { class: "add-art", type: "button", onclick: pickImage, title: "也可以把图拖到书上，或 Ctrl+V 贴截图" }, "＋ 加配图"));
  // 选项：有图跟在正文后面；没图摆在右页（从标题下面那一行开始）
  if (hasArt) {
    let inline = col.querySelector(".options-inline");
    if (!inline) { inline = h("div", { class: "options-inline", id: "optionsInline" }); col.append(inline); }
    opts.hidden = true;
  } else {
    col.querySelector(".options-inline")?.remove();
    const top = (L.title_h || 52) + 22;
    place(opts, [L.text_rect[0], L.text_rect[1] + top, L.text_rect[2], L.text_rect[3] - top]);
    opts.hidden = false;
  }
  $("title").value = titleOf(e, S.lang);
  $("title").placeholder = S.lang === "zh" ? "事件标题" : `${S.lang} 标题（空着 = 用中文：${e.title || ""}）`;
  rt.text = textOf(e, S.lang);
  $("body").dataset.placeholder = S.lang === "zh" ? "在这里写正文……" : `${S.lang} 正文空着 = 游戏里用中文。直接在这里写。`;
  renderOptions();
  renderNote();
  layoutBook();
}

function optionsHost() { return $("optionsInline") || $("options"); }

function renderOptions() {
  const e = ev(S.cur);
  const host = optionsHost();
  const list = (e.options || []).map((o, i) => {
    const input = h("input", { value: labelOf(o, S.lang), spellcheck: "false", placeholder: S.lang === "zh" ? "选项的字" : `（${S.lang} 空着 = 用中文：${o.label || ""}）` });
    input.addEventListener("input", () => edit(S.cur, (d) => setLang(d.options[i], "label", "labels", S.lang, input.value)));
    input.addEventListener("focus", () => selectOption(i, false));
    const box = h("div", { class: "opt" + (S.tab === "option" && S.opt === i ? " sel" : ""), "data-i": i },
      h("div", { class: "key", onclick: () => input.focus() }, input),
      h("div", { class: "notes", onclick: () => selectOption(i, true) }));
    return box;
  });
  list.push(h("button", { class: "opt-add", type: "button", onclick: addOption }, "＋ 加一个选项"));
  host.replaceChildren(...list);
  renderOptionNotes();
}

// 选项底下一行小字：游戏里显示成什么（数换成实际的）、条件、后果 —— 编辑器自己的说明，游戏里没有
function renderOptionNotes() {
  const e = ev(S.cur);
  for (const box of optionsHost().querySelectorAll(".opt")) {
    const i = Number(box.dataset.i);
    const o = (e.options || [])[i] || {};
    const info = S.check.options[i];
    const notes = box.querySelector(".notes");
    const parts = [];
    if (info && info.label && info.label !== labelOf(o, S.lang)) parts.push(h("span", { class: "shown" }, `游戏里：${info.label}　`));
    for (const n of info ? info.notes : []) parts.push(h("span", { class: n.kind === "cond" ? "cond" : "" }, (n.kind === "cond" ? "条件：" : n.kind === "out" ? "后果：" : "") + n.text + "　"));
    if (info && !info.notes.length) parts.push(h("span", {}, "（什么也不做，点了就走）"));
    const errs = S.check.errors.filter((x) => x.path.startsWith(`options[${i}]`));
    if (errs.length) parts.push(h("span", { class: "bad" }, errs.map((x) => x.message).join("；")));
    notes.replaceChildren(...parts);
  }
}

// 书按画布宽缩放（或 100%）
function layoutBook() {
  const L = S.meta.book.layout;
  const avail = $("canvasScroll").clientWidth - 32;
  const s = S.zoom === "fit" ? Math.min(1, avail / L.size[0]) : Number(S.zoom);
  $("book").style.transform = `scale(${s})`;
  $("bookWrap").style.width = L.size[0] * s + "px";
  $("bookWrap").style.height = L.size[1] * s + "px";
}

function renderNote() {
  const e = ev(S.cur);
  const parts = [];
  if (!isNew(S.cur) && e.id !== S.cur) parts.push(`改了 id：保存后会另存成新的事件「${e.id}」，原来的「${S.cur}」还在（不要的话用 文件 → 删除这个事件）。`);
  parts.push("选项底下的小字是编辑器给你看的（条件、后果、游戏里显示的数），游戏里没有。点它在右边改条件和后果。");
  $("paperNote").textContent = parts.join(" ");
}

function renderTitle() {
  const e = ev(S.cur);
  document.title = `${shownTitle(e.title || "") || e.id}${isDirty(S.cur) ? " *" : ""} — 事件编辑器`;
}

// ---------- 改动 ----------
function changed() {
  renderTitle();
  renderTree();
  renderStatus();
  checkSoon();
  backupSoon();
}

let checkTimer = 0;
function checkSoon(ms = 500) {
  clearTimeout(checkTimer);
  checkTimer = setTimeout(async () => {
    const key = S.cur;
    try {
      const r = await api("events/check", { event: norm(ev(key)), lang: S.lang });
      if (key !== S.cur) return;
      S.check = r;
      renderOptionNotes();
      renderCheckParts();
      renderStatus();
    } catch (e) { /* 后台断了：状态栏会写 */ }
  }, ms);
}

let backupTimer = 0;
function backupSoon() {
  clearTimeout(backupTimer);
  backupTimer = setTimeout(() => {
    const keys = dirtyKeys();
    if (keys.length) localStorage.setItem(BACKUP_KEY, JSON.stringify({ at: Date.now(), drafts: Object.fromEntries(keys.map((k) => [k, S.drafts[k]])) }));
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
  banner.replaceChildren(h("span", {}, `上次（${when}）有 ${keys.length} 个事件没存的改动。`), h("span", { class: "space" }),
    h("button", { class: "btn primary small", type: "button", onclick: () => {
      for (const k of keys) { S.drafts[k] = saved.drafts[k]; if (isNew(k)) S.newCount = Math.max(S.newCount, Number(k.slice(4)) || 0); }
      banner.hidden = true; open(keys[0]); changed(); toast("已恢复，记得保存");
    } }, "恢复"),
    h("button", { class: "btn small", type: "button", onclick: () => { localStorage.removeItem(BACKUP_KEY); banner.hidden = true; } }, "丢掉"));
  banner.hidden = false;
}

// ---------- 选项 ----------
function selectOption(i, toPanel = true) {
  S.opt = i;
  S.tab = "option";
  for (const box of optionsHost().querySelectorAll(".opt")) box.classList.toggle("sel", Number(box.dataset.i) === i);
  renderProps();
  if (toPanel) $("props").scrollTop = 0;
}

function addOption() {
  edit(S.cur, (e) => { e.options = [...(e.options || []), { label: "新选项" }]; });
  const i = ev(S.cur).options.length - 1;
  renderOptions();
  selectOption(i);
  const input = optionsHost().querySelector(`.opt[data-i="${i}"] input`);
  if (input) { input.focus(); input.select(); }
}

function moveOption(step) {
  const i = S.opt;
  const n = (ev(S.cur).options || []).length;
  if (i === null || i + step < 0 || i + step >= n) return;
  edit(S.cur, (e) => { const o = e.options; [o[i], o[i + step]] = [o[i + step], o[i]]; });
  S.opt = i + step;
  renderOptions();
  selectOption(S.opt);
}

function copyOption() {
  const i = S.opt;
  if (i === null) return;
  edit(S.cur, (e) => { e.options.splice(i + 1, 0, clone(e.options[i])); });
  renderOptions();
  selectOption(i + 1);
}

async function deleteOption() {
  const i = S.opt;
  if (i === null) return;
  const o = ev(S.cur).options[i];
  if (!(await confirmBox("删掉这个选项？", `「${o.label || "（没有字）"}」和它的条件、后果都会删掉（保存之前还能用 文件 → 放弃改动 找回）。`, "删掉", true))) return;
  edit(S.cur, (e) => { e.options.splice(i, 1); });
  S.opt = null;
  S.tab = "event";
  renderOptions();
  renderProps();
}

// ---------- 配图 ----------
async function setImage(dataUrl) {
  const e = ev(S.cur);
  const r = await api("events/image", { data: dataUrl, event: e.id });
  if (!r.ok) { toast(r.text || "图没存成"); return; }
  S.imgVer = Date.now();
  edit(S.cur, (d) => { d.image = r.path; });
  renderBook();
  renderProps();
  toast(`配图已存成 ${r.path.replace("res://", "")}（${r.width}×${r.height}）`);
}
async function pickImage() { const [u] = await chooseImages(false); if (u) await setImage(u); }
function clearImage() { edit(S.cur, (d) => { delete d.image; }); renderBook(); renderProps(); }

// ---------- 右栏 ----------
function renderProps() {
  const e = ev(S.cur);
  const tabs = h("div", { class: "tabs" },
    h("button", { type: "button", class: S.tab === "event" ? "on" : "", onclick: () => { S.tab = "event"; S.opt = null; renderOptions(); renderProps(); } }, "事件"),
    ...(e.options || []).map((o, i) => h("button", { type: "button", class: S.tab === "option" && S.opt === i ? "on" : "", title: o.label || "", onclick: () => selectOption(i) }, `选项 ${i + 1}`)));
  const body = S.tab === "option" && S.opt !== null && (e.options || [])[S.opt] ? optionPanel(S.opt) : eventPanel();
  $("props").replaceChildren(tabs, body);
}

const field = (label, ...ctl) => h("div", { class: "field" }, h("label", {}, label), h("div", { class: "ctl" }, ...ctl));
function textInput(value, onInput, attrs = {}) { const el = h("input", { value: value ?? "", ...attrs }); el.addEventListener("input", () => onInput(el.value)); return el; }

function eventPanel() {
  const e = ev(S.cur);
  const scene = h("select", {}, ...S.meta.scenes.map(([id, name]) => h("option", { value: id, selected: (e.scene || "") === id }, name)));
  scene.addEventListener("change", () => edit(S.cur, (d) => { if (scene.value) d.scene = scene.value; else delete d.scene; }));
  const otherLangs = S.meta.langs.filter((l) => l !== "zh");
  const rules = h("select", {}, ...S.meta.rules.map((r) => h("option", { value: r, selected: r === "standard" }, r)));
  const type = h("select", {}, ...S.meta.node_types.map(([t, n]) => h("option", { value: t, selected: t === "event" }, `${n}（${t}）`)));
  const weight = h("input", { type: "number", value: 1, min: 0, step: 1 });
  return h("div", { class: "props" },
    h("h3", {}, "事件"),
    field("id", textInput(e.id, (v) => { edit(S.cur, (d) => { d.id = v.trim(); }); renderNote(); }, { spellcheck: "false" })),
    field("中文标题", textInput(e.title, (v) => { edit(S.cur, (d) => { d.title = v; }); if (S.lang === "zh") $("title").value = v; })),
    ...otherLangs.map((l) => field(`${l} 标题`, textInput(e.titles?.[l], (v) => { edit(S.cur, (d) => setLang(d, "title", "titles", l, v)); if (S.lang === l) $("title").value = v; }, { placeholder: "空着 = 用中文" }))),
    field("场景", scene),
    h("h3", {}, "配图"),
    e.image ? h("div", { class: "hint" }, e.image.replace("res://", "")) : h("div", { class: "hint" }, "没有配图：标题和正文在左页，选项在右页。可以把图拖到书上，或 Ctrl+V 贴截图。"),
    h("div", { class: "row-btns" }, h("button", { class: "btn small", type: "button", onclick: pickImage }, e.image ? "换图…" : "＋ 加配图…"),
      e.image ? h("button", { class: "btn small", type: "button", onclick: clearImage }, "去掉配图") : null),
    h("h3", {}, "挂在哪"),
    h("div", { class: "hint" }, "地图上的点按「节点规则」抽事件。挂上 = 这种点会按权重抽到它（先保存事件）。"),
    h("div", { class: "place", id: "placement" }),
    h("div", { class: "attach" }, rules, type, weight),
    h("div", { class: "row-btns" },
      h("button", { class: "btn small", type: "button", onclick: () => attach(rules.value, type.value, Number(weight.value) || 0) }, "挂上 / 改权重"),
      h("button", { class: "btn small", type: "button", onclick: () => attach(rules.value, type.value, 0) }, "摘下")),
    h("h3", {}, "事件链"),
    h("div", { class: "hint" }, "这个事件的选项接到哪些事件、谁接到它。点蓝字打开那个事件。"),
    h("div", { class: "chain", id: "chain" }),
  );
}

// 校验回来只换这两块（不重画整个右栏，免得正在打的字丢焦点）；选项卡片上的说明也就地换
function renderCheckParts() {
  const place = $("placement");
  if (place) place.replaceChildren(...(S.check.placement.length ? S.check.placement.map((t) => h("div", {}, t)) : [h("div", { class: "hint" }, "（没有挂在任何节点规则下）")]));
  const chain = $("chain");
  if (chain) chain.replaceChildren(...S.check.chain.map((l) => {
    const can = l.id && l.id !== ev(S.cur).id && (S.saved[l.id] || S.drafts[l.id]);
    const el = h("div", { class: "cl" + (can ? " jump" : ""), style: { paddingLeft: 6 + l.depth * 16 + "px" } }, l.text);
    if (can) el.addEventListener("click", () => open(l.id));
    return el;
  }));
  if (S.tab === "option" && S.opt !== null) {
    const info = S.check.options[S.opt];
    if (!info) return;
    const conds = info.notes.filter((n) => n.kind === "cond").map((n) => n.text);
    const outs = info.notes.filter((n) => n.kind === "out").map((n) => n.text);
    for (const [name, list] of [["requires", conds], ["outcomes", outs]]) {
      const cards = $("props").querySelectorAll(`.objs[data-field="${name}"] > .card`);
      cards.forEach((card, i) => {
        let note = card.querySelector(":scope > .card-note");
        if (!note) { note = h("div", { class: "card-note" }); card.firstChild.after(note); }
        note.textContent = list[i] || "";
        note.hidden = !list[i];
      });
    }
  }
}

function optionPanel(i) {
  const e = ev(S.cur);
  const o = e.options[i];
  const info = S.check.options[i];
  // 表单直接改草稿里的那个选项
  const form = renderForm(S.schema, "EventOption", draftOf(S.cur).options[i], changed, { langs: S.meta.langs, notes: info ? { requires: info.notes.filter((n) => n.kind === "cond").map((n) => n.text), outcomes: info.notes.filter((n) => n.kind === "out").map((n) => n.text) } : null });
  return h("div", { class: "props" },
    h("div", { class: "opt-head" }, h("span", { class: "t" }, `选项 ${i + 1}：${o.label || "（没有字）"}`),
      h("button", { class: "btn small icon", type: "button", title: "往前挪", html: ICONS.up, onclick: () => moveOption(-1) }),
      h("button", { class: "btn small icon", type: "button", title: "往后挪", html: ICONS.down, onclick: () => moveOption(1) }),
      h("button", { class: "btn small", type: "button", title: "在后面复制一份", onclick: copyOption }, "复制"),
      h("button", { class: "btn small danger", type: "button", onclick: deleteOption }, "删除")),
    h("div", { class: "hint" }, "选项的字直接在书上改。条件全满足才能选；后果按顺序发生。"),
    form);
}

async function attach(rules, type, weight) {
  const e = ev(S.cur);
  if (isDirty(S.cur) && !(await save(S.cur, true))) return;
  const r = await api("events/attach", { id: e.id, rules, type, weight });
  if (!r.ok) { toast(r.errors.map((x) => x.message).join("；")); return; }
  S.used = r.used; S.touched = r.touched;
  S.check.placement = r.placement;
  renderCheckParts(); renderTree(); renderStatus();
  toast(weight > 0 ? `已挂到 ${rules} · ${type}（权重 ${weight}）` : `已从 ${rules} · ${type} 摘下`);
}

// ---------- 存、删、新建、同步 ----------
async function save(key = S.cur, quiet = false) {
  if (!isDirty(key)) {
    if (S.drafts[key]) { delete S.drafts[key]; if (key === S.cur) renderProps(); }     // 右栏的表单换成盘上那一份
    if (!quiet) toast("没有改动");
    return true;
  }
  const e = ev(key);
  if (!isNew(key) && e.id !== key && !(await confirmBox("另存成新的事件？", `改了 id：会存成新的事件「${e.id}」，原来的「${key}」还在。不要原来那个的话，之后用 文件 → 删除这个事件。`, "另存"))) return false;
  let r;
  try { r = await api("events/save", { event: norm(e) }); } catch (err) { toast("后台没有响应，没存成"); return false; }
  if (!r.ok) {
    if (key === S.cur) { S.check.errors = r.errors; renderStatus(); renderOptionNotes(); showProblems(); }
    toast(`「${e.title || e.id}」有 ${r.errors.length} 个问题，没存`);
    return false;
  }
  delete S.drafts[key];
  setSaved(r.events, r.used);
  S.touched = r.touched;
  if (S.cur === key) S.cur = r.event.id;
  backupSoon();
  if (!quiet) toast(`已保存「${r.event.title || r.event.id}」`);
  if (S.cur === r.event.id) { renderProps(); renderNote(); }
  renderTree(); renderTitle(); renderStatus();
  checkSoon(0);
  return true;
}

async function saveAll() {
  for (const key of dirtyKeys()) if (!(await save(key, true))) { open(key); return false; }
  toast("全部已保存");
  return true;
}

async function sync() {
  if (dirtyKeys().length && !(await saveAll())) return;
  toast("正在推到仓库……", 8000);
  const r = await api("sync", { message: "事件编辑器同步" });
  S.touched = r.ok ? 0 : S.touched;
  toast(r.text, 6000);
  renderStatus();
}

function newEvent(from = null) {
  S.newCount += 1;
  const key = "new:" + S.newCount;
  const taken = new Set([...Object.keys(S.saved), ...Object.values(S.drafts).map((e) => e.id)]);
  let id = from ? from.id + "_copy" : "new_event", n = 1;
  while (taken.has(id)) id = (from ? from.id + "_copy_" : "new_event_") + ++n;
  S.drafts[key] = from ? { ...clone(from), id } : { id, title: "新事件", text: "", options: [{ label: "离开" }] };
  open(key);
  changed();
  $("title").focus();
  $("title").select();
}

async function deleteEvent() {
  const e = ev(S.cur);
  if (isNew(S.cur)) { delete S.drafts[S.cur]; changed(); open(sortedKeys()[0]); return; }
  const at = S.check.chain.findIndex((x) => x.depth === 0 && x.text.startsWith("被引用"));
  const refs = at < 0 ? [] : S.check.chain.slice(at + 1).map((l) => l.text);
  const warn = refs.length ? `\n\n还有 ${refs.length} 处用到它：${refs.join("；")}。删了之后那里会找不到这个事件。` : "";
  if (!(await confirmBox("删除这个事件？", `「${e.title || e.id}」（${S.cur}）的 JSON、.tres 和只有它用的配图都会删掉。同步之前还能从仓库找回。${warn}`, "删除", true))) return;
  const r = await api("events/delete", { id: S.cur });
  if (!r.ok) { toast(r.text); return; }
  delete S.drafts[S.cur];
  setSaved(r.events, r.used);
  S.touched = r.touched;
  open(sortedKeys()[0]);
  toast("已删除");
}

function discard() {
  if (!isDirty(S.cur)) { toast("这个事件没有改动"); return; }
  if (isNew(S.cur)) { deleteEvent(); return; }
  delete S.drafts[S.cur];
  changed();
  open(S.cur);
  toast("已放弃这个事件的改动");
}

// ---------- 状态栏 ----------
function allText(e) {
  let s = titleOf(e) + textOf(e);
  for (const l of S.meta.langs) if (l !== "zh") s += titleOf(e, l) + textOf(e, l);
  const walk = (o) => { if (typeof o === "string") s += o; else if (Array.isArray(o)) o.forEach(walk); else if (o && typeof o === "object") Object.values(o).forEach(walk); };
  walk(e.options || []);
  return s;
}
function missingGlyphs() {
  const seen = new Set();
  let out = "";
  for (const ch of allText(ev(S.cur))) {
    if (ch.codePointAt(0) < 0x80 || ch === "\n" || seen.has(ch) || S.charset.has(ch)) continue;
    seen.add(ch); out += ch;
  }
  return out;
}

function showProblems() {
  const cell = document.querySelector("#statusbar .problems");
  const list = [...S.check.errors.map((x) => ({ ...x, bad: true })), ...S.check.warnings];
  if (!cell || !list.length) return;
  popover(cell, h("div", {}, ...list.map((x) => h("div", { class: "row" }, h("b", { style: x.bad ? {} : { color: "var(--warn)" } }, x.path || "事件"), x.message))));
}

function renderStatus() {
  if (!S.meta || !S.cur) return;
  const e = ev(S.cur);
  const dirty = dirtyKeys().length;
  const cells = [];
  const cell = (cls, text, title, onclick) => { const c = h("span", { class: "cell " + cls + (onclick ? " click" : ""), title: title || "" }, h("span", { class: "led" }), text); if (onclick) c.addEventListener("click", onclick); return c; };
  cells.push(dirty ? cell("warn", isDirty(S.cur) ? `这个事件没存 · 共 ${dirty} 个没存` : `${dirty} 个事件没存`, "Ctrl+S 保存这个事件", () => save()) : cell("", "已保存"));
  const nErr = S.check.errors.length, nWarn = S.check.warnings.length;
  cells.push(nErr ? cell("bad problems", `${nErr} 个问题` + (nWarn ? `，${nWarn} 个提醒` : ""), "点开看", showProblems)
    : nWarn ? cell("warn problems", `校验没问题，${nWarn} 个提醒`, "点开看", showProblems) : cell("", "校验没问题"));
  if (S.touched) cells.push(cell("warn", `待同步 ${S.touched} 个文件`, "文件 → 保存并同步（Ctrl+Shift+S）推到仓库分支 editor-sync", sync));
  if (S.importing) cells.push(cell("warn", "正在导入新图……"));
  const miss = missingGlyphs();
  if (miss) cells.push(cell("warn", `字体缺 ${miss.length} 个字：${miss.slice(0, 12)}`, "游戏的字体只带用到的字。合并前要在云端补字（font_charset.py + subset_fonts.sh），游戏里才显示得出来"));
  cells.push(h("span", { class: "space" }));
  cells.push(h("span", { class: "cell" }, `${(e.options || []).length} 个选项 · 正文 ${visibleLength(textOf(e, S.lang))} 字`));
  cells.push(S.online ? cell("", "后台已连接") : cell("bad", "后台断开了：关掉窗口重新双击打开"));
  $("statusbar").replaceChildren(...cells);
}

// ---------- 编辑器绑定、菜单、工具栏 ----------
function bindEditor() {
  $("title").addEventListener("input", () => edit(S.cur, (e) => setLang(e, "title", "titles", S.lang, $("title").value)));
  $("title").addEventListener("keydown", (e) => { if (e.key === "Enter") { e.preventDefault(); $("body").focus(); } });
  $("search").addEventListener("input", () => { S.query = $("search").value.trim(); renderTree(); });
  $("newEvent").addEventListener("click", () => newEvent());
  document.addEventListener("selectionchange", updateToolbarState);
  // 图拖到书上 / 贴截图（光标不在输入框里时）= 配图
  const book = $("book");
  addEventListener("dragover", (e) => { e.preventDefault(); book.classList.add("drop-on"); });
  addEventListener("dragleave", (e) => { if (!e.relatedTarget) book.classList.remove("drop-on"); });
  addEventListener("drop", async (e) => {
    e.preventDefault(); book.classList.remove("drop-on");
    const f = [...(e.dataTransfer?.files || [])].find((x) => x.type.startsWith("image/"));
    if (f) await setImage(await readDataUrl(f));
  });
  addEventListener("paste", async (e) => {
    const f = [...(e.clipboardData?.files || [])].find((x) => x.type.startsWith("image/"));
    if (!f || $("body").contains(e.target)) return;
    e.preventDefault();
    await setImage(await readDataUrl(f));
  });
  rt.opts.onPasteImages = async (files) => setImage(await readDataUrl(files[0]));
  addEventListener("keydown", onKey);
  addEventListener("beforeunload", (e) => { if (dirtyKeys().length) { e.preventDefault(); e.returnValue = ""; } });
}

function setLangMode(lang) { S.lang = lang; renderBook(); renderProps(); buildToolbar(); checkSoon(0); }
function togglePanel(cls) { $("main").classList.toggle(cls); localStorage.setItem("events-" + cls, $("main").classList.contains(cls) ? "1" : ""); layoutBook(); }
for (const cls of ["no-left", "no-right"]) if (localStorage.getItem("events-" + cls)) document.getElementById("main")?.classList.add(cls);
function setZoom(z) { S.zoom = z; localStorage.setItem("events-zoom", z); layoutBook(); buildToolbar(); }

const cmd = (name, arg) => { rt.cmd(name, arg); updateToolbarState(); };
const applyColor = (name) => rt.applyColor(name, S.meta.styles);
let openColorMenu = () => {};
async function insertItem() {
  const id = await pick("引用道具", S.meta.items.map((it) => ({ id: it.id, name: it.name || it.id, sub: it.id, color: S.meta.rarity[it.rarity] })));
  if (id) rt.insertNode(itemChip(id, S.ctx));
}

function buildMenus() {
  const main = () => $("main").classList;
  menubar($("menubar"), [
    { title: "文件", items: () => [
      { label: "新建事件", action: () => newEvent() },
      { label: "复制这个事件", action: () => newEvent(clone(ev(S.cur))) },
      { label: "保存", key: "Ctrl+S", action: () => save() },
      { label: "全部保存", action: saveAll, disabled: !dirtyKeys().length },
      { label: "保存并同步", key: "Ctrl+Shift+S", action: sync }, "-",
      { label: "放弃这个事件的改动", action: discard, disabled: !isDirty(S.cur) },
      { label: "删除这个事件…", action: deleteEvent }, "-",
      { label: "关闭", action: () => window.close() }] },
    { title: "编辑", items: () => [
      { label: "撤销", key: "Ctrl+Z", action: () => cmd("undo") },
      { label: "重做", key: "Ctrl+Y", action: () => cmd("redo") }, "-",
      { label: "加一个选项", action: addOption },
      { label: "选中的选项往前挪", action: () => moveOption(-1), disabled: S.opt === null },
      { label: "选中的选项往后挪", action: () => moveOption(1), disabled: S.opt === null },
      { label: "复制选中的选项", action: copyOption, disabled: S.opt === null },
      { label: "删除选中的选项…", action: deleteOption, disabled: S.opt === null }] },
    { title: "插入", items: () => [
      { label: "引用道具…", action: insertItem },
      { label: "配图…", action: pickImage }] },
    { title: "格式", items: () => [
      { label: "正文", action: () => cmd("formatBlock", "<p>") },
      { label: "小标题", action: () => cmd("formatBlock", "<h3>") }, "-",
      { label: "加粗", key: "Ctrl+B", action: () => cmd("bold") },
      { label: "斜体", key: "Ctrl+I", action: () => cmd("italic") },
      { label: "下划线", key: "Ctrl+U", action: () => cmd("underline") },
      { label: "删除线", action: () => cmd("strikeThrough") }, "-",
      { label: "列表", action: () => { rt.toggleList(); updateToolbarState(); } },
      { label: "清除格式", action: () => cmd("removeFormat") }, "-",
      { label: "颜色…", action: () => openColorMenu() }] },
    { title: "视图", items: () => [
      { label: "事件列表", checked: !main().contains("no-left"), action: () => togglePanel("no-left") },
      { label: "属性栏", checked: !main().contains("no-right"), action: () => togglePanel("no-right") }, "-",
      { label: "缩放：适合宽度", checked: S.zoom === "fit", action: () => setZoom("fit") },
      { label: "缩放：100%", checked: S.zoom === "1", action: () => setZoom("1") }, "-",
      ...S.meta.langs.map((l) => ({ label: l === "zh" ? "中文" : l === "en" ? "English" : l, checked: S.lang === l, action: () => setLangMode(l) }))] },
  ]);
}

let tbState = {};
function buildToolbar() {
  const fmt = (glyph, title, action, style) => tbButton({ glyph, title, action, glyphStyle: style });
  const colorBtn = tbButton({ glyph: "A", title: "颜色", glyphStyle: { borderBottom: "3px solid #c0392b", lineHeight: "16px" }, action: () => openColorMenu() });
  openColorMenu = () => colorMenu(colorBtn, colorItems(S.meta, applyColor));
  const para = h("select", { class: "tb-select", title: "段落样式" }, h("option", { value: "p" }, "正文"), h("option", { value: "h3" }, "小标题"));
  para.addEventListener("change", () => cmd("formatBlock", `<${para.value}>`));
  tbState = {
    bold: fmt("B", "加粗（Ctrl+B）", () => cmd("bold"), { fontWeight: 700 }),
    italic: fmt("I", "斜体（Ctrl+I）", () => cmd("italic"), { fontStyle: "italic" }),
    underline: fmt("U", "下划线（Ctrl+U）", () => cmd("underline"), { textDecoration: "underline" }),
    strikeThrough: fmt("S", "删除线", () => cmd("strikeThrough"), { textDecoration: "line-through" }),
    list: tbButton({ icon: "list", title: "列表（行首「· 」）", action: () => { rt.toggleList(); updateToolbarState(); } }),
    para,
  };
  const seg = h("div", { class: "segmented", title: "编辑哪种语言" }, ...S.meta.langs.map((l) =>
    h("button", { type: "button", class: S.lang === l ? "on" : "", onclick: () => setLangMode(l) }, l === "zh" ? "中文" : l === "en" ? "English" : l)));
  const zoom = h("select", { class: "tb-select", title: "缩放" }, h("option", { value: "fit", selected: S.zoom === "fit" }, "适合宽度"),
    ...["0.75", "1"].map((z) => h("option", { value: z, selected: S.zoom === z }, Math.round(Number(z) * 100) + "%")));
  zoom.addEventListener("change", () => setZoom(zoom.value));
  $("toolbar").replaceChildren(
    tbButton({ icon: "newpage", label: "新建事件", action: () => newEvent() }),
    tbButton({ icon: "save", label: "保存", title: "保存这个事件（Ctrl+S）", action: () => save() }),
    tbButton({ icon: "sync", label: "保存并同步", title: "保存，再把这次存过的文件推到仓库分支 editor-sync（Ctrl+Shift+S）", action: sync }),
    tbSep(),
    tbButton({ icon: "undo", title: "撤销（Ctrl+Z）", action: () => cmd("undo") }),
    tbButton({ icon: "redo", title: "重做（Ctrl+Y）", action: () => cmd("redo") }),
    tbSep(),
    para, tbState.bold, tbState.italic, tbState.underline, tbState.strikeThrough, colorBtn, tbState.list,
    tbButton({ icon: "clear", title: "清除格式", action: () => cmd("removeFormat") }),
    tbSep(),
    tbButton({ icon: "item", label: "道具", title: "引用道具：游戏里显示成按稀有度上色的道具名", action: insertItem }),
    tbButton({ icon: "image", label: "配图", title: "配图（也可以把图拖到书上、Ctrl+V 贴截图）", action: pickImage }),
    tbButton({ icon: "plus", label: "选项", title: "加一个选项", action: addOption }),
    tbSpace(),
    zoom, seg,
    tbButton({ icon: "nav", title: "事件列表", action: () => togglePanel("no-left") }),
    tbButton({ icon: "panel", title: "属性栏", action: () => togglePanel("no-right") }),
  );
}

function updateToolbarState() {
  if (!tbState.bold || !rt) return;
  const st = rt.state();
  for (const k of ["bold", "italic", "underline", "strikeThrough"]) tbState[k].classList.toggle("on", st[k]);
  tbState.list.classList.toggle("on", st.list);
  tbState.para.value = st.heading ? "h3" : "p";
}

function onKey(e) {
  const k = e.key.toLowerCase();
  if ((e.ctrlKey || e.metaKey) && k === "s") { e.preventDefault(); e.shiftKey ? sync() : save(); }
  else if ((e.ctrlKey || e.metaKey) && !e.shiftKey && ["b", "i", "u"].includes(k) && $("body").contains(document.activeElement || null)) {
    e.preventDefault(); cmd({ b: "bold", i: "italic", u: "underline" }[k]);
  }
}

// 测试用
window.__events = { S, ev, norm, save, open, htmlToText, textToHtml, selectOption };
boot().catch((e) => { document.body.prepend(h("div", { class: "banner" }, "打不开：" + e.message)); console.error(e); });
