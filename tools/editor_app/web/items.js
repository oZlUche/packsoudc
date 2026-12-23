// 468：道具编辑器（独立程序版）。左：道具列表（分组、标签、搜索）；中：游戏里看到的样子 —— 包里的格子和道具图（形状、增益格、受益格直接在上面画）、
// 悬浮说明（后台用游戏的 ItemTooltip 生成）、战斗力（PowerEstimate，「采用」写回稀有度和价值）；右：属性（字段表从 ItemDef 反射，见 form.js）、合成（recipes.js）和 JSON；下：状态栏
import { api, startSession, h, ICONS, tbButton, tbSep, tbSpace, menubar, confirmBox, toast, popover, dialog } from "./app.js";
import { renderForm, canon } from "./form.js";
import { ShapeGrid, MARKS } from "./shape.js";
import { bbcodeToHtml } from "./bbcode.js";
import { R, initRecipes, loadRecipes, recipesPanel, recipeCount, dirtyRecipes, saveRecipes, recipeBackup, restoreRecipes } from "./recipes.js";

const $ = (id) => document.getElementById(id);
const S = {
  meta: null, schema: null,
  saved: {}, info: {}, drafts: {},
  cur: null, newCount: 0, tab: "props",
  group: "all", query: "", tag: "",
  check: { errors: [], warnings: [], tip: {}, terms: {}, power: {}, info: null },
  touched: 0, importing: false, online: true,
  secOpen: {}, autoCombat: {}, autoCells: {},
};
const BACKUP_KEY = "items-drafts";
let grid = null;

// 属性栏分几段（ItemDef 的字段；没列到的进「其他」，新加的字段不会丢）
const SECTIONS = [
  { name: "基本", always: true, fields: ["display_name", "display_names", "description", "descriptions", "rarity", "value", "weight", "tags", "material", "stackable", "set_id", "requires_unlock", "blessed_of", "keepsake_abilities"] },
  { name: "战斗", fields: ["combat", "applies", "dormant_keeps_combat"] },
  { name: "邻接", fields: ["adjacency"], hint: "哪几格在中间的画板上画（增益格 / 受益格 / 装载格）；这里配给谁加、加什么、能装上来什么。" },
  { name: "效果与信仰", fields: ["effects", "faith_bonuses"] },
  { name: "包", fields: ["is_bag", "bag_accept_tags", "bag_mods", "bag_target_tags", "bag_amount_mult", "bag_give_mult", "bag_extra_uses", "bag_wear_free", "bag_wear_save_chance", "bag_value_mult", "bag_weight_mult", "bag_solo"] },
  { name: "吃", fields: ["eat_steps", "eat_axes", "eat_trait"] },
  { name: "耐久、附魔、生长", fields: ["wear", "enchant", "growth", "crystal_family"] },
  { name: "魔兽持有", fields: ["wild", "wild_applies"] },
];
const GROUPS = [["all", "全部"], ["effect", "有效果"], ["bag", "包"], ["plain", "无效果"]];
const LAYERS = [["shape", "占格"], ["grant", "增益格"], ["receive", "受益格"], ["load", "装载格"]];
const SIZES = ["1x1", "1x2", "1x3", "1x4", "2x1", "2x2", "2x3", "2x4", "3x1", "3x2", "3x3", "3x4", "4x1", "4x2", "4x3", "4x4"];

// ---------- 数据 ----------
const it = (key) => S.drafts[key] || S.saved[key];
const isNew = (key) => key.startsWith("new:");
const clone = (o) => JSON.parse(JSON.stringify(o));

// 和导出器一样：等于默认值的字段不写（比较「改没改」、发给后台都用它）；邻接里页面自己管的两个格子表空了也不写
function norm(o) {
  const out = canon(S.schema, "ItemDef", o);
  if (out.adjacency && typeof out.adjacency === "object") {
    for (const k of Object.values(S.meta.board.fields)) if (Array.isArray(out.adjacency[k]) && !out.adjacency[k].length) delete out.adjacency[k];
  }
  return out;
}
function sortKeys(o) {
  if (Array.isArray(o)) return o.map(sortKeys);
  if (o && typeof o === "object") return Object.fromEntries(Object.keys(o).sort().map((k) => [k, sortKeys(o[k])]));
  return o;
}
const same = (a, b) => JSON.stringify(sortKeys(norm(a))) === JSON.stringify(sortKeys(norm(b)));

const isDirty = (key) => !!S.drafts[key] && (isNew(key) || !same(S.drafts[key], S.saved[key]));
const dirtyKeys = () => Object.keys(S.drafts).filter(isDirty);
function draftOf(key) { if (!S.drafts[key]) S.drafts[key] = clone(S.saved[key]); return S.drafts[key]; }
function edit(key, fn) { fn(draftOf(key)); changed(); }

// 列表里的分组靠「有没有效果 / 是不是包」：盘上的按后台导入的结果；正打开的这件按刚校验的
function infoOf(key) {
  if (key === S.cur && S.check.info) return S.check.info;
  return S.info[it(key).id] || S.info[key] || { effect: false, bag: false, art: "" };
}
const rarityColor = (r) => (S.meta.rarity[Math.max(0, Math.min(S.meta.rarity.length - 1, r || 0))] || {}).light;
const tagName = (t) => S.tagNames[t] || t;

// ---------- 启动 ----------
async function boot() {
  const [meta, list] = await Promise.all([api("items/meta"), api("items/list"), loadRecipes()]);
  S.meta = meta;
  S.schema = meta.schema;
  S.tagNames = Object.fromEntries((S.schema.keysets.tag || []).map(([k, n]) => [k, n.replace(/\s*\([^)]*\)$/, "")]));
  S.charset = new Set(meta.charset.split("\n"));
  for (const d of list.items) S.saved[d.id] = d;
  S.info = list.info;
  const t = meta.tip, root = document.documentElement.style;
  root.setProperty("--tip-stone", `url("${t.stone}")`);
  root.setProperty("--stone-slice", String(t.stone_margin[0] || 10));
  root.setProperty("--tip-fill", t.fill);
  root.setProperty("--fill-inset", t.fill_inset + "px");
  root.setProperty("--tip-w", t.width + "px");
  root.setProperty("--tip-pad", t.pad + "px");
  root.setProperty("--tip-line", t.line);
  root.setProperty("--tip-dim", t.dim);
  root.setProperty("--tip-size", t.base_size + "px");
  root.setProperty("--tip-gap", t.gap + "px");
  grid = new ShapeGrid($("grid"), { colors: meta.board, onChange: onShape, onHover: renderGridInfo });
  initRecipes({
    items: () => S.saved, info: (id) => S.info[id] || { art: "" }, rarity: meta.rarity, rarityColor, open: (id) => { reveal(id); open(id); },
    onChange: () => { renderTitle(); renderStatus(); renderRecipeTab(); backupSoon(); },
    onSaved: (touched) => { S.touched = touched; renderStatus(); renderRecipeTab(); checkSoon(0); },
  });
  buildMenus(); buildToolbar(); bindEditor();
  const want = new URLSearchParams(location.search).get("item");
  open(want && S.saved[want] ? want : visibleKeys()[0]);
  offerRestore();
  startSession((r, ok) => { S.online = ok; if (r) { S.touched = r.touched; S.importing = r.importing; } renderStatus(); });
}

// ---------- 列表 ----------
function sortedKeys() {
  const keys = [...new Set([...Object.keys(S.saved), ...Object.keys(S.drafts)])];
  return keys.sort((a, b) => (isNew(a) !== isNew(b) ? (isNew(a) ? 1 : -1) : String(it(a).id).localeCompare(String(it(b).id))));
}
function inGroup(key, g) {
  const i = infoOf(key);
  if (g === "bag") return i.bag;
  if (g === "effect") return i.effect && !i.bag;
  if (g === "plain") return !i.effect;
  return true;
}
function matchesSearch(key) {
  const q = S.query.toLowerCase();
  if (!q) return true;
  const d = it(key);
  const hay = [d.id, d.display_name || "", ...Object.values(d.display_names || {}), ...(d.tags || []).flatMap((t) => [t, tagName(t)])];
  return hay.some((s) => String(s).toLowerCase().includes(q));
}
const tagsOf = (key) => it(key).tags || [];
function matchesTag(key) {
  if (S.tag === "") return true;
  if (S.tag === "-") return !tagsOf(key).length;
  return tagsOf(key).includes(S.tag);
}
const visibleKeys = () => sortedKeys().filter((k) => inGroup(k, S.group) && matchesSearch(k) && matchesTag(k));

function renderList() {
  const keys = sortedKeys();
  $("groups").replaceChildren(...GROUPS.map(([g, label]) => h("button", { type: "button", class: S.group === g ? "on" : "", onclick: () => { S.group = g; renderList(); } },
    label, h("span", { class: "n" }, keys.filter((k) => inGroup(k, g) && matchesSearch(k)).length))));
  // 标签下拉：当前分组 + 搜索里出现过的标签（从数据里长出来，MOD 作者加一个标签这里就多一项）
  const base = keys.filter((k) => inGroup(k, S.group) && matchesSearch(k));
  const counts = {};
  let untagged = 0;
  for (const k of base) { const ts = tagsOf(k); if (!ts.length) untagged++; for (const t of ts) counts[t] = (counts[t] || 0) + 1; }
  if (S.tag && S.tag !== "-" && !counts[S.tag]) S.tag = "";
  if (S.tag === "-" && !untagged) S.tag = "";
  const tags = Object.keys(counts).sort((a, b) => tagName(a).localeCompare(tagName(b), "zh"));
  $("tagFilter").replaceChildren(h("option", { value: "", selected: S.tag === "" }, `所有标签（${base.length}）`),
    ...tags.map((t) => h("option", { value: t, selected: S.tag === t }, `${tagName(t)}（${counts[t]}）`)),
    untagged ? h("option", { value: "-", selected: S.tag === "-" }, `无标签（${untagged}）`) : null);
  const rows = visibleKeys().map((key) => {
    const d = it(key), info = infoOf(key);
    const row = h("div", { class: "row" + (key === S.cur ? " sel" : ""), title: d.id },
      isDirty(key) ? h("span", { class: "dot", title: "有没存的改动" }) : null,
      info.art ? h("img", { class: "thumb-art", src: info.art, loading: "lazy", alt: "" }) : h("span", { class: "thumb-art none" }),
      h("span", { class: "name", style: { color: rarityColor(d.rarity) } }, d.display_name || "（没有名字）"),
      h("span", { class: "id" }, isNew(key) ? "未保存" : d.id));
    row.addEventListener("click", () => open(key));
    return row;
  });
  $("tree").replaceChildren(...(rows.length ? rows : [h("div", { class: "empty" }, "没有匹配的道具")]));
  $("tree").querySelector(".row.sel")?.scrollIntoView({ block: "nearest" });
}

// 选中一件当前筛选里看不见的：分组、搜索、标签全退回去（选中看不见的东西等于没选）
function reveal(key) {
  if (visibleKeys().includes(key)) return;
  S.group = "all"; S.query = ""; S.tag = ""; $("search").value = "";
}

// ---------- 打开 ----------
function open(key) {
  if (!key || !it(key)) return;
  flushSnap();
  S.cur = key;
  S.check = { errors: [], warnings: [], tip: {}, terms: {}, power: {}, info: null };
  snap(key);
  loadGrid();
  renderAll();
  checkSoon(0);
}

function loadGrid() {
  const d = it(S.cur);
  grid.set(d.shape, d.adjacency, infoOf(S.cur).art);
}

function renderAll() {
  renderShapePane();
  renderTip();
  renderPower();
  renderProps();
  renderList();
  renderNote();
  renderTitle();
  renderStatus();
}

// ---------- 形状 ----------
function renderShapePane() {
  $("layers").replaceChildren(...LAYERS.map(([l, label], i) => h("button", { type: "button", class: grid.layer === l ? "on" : "", title: `画${label}（${i + 1}）`, onclick: () => setLayer(l) },
    l === "shape" ? null : h("img", { class: "sw", src: S.meta.board.icons[l], alt: "" }), label)));
  const cur = `${grid.w}x${grid.h}`;
  const sizes = SIZES.includes(cur) ? SIZES : [cur, ...SIZES];
  $("boardSize").replaceChildren(...sizes.map((s) => h("option", { value: s, selected: s === cur }, `画板 ${s.replace("x", "×")}`)));
  $("showArt").checked = grid.showArt;
  const hints = {
    shape: "左键填、右键清，按住拖着画。形状只画在亮的那块（包围盒）里，要更大先换画板。",
    grant: "增益格：我给站在这儿的邻居加成（加什么在右边「邻接」里配）。画在轮廓之外。",
    receive: "受益格：站在这儿的邻居给我加成。画在轮廓之外。",
    load: "装载格：放上来的东西（命中「能装上来的」）把它的供给交给本件，像弓弦里的箭、法杖旁的魔晶石。可以画在包围盒里空着的格上。",
  };
  $("gridHint").textContent = hints[grid.layer];
  renderGridInfo(null);
}

function renderGridInfo(hover) {
  const at = hover ? `　光标 (${hover[0]}, ${hover[1]})` : "　原点 ⌐ 在包围盒左上角，x 向右、y 向下";
  $("gridInfo").textContent = `${grid.w}×${grid.h}　${grid.cellCount()} 格　增益 ${grid.count("grant")}　受益 ${grid.count("receive")}　装载 ${grid.count("load")}${at}`;
}

function setLayer(l) { grid.layer = l; grid.render(); renderShapePane(); }

// 画板改了：写回草稿（形状 = 0/1 数字串，标记格 = 相对原点的偏移）
function onShape(layer) {
  edit(S.cur, (d) => {
    if (layer === "shape") d.shape = grid.shapeRows();
    else {
      const adj = d.adjacency && typeof d.adjacency === "object" ? d.adjacency : {};
      const field = S.meta.board.fields[layer];
      const cells = grid.cells(layer);
      if (cells.length) adj[field] = cells; else delete adj[field];
      if (Object.keys(adj).length) d.adjacency = adj; else delete d.adjacency;
    }
  });
  renderShapePane();
  if (layer !== "shape") renderPropsSoon();
  else autoWeapon(S.cur);
}

// 151：新建的武器，伤害、冷却、耐力按格数自动填一套默认的（默认战斗力）；画形状时跟着格数变，作者自己改过战斗数据就不再动
async function autoWeapon(key) {
  const d = it(key);
  const untouched = (c) => !c || (S.autoCombat[key] && same(c, S.autoCombat[key]));
  if (!isNew(key) || !(d.tags || []).includes("weapon") || !untouched(d.combat)) return;
  const cells = Math.max(1, key === S.cur ? grid.cellCount() : 1);
  if (d.combat && S.autoCells[key] === cells) return;
  const r = await api("items/default_weapon", { cells });
  if (!it(key) || !untouched(it(key).combat)) return;
  S.autoCombat[key] = r.combat;
  S.autoCells[key] = cells;
  edit(key, (x) => { x.combat = clone(r.combat); });
  if (key === S.cur) renderPropsSoon();
}

// ---------- 悬浮说明、战斗力 ----------
// 照 HoverTip.set_item 摆：头 / 分隔线（有「战斗」小节时它的虚线就是分隔）/ 战斗 / 下锅 / 正文 / 赐福 / 虚线 / 脚注（左价钱重量、右套装）
function renderTip() {
  const t = S.check.tip || {};
  const bb = (s) => h("div", { class: "rt", html: bbcodeToHtml(s, { terms: S.check.terms }) });
  const tip = $("tip");
  const frame = S.meta.tip.frames[t.rarity];
  tip.classList.toggle("framed", !!(t.head && frame));
  if (frame) tip.style.setProperty("--tip-frame", `url("${frame}")`);
  if (!t.head) {
    tip.replaceChildren(h("div", { class: "fill" }), h("div", { class: "col" }, h("div", { class: "empty" }, S.check.errors.length ? "有错，游戏里显示不出来：看底下状态栏" : "……")));
    return;
  }
  const strip = (s) => s.replace(/\[[^\]]*\]/g, "").trim();
  const col = h("div", { class: "col" }, bb(t.head));
  const hasBody = !!strip(t.body || "");
  if ((hasBody || t.pot) && !t.fight) col.append(h("div", { class: "sep" }));
  const dash = (title) => h("div", { class: "dash" }, h("span", { class: "l" }), h("span", { html: bbcodeToHtml(title) }), h("span", { class: "l" }));
  if (t.fight) col.append(dash(t.fight_title), bb(t.fight));
  if (t.pot) col.append(dash(t.pot_title), bb(t.pot));
  if (hasBody) col.append(bb(t.body));
  if (t.faith) col.append(dash(t.faith_title), bb(t.faith));
  col.append(h("div", { class: "dashline" }), h("div", { class: "foot" }, h("span", { html: bbcodeToHtml(t.foot) }), t.set ? h("span", { class: "set" }, t.set) : null));
  tip.replaceChildren(h("div", { class: "fill" }), col);
}

function renderPower() {
  const p = S.check.power || {};
  if (!p.head) { $("power").replaceChildren(h("div", { class: "p-head" }, "战斗力"), h("div", { class: "p-body" }, "……")); return; }
  const d = it(S.cur);
  const already = p.can_adopt && (d.rarity || 0) === p.rarity && (d.value || 0) === p.value;
  $("power").replaceChildren(
    h("div", { class: "p-head" }, p.head),
    h("div", { class: "p-body", html: bbcodeToHtml(p.body) }),
    h("div", { class: "p-foot" }, h("span", {}, p.rec), h("span", { class: "space" }),
      h("button", { class: "btn small", type: "button", disabled: !p.can_adopt || already, title: "把推荐的稀有度与价值写进道具（不按就不动）", onclick: adoptPower }, already ? "已采用" : "采用")));
}

function adoptPower() {
  const p = S.check.power;
  if (!p || !p.can_adopt) return;
  edit(S.cur, (d) => { if (p.rarity) d.rarity = p.rarity; else delete d.rarity; d.value = p.value; });
  renderProps();
  toast(`稀有度 ${S.meta.rarity[p.rarity].name}、价值 ${p.value}`);
}

// ---------- 改动 ----------
function changed() {
  renderTitle();
  renderList();
  renderStatus();
  checkSoon();
  backupSoon();
  snapSoon();
}

let checkTimer = 0;
function checkSoon(ms = 350) {
  clearTimeout(checkTimer);
  checkTimer = setTimeout(async () => {
    const key = S.cur;
    try {
      const r = await api("items/check", { item: norm(it(key)) });
      if (key !== S.cur) return;
      const artBefore = infoOf(key).art;
      S.check = r;
      if (r.info && r.info.art !== artBefore) { grid.setArt(r.info.art); grid.render(); }
      renderTip(); renderPower(); renderStatus(); renderList(); renderAuto();
    } catch (e) { /* 后台断了：状态栏会写 */ }
  }, ms);
}

let backupTimer = 0;
function backupSoon() {
  clearTimeout(backupTimer);
  backupTimer = setTimeout(() => {
    const keys = dirtyKeys(), recipes = recipeBackup();
    if (keys.length || Object.keys(recipes).length) localStorage.setItem(BACKUP_KEY, JSON.stringify({ at: Date.now(), drafts: Object.fromEntries(keys.map((k) => [k, S.drafts[k]])), recipes }));
    else localStorage.removeItem(BACKUP_KEY);
  }, 800);
}

function offerRestore() {
  let saved;
  try { saved = JSON.parse(localStorage.getItem(BACKUP_KEY) || "null"); } catch (e) { saved = null; }
  if (!saved || !saved.drafts) return;
  const keys = Object.keys(saved.drafts).filter((k) => isNew(k) || !S.saved[k] || !same(saved.drafts[k], S.saved[k]));
  const nRec = Object.keys(saved.recipes || {}).length;
  if (!keys.length && !nRec) { localStorage.removeItem(BACKUP_KEY); return; }
  const when = new Date(saved.at).toLocaleString("zh-CN", { hour12: false });
  const what = [keys.length ? `${keys.length} 件道具` : "", nRec ? `${nRec} 条配方` : ""].filter(Boolean).join("、");
  const banner = $("banner");
  banner.replaceChildren(h("span", {}, `上次（${when}）有 ${what}没存的改动。`), h("span", { class: "space" }),
    h("button", { class: "btn primary small", type: "button", onclick: () => {
      for (const k of keys) { S.drafts[k] = saved.drafts[k]; if (isNew(k)) S.newCount = Math.max(S.newCount, Number(k.slice(4)) || 0); }
      restoreRecipes(saved.recipes);
      banner.hidden = true;
      if (keys.length) { reveal(keys[0]); open(keys[0]); }
      if (!keys.length) { S.tab = "recipes"; renderProps(); }
      changed(); toast("已恢复，记得保存");
    } }, "恢复"),
    h("button", { class: "btn small", type: "button", onclick: () => { localStorage.removeItem(BACKUP_KEY); banner.hidden = true; } }, "丢掉"));
  banner.hidden = false;
}

// ---------- 撤销（整件道具的快照；正在输入框里打字时交给输入框自己的撤销） ----------
const H = {};
function snap(key) {
  const s = JSON.stringify(it(key));
  const hist = H[key] || (H[key] = { stack: [s], at: 0 });
  if (hist.stack[hist.at] === s) return;
  hist.stack = hist.stack.slice(0, hist.at + 1);
  hist.stack.push(s);
  if (hist.stack.length > 200) hist.stack.shift();
  hist.at = hist.stack.length - 1;
}
let snapTimer = 0;
function snapSoon() { clearTimeout(snapTimer); const key = S.cur; snapTimer = setTimeout(() => snap(key), 400); }
function flushSnap() { if (snapTimer) { clearTimeout(snapTimer); snapTimer = 0; if (S.cur) snap(S.cur); } }
function undo(step) {
  flushSnap();
  const hist = H[S.cur];
  if (!hist || hist.at + step < 0 || hist.at + step >= hist.stack.length) { toast(step < 0 ? "没有可撤销的了" : "没有可重做的了"); return; }
  hist.at += step;
  S.drafts[S.cur] = JSON.parse(hist.stack[hist.at]);
  loadGrid();
  renderAll();
  checkSoon(0);
  backupSoon();
}

// ---------- 右栏 ----------
let propsTimer = 0;
function renderPropsSoon() { clearTimeout(propsTimer); propsTimer = setTimeout(renderProps, 200); }

function renderProps() {
  const tab = (id, label, cls = "") => h("button", { type: "button", class: (S.tab === id ? "on " : "") + cls, onclick: () => { S.tab = id; renderProps(); } }, label);
  const tabs = h("div", { class: "tabs" }, tab("props", "属性"), tab("recipes", recipeTabLabel(), "rtab"), tab("json", "JSON"));
  const scroll = $("props").scrollTop;
  $("props").replaceChildren(tabs, S.tab === "json" ? jsonPanel() : S.tab === "recipes" ? recipesPanel(isNew(S.cur) ? null : S.cur, isNew(S.cur)) : propsPanel());
  $("props").scrollTop = scroll;
}
// 「合成 3 ●」：这件有几条配方，有没存的配方打点
function recipeTabLabel() {
  const n = isNew(S.cur) ? 0 : recipeCount(S.cur);
  return (n ? `合成 ${n}` : "合成") + (dirtyRecipes().length ? " ●" : "");
}
function renderRecipeTab() { const t = document.querySelector("#props .tabs .rtab"); if (t) t.textContent = recipeTabLabel(); }

// 表单改了：画板上的标记格可能跟着变（去掉了邻接）
function formChanged() {
  const d = it(S.cur);
  const want = JSON.stringify(MARKS.map((k) => d.adjacency?.[S.meta.board.fields[k]] || []));
  if (want !== JSON.stringify(MARKS.map((k) => grid.cells(k)))) { grid.set(d.shape, d.adjacency, infoOf(S.cur).art); renderShapePane(); }
  changed();
}

function propsPanel() {
  const d = draftOf(S.cur);
  const fields = S.schema.classes.ItemDef.fields.map((f) => f.name);
  const listed = new Set(SECTIONS.flatMap((s) => s.fields));
  const sections = [...SECTIONS, { name: "其他", fields: fields.filter((f) => !listed.has(f)) }].filter((s) => s.fields.some((f) => fields.includes(f)));
  const idInput = h("input", { value: d.id, spellcheck: "false" });
  idInput.addEventListener("input", () => { edit(S.cur, (x) => { x.id = idInput.value.trim(); }); renderNote(); });
  const box = h("div", { class: "props" }, h("div", { class: "idrow" }, h("label", { title: "文件名，也是别处引用它的名字（字母、数字、下划线）" }, "id"), idInput));
  const custom = { rarity: rarityPicker, value: autoNumber, weight: autoNumber };
  for (const sec of sections) {
    const filled = sec.fields.filter((f) => d[f] !== undefined && !(Array.isArray(d[f]) && !d[f].length));
    const openNow = S.secOpen[sec.name] ?? (sec.always || filled.length > 0);
    const el = h("div", { class: "sec" + (openNow ? "" : " closed") });
    const head = h("div", { class: "sec-head", html: ICONS.chev });
    head.append(h("span", {}, sec.name), h("span", { class: "sum" }, filled.length ? `填了 ${filled.length} 项` : "（都是默认）"));
    head.addEventListener("click", () => { S.secOpen[sec.name] = el.classList.contains("closed"); el.classList.toggle("closed"); });
    const body = h("div", { class: "sec-body" });
    if (sec.hint) body.append(h("div", { class: "hint", style: { marginBottom: "8px" } }, sec.hint));
    body.append(renderForm(S.schema, "ItemDef", d, formChanged, { langs: S.meta.langs, fields: sec.fields, custom }));
    el.append(head, body);
    box.append(el);
  }
  return box;
}

// 稀有度：下拉写名字、按稀有度上色
function rarityPicker(f, obj, set) {
  const v = obj.rarity ?? f.default ?? 0;
  const sel = h("select", { style: { color: rarityColor(v), fontWeight: 600 } }, ...S.meta.rarity.map((r, i) => h("option", { value: i, selected: i === v, style: { color: r.light } }, `${i}　${r.name}`)));
  sel.addEventListener("change", () => { sel.style.color = rarityColor(Number(sel.value)); set(Number(sel.value)); renderPower(); });
  return sel;
}

// 价值、重量：填 0 = 游戏按稀有度、尺寸、材质算；旁边写出算出来的数（校验回来就地换）
function autoNumber(f, obj, set) {
  const el = h("input", { type: "number", value: obj[f.name] ?? f.default ?? 0, min: 0, step: 1 });
  el.addEventListener("input", () => { const n = parseInt(el.value, 10); set(Number.isNaN(n) ? 0 : n); });
  return h("div", { class: "auto-num" }, el, h("span", { class: "auto", "data-auto": f.name }, autoText(f.name)));
}
function autoText(name) {
  const v = it(S.cur)[name] || 0, a = S.check.auto?.[name];
  return v > 0 ? "（覆盖）" : a !== undefined ? `0 = 自动：${a}` : "0 = 自动";
}
const renderAuto = () => document.querySelectorAll("#props [data-auto]").forEach((el) => { el.textContent = autoText(el.dataset.auto); });

// 直接改 JSON：界面覆盖不到的角落不把人挡在外面（和 Godot 窗口版一样）
function jsonPanel() {
  const ta = h("textarea", { spellcheck: "false" });
  ta.value = JSON.stringify(norm(it(S.cur)), null, 2);
  const apply = () => {
    let x;
    try { x = JSON.parse(ta.value); } catch (e) { ta.classList.add("bad"); toast("不是合法的 JSON：" + e.message); return; }
    if (!x || typeof x !== "object" || Array.isArray(x)) { toast("要是一个对象 {…}"); return; }
    ta.classList.remove("bad");
    S.drafts[S.cur] = x;
    loadGrid();
    changed();
    renderShapePane(); renderNote();
    toast("已套用");
  };
  return h("div", { class: "props json-box" },
    h("div", { class: "hint" }, "这就是存进 data/authoring/items/ 的文件（默认值不写）。改完按「套用」，保存时后台会照游戏的导入器再查一遍、写成规范格式。"),
    ta,
    h("div", { class: "row-btns" }, h("button", { class: "btn primary small", type: "button", onclick: apply }, "套用"),
      h("button", { class: "btn small", type: "button", onclick: () => { ta.value = JSON.stringify(norm(it(S.cur)), null, 2); ta.classList.remove("bad"); } }, "重新读")));
}

// ---------- 存、删、新建、同步 ----------
async function save(key = S.cur, quiet = false) {
  if (!isDirty(key)) {
    if (S.drafts[key]) { delete S.drafts[key]; if (key === S.cur) renderProps(); }
    if (!quiet) toast("没有改动");
    return true;
  }
  const d = it(key);
  if (!isNew(key) && d.id !== key && !(await confirmBox("另存成新的道具？", `改了 id：会存成新的道具「${d.id}」，原来的「${key}」还在。不要原来那件的话，之后用 文件 → 删除这件道具。`, "另存"))) return false;
  let r;
  try { r = await api("items/save", { item: norm(d) }); } catch (err) { toast("后台没有响应，没存成"); return false; }
  if (!r.ok) {
    if (key === S.cur) { S.check.errors = r.errors; renderStatus(); showProblems(); }
    toast(`「${d.display_name || d.id}」有 ${r.errors.length} 个问题，没存`);
    return false;
  }
  const id = r.item.id;
  delete S.drafts[key];
  S.saved[id] = r.item;
  S.info[id] = r.info;
  S.touched = r.touched;
  if (H[key] && key !== id) { H[id] = H[key]; delete H[key]; }
  if (S.cur === key) S.cur = id;
  backupSoon();
  if (!quiet) toast(`已保存「${r.item.display_name || id}」`);
  if (S.cur === id) { renderProps(); renderNote(); }
  renderList(); renderTitle(); renderStatus();
  checkSoon(0);
  return true;
}

async function saveAll() {
  for (const key of dirtyKeys()) if (!(await save(key, true))) { reveal(key); open(key); return false; }
  if (!(await saveRecipes(true))) { S.tab = "recipes"; renderProps(); return false; }
  toast("全部已保存");
  return true;
}

// Ctrl+S、工具栏「保存」：这件道具 + 没存的配方
async function saveNow() {
  const item = isDirty(S.cur), rec = dirtyRecipes().length;
  if (!item && !rec) { await save(); return; }
  if (item && !(await save(S.cur, rec > 0))) return;
  if (rec && (await saveRecipes(true))) toast(item ? `这件和 ${rec} 条配方都已保存` : `${rec} 条配方已保存`);
}

async function sync() {
  if ((dirtyKeys().length || dirtyRecipes().length) && !(await saveAll())) return;
  toast("正在推到仓库……", 8000);
  const r = await api("sync", { message: "道具编辑器同步" });
  S.touched = r.ok ? 0 : S.touched;
  toast(r.text, 6000);
  renderStatus();
}

function newItem(from = null, weapon = false) {
  S.newCount += 1;
  const key = "new:" + S.newCount;
  const taken = new Set([...Object.keys(S.saved), ...Object.values(S.drafts).map((x) => x.id)]);
  const stem = from ? from.id + "_copy" : weapon ? "new_weapon" : "new_item";
  let id = stem, n = 1;
  while (taken.has(id)) id = stem + "_" + ++n;
  // 说明留空：说明文字由作者写（11-04）
  S.drafts[key] = from ? { ...clone(from), id } : weapon ? { id, display_name: "新武器", shape: ["1"], tags: ["weapon"] } : { id, display_name: "新道具", shape: ["1"] };
  reveal(key);
  open(key);
  setLayer("shape");
  changed();
  if (weapon) { autoWeapon(key); toast("伤害、冷却、耐力按格数自动填（默认战斗力），画形状时跟着变；自己改过就不再动", 4500); }
}

async function deleteItem() {
  const d = it(S.cur);
  if (isNew(S.cur)) { delete S.drafts[S.cur]; changed(); open(visibleKeys()[0] || sortedKeys()[0]); return; }
  const id = S.cur;
  let refs = [];
  try { refs = (await api("items/refs", { id })).refs; } catch (e) { refs = []; }
  const body = h("div", { class: "hint", style: { fontSize: "14px", color: "var(--text)" } },
    `「${d.display_name || id}」（${id}）的 JSON 和 .tres 会删掉（图不删）。同步之前还能从仓库找回。`,
    refs.length ? h("div", { style: { marginTop: "10px", color: "var(--danger)" } }, `还有 ${refs.length} 个文件写着它，删了之后那里会找不到这件道具：`) : null,
    refs.length ? h("div", { class: "refs" }, ...refs.map((r) => h("div", {}, `${r.path}${r.count > 1 ? `（${r.count} 处）` : ""}`))) : null);
  const ok = await dialog({ title: "删除这件道具？", body, buttons: [{ label: "删除", value: true, cls: "primary danger" }, { label: "取消", value: false }] });
  if (ok !== true) return;
  const r = await api("items/delete", { id });
  if (!r.ok) { toast(r.text); return; }
  delete S.drafts[id];
  delete S.saved[id];
  delete S.info[id];
  S.touched = r.touched;
  open(visibleKeys()[0] || sortedKeys()[0]);
  toast("已删除");
}

function discard() {
  if (!isDirty(S.cur)) { toast("这件没有改动"); return; }
  if (isNew(S.cur)) { deleteItem(); return; }
  delete S.drafts[S.cur];
  changed();
  open(S.cur);
  toast("已放弃这件的改动");
}

// ---------- 状态栏、标题 ----------
function renderNote() {
  const d = it(S.cur);
  const parts = [];
  if (!isNew(S.cur) && d.id !== S.cur) parts.push(`改了 id：保存后会另存成新的道具「${d.id}」，原来的「${S.cur}」还在。`);
  parts.push("悬浮说明和战斗力是后台照游戏算的，改一个数这里就跟着变。");
  $("paperNote").textContent = parts.join(" ");
}

function renderTitle() {
  const d = it(S.cur);
  document.title = `${d.display_name || d.id}${isDirty(S.cur) || dirtyRecipes().length ? " *" : ""} — 道具编辑器`;
}

function missingGlyphs() {
  let s = "";
  const walk = (o) => { if (typeof o === "string") s += o; else if (Array.isArray(o)) o.forEach(walk); else if (o && typeof o === "object") Object.values(o).forEach(walk); };
  walk(it(S.cur));
  const seen = new Set();
  let out = "";
  for (const ch of s) {
    if (ch.codePointAt(0) < 0x80 || seen.has(ch) || S.charset.has(ch)) continue;
    seen.add(ch); out += ch;
  }
  return out;
}

function showProblems() {
  const cell = document.querySelector("#statusbar .problems");
  const list = [...S.check.errors.map((x) => ({ ...x, bad: true })), ...S.check.warnings];
  if (!cell || !list.length) return;
  popover(cell, h("div", {}, ...list.map((x) => h("div", { class: "row" }, h("b", { style: x.bad ? {} : { color: "var(--warn)" } }, x.path || "道具"), x.message))));
}

function renderStatus() {
  if (!S.meta || !S.cur) return;
  const dirty = dirtyKeys().length;
  const cells = [];
  const cell = (cls, text, title, onclick) => { const c = h("span", { class: "cell " + cls + (onclick ? " click" : ""), title: title || "" }, h("span", { class: "led" }), text); if (onclick) c.addEventListener("click", onclick); return c; };
  const rec = dirtyRecipes().length;
  cells.push(dirty ? cell("warn", isDirty(S.cur) ? `这件没存 · 共 ${dirty} 件没存` : `${dirty} 件道具没存`, "Ctrl+S 保存这件", () => save()) : rec ? null : cell("", "已保存"));
  if (rec) cells.push(cell("warn", `${rec} 条配方没存`, "点了存（Ctrl+S 也会一起存）", () => saveRecipes(false)));
  const nErr = S.check.errors.length, nWarn = S.check.warnings.length;
  cells.push(nErr ? cell("bad problems", `${nErr} 个问题` + (nWarn ? `，${nWarn} 个提醒` : ""), "点开看", showProblems)
    : nWarn ? cell("warn problems", `校验没问题，${nWarn} 个提醒`, "点开看", showProblems) : cell("", "校验没问题"));
  if (S.touched) cells.push(cell("warn", `待同步 ${S.touched} 个文件`, "文件 → 保存并同步（Ctrl+Shift+S）推到仓库分支 editor-sync", sync));
  const miss = missingGlyphs();
  if (miss) cells.push(cell("warn", `字体缺 ${miss.length} 个字：${miss.slice(0, 12)}`, "游戏的字体只带用到的字。合并前要在云端补字（font_charset.py + subset_fonts.sh），游戏里才显示得出来"));
  cells.push(h("span", { class: "space" }));
  cells.push(h("span", { class: "cell" }, `${grid.cellCount()} 格`));
  cells.push(S.online ? cell("", "后台已连接") : cell("bad", "后台断开了：关掉窗口重新双击打开"));
  $("statusbar").replaceChildren(...cells.filter(Boolean));
}

// ---------- 菜单、工具栏、按键 ----------
function togglePanel(cls) { $("main").classList.toggle(cls); localStorage.setItem("items-" + cls, $("main").classList.contains(cls) ? "1" : ""); }
for (const cls of ["no-left", "no-right"]) if (localStorage.getItem("items-" + cls)) document.getElementById("main")?.classList.add(cls);
function toggleArt() { grid.showArt = !grid.showArt; grid.render(); renderShapePane(); }
function growTo(s) { const [w, hh] = s.split("x").map(Number); grid.growTo(w, hh); renderShapePane(); }

function bindEditor() {
  $("search").addEventListener("input", () => { S.query = $("search").value.trim(); renderList(); });
  $("search").addEventListener("keydown", (e) => { if (e.key === "Escape") { $("search").value = ""; S.query = ""; renderList(); } });
  $("tagFilter").addEventListener("change", () => { S.tag = $("tagFilter").value; renderList(); });
  $("newItem").addEventListener("click", () => newItem());
  $("newWeapon").addEventListener("click", () => newItem(null, true));
  $("boardSize").addEventListener("change", () => growTo($("boardSize").value));
  $("showArt").addEventListener("change", toggleArt);
  addEventListener("keydown", onKey);
  addEventListener("beforeunload", (e) => { if (dirtyKeys().length || dirtyRecipes().length) { e.preventDefault(); e.returnValue = ""; } });
}

function buildMenus() {
  const main = () => $("main").classList;
  menubar($("menubar"), [
    { title: "文件", items: () => [
      { label: "新建道具", action: () => newItem() },
      { label: "新建武器", action: () => newItem(null, true) },
      { label: "复制这件", action: () => newItem(clone(it(S.cur))) },
      { label: "保存", key: "Ctrl+S", action: saveNow },
      { label: "全部保存", action: saveAll, disabled: !dirtyKeys().length && !dirtyRecipes().length },
      { label: "保存并同步", key: "Ctrl+Shift+S", action: sync }, "-",
      { label: "放弃这件的改动", action: discard, disabled: !isDirty(S.cur) },
      { label: "删除这件道具…", action: deleteItem }, "-",
      { label: "关闭", action: () => window.close() }] },
    { title: "编辑", items: () => [
      { label: "撤销", key: "Ctrl+Z", action: () => undo(-1) },
      { label: "重做", key: "Ctrl+Y", action: () => undo(1) }, "-",
      { label: "采用推荐的稀有度和价值", action: adoptPower, disabled: !S.check.power?.can_adopt }] },
    { title: "形状", items: () => [
      ...LAYERS.map(([l, label], i) => ({ label: "画" + label, key: String(i + 1), checked: grid.layer === l, action: () => setLayer(l) })), "-",
      { label: "清空这一层", action: () => grid.clearLayer() }, "-",
      ...["1x1", "2x2", "3x3", "4x4", "2x4", "4x2"].map((s) => ({ label: "画板 " + s.replace("x", "×"), checked: `${grid.w}x${grid.h}` === s, action: () => growTo(s) }))] },
    { title: "视图", items: () => [
      { label: "道具列表", checked: !main().contains("no-left"), action: () => togglePanel("no-left") },
      { label: "属性栏", checked: !main().contains("no-right"), action: () => togglePanel("no-right") }, "-",
      { label: "叠上道具图", checked: grid.showArt, action: toggleArt }, "-",
      { label: "属性", checked: S.tab === "props", action: () => { S.tab = "props"; renderProps(); } },
      { label: "合成", checked: S.tab === "recipes", action: () => { S.tab = "recipes"; renderProps(); } },
      { label: "JSON", checked: S.tab === "json", action: () => { S.tab = "json"; renderProps(); } }] },
  ]);
}

function buildToolbar() {
  $("toolbar").replaceChildren(
    tbButton({ icon: "newpage", label: "新建道具", action: () => newItem() }),
    tbButton({ icon: "plus", label: "新建武器", title: "带 weapon 标签；伤害、冷却、耐力按格数自动填一套默认的，画形状时跟着变", action: () => newItem(null, true) }),
    tbButton({ icon: "save", label: "保存", title: "保存这件和没存的配方（Ctrl+S）", action: saveNow }),
    tbButton({ icon: "sync", label: "保存并同步", title: "保存，再把这次存过的文件推到仓库分支 editor-sync（Ctrl+Shift+S）", action: sync }),
    tbSep(),
    tbButton({ icon: "undo", title: "撤销（Ctrl+Z）", action: () => undo(-1) }),
    tbButton({ icon: "redo", title: "重做（Ctrl+Y）", action: () => undo(1) }),
    tbSep(),
    tbButton({ icon: "item", label: "复制这件", title: "以这件为底新建一件", action: () => newItem(clone(it(S.cur))) }),
    tbButton({ icon: "trash", label: "删除", title: "删除这件道具（先列出谁在用它）", action: deleteItem }),
    tbSpace(),
    tbButton({ icon: "nav", title: "道具列表", action: () => togglePanel("no-left") }),
    tbButton({ icon: "panel", title: "属性栏", action: () => togglePanel("no-right") }),
  );
}

const typing = () => { const a = document.activeElement; return a && (a.tagName === "INPUT" || a.tagName === "TEXTAREA" || a.tagName === "SELECT" || a.isContentEditable); };
function onKey(e) {
  const k = e.key.toLowerCase();
  if ((e.ctrlKey || e.metaKey) && k === "s") { e.preventDefault(); e.shiftKey ? sync() : saveNow(); }
  else if ((e.ctrlKey || e.metaKey) && (k === "z" || k === "y") && !typing()) { e.preventDefault(); undo(k === "y" || e.shiftKey ? 1 : -1); }
  else if (!e.ctrlKey && !e.metaKey && !e.altKey && ["1", "2", "3", "4"].includes(k) && !typing()) setLayer(LAYERS[Number(k) - 1][0]);
}

// 测试用
window.__items = { S, R, it, norm, save, saveNow, open, grid: () => grid, newItem, undo };
boot().catch((e) => { document.body.prepend(h("div", { class: "banner" }, "打不开：" + e.message)); console.error(e); });
