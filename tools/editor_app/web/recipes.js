// 468 补充（作者 12-08「关于道具的合成，是否也可以编辑？」）：道具编辑器右栏「合成」页 —— 和这件道具有关的配方，就地改、存、删。
// 两种配方，各是单独的文件：
//   局内合成：拿起一件拖到另一件上，两件合一件（RecipeDef，data/authoring/recipes）
//   铁匠铺打造：素材 + 钱 → 一件（SmithRecipeDef，data/authoring/smith_recipes）
// 存法和道具分开：每张卡片自己「保存 / 放弃 / 删除」，Ctrl+S、全部保存也一起存。校验、写盘都在后台照游戏的导入器来
import { api, h, toast, confirmBox, pick } from "./app.js";

const KINDS = { fuse: "局内合成", smith: "铁匠铺" };
const clone = (o) => JSON.parse(JSON.stringify(o));
const isObj = (v) => v && typeof v === "object" && !Array.isArray(v);
function sortKeys(o) {
  if (Array.isArray(o)) return o.map(sortKeys);
  if (isObj(o)) return Object.fromEntries(Object.keys(o).sort().map((k) => [k, sortKeys(o[k])]));
  return o;
}
const deepSame = (a, b) => JSON.stringify(sortKeys(a)) === JSON.stringify(sortKeys(b));

export const R = {
  saved: { fuse: {}, smith: {} },
  drafts: {},     // 键 → {kind, orig（盘上的 id；新建的是 null）, data, autoId（id 跟着产物起）}
  checks: {},     // 键 → {errors, warnings}
  defaults: null, meta: null, newCount: 0,
  shown: {},      // 道具 id → 这次打开过的配方键（改着改着暂时不沾边了也别从页上消失）
};
let C = null;     // 道具页给的：items()、info(id)、rarity、onChange()、onSaved()、open(id)

export function initRecipes(ctx) { C = ctx; }

export async function loadRecipes() {
  const r = await api("items/recipes");
  R.defaults = r.defaults;
  R.meta = r.smith_meta;
  R.saved = { fuse: {}, smith: {} };
  for (const kind of ["fuse", "smith"]) for (const d of r[kind]) R.saved[kind][d.id] = d;
}

// ---------- 数据 ----------
const keyOf = (kind, id) => `${kind}:${id}`;
const kindOf = (key) => key.split(":")[0];
const isNewKey = (key) => key.split(":")[1] === "new";
const data = (key) => R.drafts[key]?.data || R.saved[kindOf(key)][key.slice(kindOf(key).length + 1)];

// 和导出器一样：等于默认值的字段不写（id、adjacent 照写）
export function rnorm(kind, o) {
  const def = R.defaults[kind], out = {};
  for (const [k, v] of Object.entries(o)) {
    if (k !== "id" && k in def && deepSame(v, def[k])) continue;
    if (isObj(v) && !Object.keys(v).length && k !== "id") continue;
    out[k] = v;
  }
  return out;
}
export function recipeDirty(key) {
  const d = R.drafts[key];
  if (!d) return false;
  if (d.orig === null) return true;
  return !deepSame(rnorm(d.kind, d.data), rnorm(d.kind, R.saved[d.kind][d.orig] || {}));
}
export const dirtyRecipes = () => Object.keys(R.drafts).filter(recipeDirty);

function draftOf(key) {
  if (!R.drafts[key]) R.drafts[key] = { kind: kindOf(key), orig: key.slice(kindOf(key).length + 1), data: clone(data(key)), autoId: false };
  return R.drafts[key];
}

// 这件道具在配方里站哪儿
function roleOf(kind, d, id) {
  if (kind === "fuse") return d.output === id ? "fuseOut" : (d.inputs || []).includes(id) ? "fuseIn" : null;
  return d.output === id ? "smithOut" : isObj(d.inputs) && id in d.inputs ? "smithIn" : null;
}
function allKeys() {
  const keys = [];
  for (const kind of ["fuse", "smith"]) for (const id of Object.keys(R.saved[kind])) keys.push(keyOf(kind, id));
  for (const k of Object.keys(R.drafts)) if (isNewKey(k)) keys.push(k);
  return keys;
}
// 页上列哪几张：现在沾边的 + 这次打开过的（还在的）
function related(id) {
  const seen = R.shown[id] || (R.shown[id] = {});
  for (const k of allKeys()) {
    const d = data(k);
    const role = d && roleOf(kindOf(k), d, id);
    if (role) seen[k] = role;
  }
  for (const k of Object.keys(seen)) if (!data(k)) delete seen[k];
  return seen;
}
export const recipeCount = (id) => Object.keys(related(id)).length;

// 别的配方（盘上的、别的草稿）没用过的 id；[self] 是正在起名的这张草稿，不算它自己
function uniqueId(kind, stem, self = null) {
  const taken = new Set([...Object.keys(R.saved[kind]), ...Object.entries(R.drafts).filter(([k, d]) => k !== self && d.kind === kind).map(([, d]) => d.data.id)]);
  let id = stem, n = 1;
  while (taken.has(id)) id = stem + "_" + ++n;
  return id;
}
const stemOf = (kind, output) => (kind === "fuse" ? "fuse_" : "smith_") + output;

// ---------- 改 ----------
let renderPanel = () => {};
function edit(key, fn, restructure = false) {
  const d = draftOf(key);
  fn(d.data);
  if (d.autoId && d.data.output) d.data.id = uniqueId(d.kind, stemOf(d.kind, d.data.output), key);
  checkSoon(key);
  if (restructure) renderPanel(); else updateCard(key);
  C.onChange();
}

const timers = {};
function checkSoon(key, ms = 350) {
  clearTimeout(timers[key]);
  timers[key] = setTimeout(async () => {
    const d = R.drafts[key];
    if (!d) { delete R.checks[key]; updateCard(key); return; }
    try { R.checks[key] = await api("items/recipe_check", { kind: d.kind, recipe: rnorm(d.kind, d.data), old_id: d.orig || "" }); } catch (e) { return; }
    updateCard(key);
  }, ms);
}

export async function saveRecipe(key, quiet = false) {
  const d = R.drafts[key];
  if (!d) return true;
  if (!recipeDirty(key)) { delete R.drafts[key]; renderPanel(); return true; }
  let r;
  try { r = await api("items/recipe_save", { kind: d.kind, recipe: rnorm(d.kind, d.data), old_id: d.orig || "" }); } catch (e) { toast("后台没有响应，配方没存成"); return false; }
  if (!r.ok) {
    R.checks[key] = { errors: r.errors, warnings: [] };
    updateCard(key);
    toast(`${KINDS[d.kind]}配方「${d.data.id || "（没有 id）"}」有 ${r.errors.length} 个问题，没存`);
    return false;
  }
  if (d.orig && d.orig !== r.recipe.id) delete R.saved[d.kind][d.orig];
  R.saved[d.kind][r.recipe.id] = r.recipe;
  const nk = keyOf(d.kind, r.recipe.id);
  for (const seen of Object.values(R.shown)) if (seen[key]) { seen[nk] = seen[key]; if (nk !== key) delete seen[key]; }
  delete R.drafts[key];
  delete R.checks[key];
  if (!quiet) toast(`已保存${KINDS[d.kind]}配方「${r.recipe.id}」`);
  renderPanel();
  C.onSaved(r.touched);
  return true;
}

export async function saveRecipes(quiet = true) {
  for (const key of dirtyRecipes()) if (!(await saveRecipe(key, quiet))) return false;
  return true;
}

function discardRecipe(key) {
  delete R.drafts[key];
  delete R.checks[key];
  renderPanel();
  C.onChange();
}

async function deleteRecipe(key) {
  const d = data(key), kind = kindOf(key);
  if (isNewKey(key)) { discardRecipe(key); return; }
  const orig = R.drafts[key]?.orig || d.id;
  if (!(await confirmBox(`删除这条${KINDS[kind]}配方？`, `「${orig}」的 JSON 和 .tres 会删掉；同步之前还能从仓库找回。`, "删除", true))) return;
  const r = await api("items/recipe_delete", { kind, id: orig });
  if (!r.ok) { toast(r.text); return; }
  delete R.saved[kind][orig];
  delete R.drafts[key];
  delete R.checks[key];
  toast("已删除配方");
  renderPanel();
  C.onSaved(r.touched);
}

function guessGroup(item) {
  const t = new Set(item?.tags || []);
  if (t.has("material")) return "smelt";
  for (const g of ["shield", "armor", "staff"]) if (t.has(g)) return g;
  if (t.has("ranged")) return "bow";
  return "blade";
}

function newRecipe(kind, role, itemId) {
  R.newCount += 1;
  const key = `${kind}:new:${R.newCount}`;
  let d;
  if (kind === "fuse") d = role === "fuseOut" ? { id: "", inputs: ["", ""], output: itemId, adjacent: true } : { id: "", inputs: [itemId, ""], output: "", adjacent: true };
  else d = role === "smithOut" ? { id: "", output: itemId, inputs: {}, funds: 0, group: guessGroup(C.items()[itemId]) } : { id: "", output: "", inputs: { [itemId]: 1 }, group: "blade" };
  if (d.output) d.id = uniqueId(kind, stemOf(kind, d.output));
  R.drafts[key] = { kind, orig: null, data: d, autoId: true };
  (R.shown[itemId] || (R.shown[itemId] = {}))[key] = role;
  checkSoon(key, 0);
  renderPanel();
  C.onChange();
  document.querySelector(`.rcard[data-key="${key}"]`)?.scrollIntoView({ block: "nearest" });
}

// ---------- 画 ----------
// 一个道具格：小图 + 名字（按稀有度上色）；点了从全部道具里挑
function itemRows() {
  const items = C.items();
  return Object.keys(items).sort().map((id) => ({ id, name: items[id].display_name || id, sub: id, color: C.rarityColor(items[id].rarity), img: C.info(id).art || "" }));
}
function slot(id, onPick, { title = "挑一件道具", self = "" } = {}) {
  const item = id ? C.items()[id] : null;
  const b = h("button", { type: "button", class: "rslot" + (id ? "" : " empty") + (id && id === self ? " self" : "") + (id && !item ? " bad" : ""), title: id ? `${id}（点了换一件；Alt+点 打开这件）` : title });
  if (id) {
    const art = C.info(id).art;
    b.append(art ? h("img", { src: art }) : h("span", { class: "noart" }), h("span", { class: "nm", style: { color: item ? C.rarityColor(item.rarity) : "" } }, item ? item.display_name || id : id + "（没有这件）"));
  } else b.append(h("span", { class: "nm" }, "挑道具…"));
  b.addEventListener("click", async (e) => {
    if (e.altKey && id && item) { C.open(id); return; }
    const got = await pick(title, itemRows());
    if (got) onPick(got);
  });
  return b;
}
function num(value, onSet, { min = 0, step = 1, cls = "" } = {}) {
  const el = h("input", { type: "number", value: value ?? 0, min, step, class: "rnum " + cls });
  el.addEventListener("input", () => { const n = parseInt(el.value, 10); if (!Number.isNaN(n)) onSet(n); });
  return el;
}
function select(options, value, onSet, style = {}) {
  const el = h("select", { style }, ...options.map(([v, lab, st]) => h("option", { value: v, selected: String(v) === String(value), style: st || {} }, lab)));
  el.addEventListener("change", () => onSet(el.value));
  return el;
}
const row = (label, ...kids) => h("div", { class: "rrow" }, h("span", { class: "rl" }, label), h("div", { class: "rv" }, ...kids));

// 名字和提示：都可以不填（名字空 = 用产物的名字；提示是作者写的话，这里不替你写）
function moreBox(key, d) {
  const field = (label, get, set, area) => {
    const el = h(area ? "textarea" : "input", { rows: 2, spellcheck: "false", placeholder: get.ph || "" });
    el.value = get() ?? "";
    el.addEventListener("input", () => edit(key, (x) => set(x, el.value)));
    return row(label, el);
  };
  const dict = (name, lang) => [() => (d[name] || {})[lang], (x, v) => { const m = { ...(x[name] || {}) }; if (v) m[lang] = v; else delete m[lang]; x[name] = m; }];
  const [gn, sn] = dict("display_names", "en"), [gt, st] = dict("notes", "en");
  const nameGet = () => d.display_name; nameGet.ph = "空着 = 用产物的名字";
  gn.ph = "空着 = 用中文"; gt.ph = "空着 = 用中文";
  const det = h("details", { class: "rmore" }, h("summary", {}, (d.display_name || d.note) ? "名字和提示" : "名字和提示（可不填）"),
    field("名字", nameGet, (x, v) => { x.display_name = v; }),
    field("名字 en", gn, sn),
    field("提示", () => d.note, (x, v) => { x.note = v; }, true),
    field("提示 en", gt, st));
  return det;
}

function idRow(key, d) {
  const el = h("input", { value: d.id || "", spellcheck: "false", class: "rid", placeholder: "先挑产物，id 跟着起" });
  el.addEventListener("input", () => edit(key, (x) => { x.id = el.value.trim(); draftOf(key).autoId = false; }));
  return h("div", { class: "rid-row" }, h("span", { class: "rl" }, "id"), el, h("span", { class: "rdot", title: "没存" }));
}

function footer(key) {
  return h("div", { class: "rfoot" },
    h("div", { class: "rerrs" }),
    h("div", { class: "rbtns" },
      h("button", { class: "btn primary small rsave", type: "button", onclick: () => saveRecipe(key) }, "保存"),
      h("button", { class: "btn small rdiscard", type: "button", onclick: () => discardRecipe(key) }, "放弃"),
      h("span", { class: "space" }),
      h("button", { class: "btn small danger", type: "button", onclick: () => deleteRecipe(key) }, "删除")));
}

function fuseCard(key, self) {
  const d = data(key);
  const ins = [...(d.inputs || []), "", ""].slice(0, 2);
  const setIn = (i) => (id) => edit(key, (x) => { const a = [...(x.inputs || []), "", ""].slice(0, 2); a[i] = id; x.inputs = a; }, true);
  return h("div", { class: "rcard", "data-key": key },
    h("div", { class: "req" }, slot(ins[0], setIn(0), { self }), h("span", { class: "op" }, "+"), slot(ins[1], setIn(1), { self }), h("span", { class: "op" }, "→"),
      slot(d.output, (id) => edit(key, (x) => { x.output = id; }, true), { title: "合成出什么", self })),
    idRow(key, d), moreBox(key, d), footer(key));
}

function smithCard(key, self) {
  const d = data(key);
  const m = R.meta;
  const inputs = isObj(d.inputs) ? d.inputs : {};
  const slots = Array.isArray(d.material_slots) ? d.material_slots : [];
  const rarityOpts = C.rarity.map((r, i) => [i, `≥ ${r.name}`, { color: r.light }]);
  const matRows = slots.map((s, i) => h("div", { class: "rline" },
    select(m.materials, s.material, (v) => edit(key, (x) => { x.material_slots[i].material = v; })),
    select(rarityOpts, s.min ?? 0, (v) => edit(key, (x) => { x.material_slots[i].min = Number(v); })),
    h("span", { class: "op" }, "×"), num(s.count ?? 1, (n) => edit(key, (x) => { x.material_slots[i].count = n; }), { min: 1, cls: "short" }),
    h("button", { class: "btn small icon", type: "button", title: "去掉这一格", onclick: () => edit(key, (x) => { x.material_slots.splice(i, 1); }, true) }, "×")));
  const inRows = Object.entries(inputs).map(([id, n]) => h("div", { class: "rline" },
    slot(id, (nid) => edit(key, (x) => { if (nid === id) return; const o = {}; for (const [k, v] of Object.entries(x.inputs)) o[k === id ? nid : k] = v; x.inputs = o; }, true), { self }),
    h("span", { class: "op" }, "×"), num(n, (v) => edit(key, (x) => { x.inputs[id] = v; }), { min: 1, cls: "short" }),
    h("button", { class: "btn small icon", type: "button", title: "去掉这样素材", onclick: () => edit(key, (x) => { delete x.inputs[id]; }, true) }, "×")));
  const techOpts = [["", "不要科技"], ...m.techs.map(([id, name]) => [id, `${name}（${id}）`])];
  const tech = m.techs.find((t) => t[0] === d.tech);
  const levels = Array.from({ length: tech ? tech[2] : 1 }, (_, i) => [i + 1, `${i + 1} 级`]);
  const legacy = isObj(d.material_inputs) && Object.keys(d.material_inputs).length
    ? h("div", { class: "hint" }, "还有老写法的材质（一类一件）：" + Object.entries(d.material_inputs).map(([k, v]) => `${k} ≥${v}`).join("、") + "；要改请到 JSON 文件里改。") : null;
  return h("div", { class: "rcard smith", "data-key": key },
    row("打造", slot(d.output, (id) => edit(key, (x) => { x.output = id; }, true), { title: "铁匠铺打出什么", self })),
    row("大类", select(m.groups, d.group, (v) => edit(key, (x) => { x.group = v; })),
      select([[1, "铁匠铺 1 级"], [2, "铁匠铺 2 级"], [3, "铁匠铺 3 级"]], d.level ?? 1, (v) => edit(key, (x) => { x.level = Number(v); }))),
    row("钱", num(d.funds ?? 0, (n) => edit(key, (x) => { x.funds = n; }))),
    row("素材", h("div", { class: "rlist" }, ...inRows,
      h("button", { class: "btn small", type: "button", onclick: async () => {
        const id = await pick("加一样素材", itemRows().filter((r) => !(r.id in inputs)));
        if (id) edit(key, (x) => { x.inputs = { ...(isObj(x.inputs) ? x.inputs : {}), [id]: 1 }; }, true);
      } }, "＋ 加素材"))),
    row("材质格", h("div", { class: "rlist" }, ...matRows,
      h("button", { class: "btn small", type: "button", onclick: () => edit(key, (x) => { x.material_slots = [...(Array.isArray(x.material_slots) ? x.material_slots : []), { material: m.materials[0][0], min: 1, count: 1 }]; }, true) }, "＋ 加一格"),
      slots.length ? h("div", { class: "hint" }, "写了材质格的配方，打出来固定品质 0（高档材料只算够格）。") : null, legacy)),
    row("科技", select(techOpts, d.tech || "", (v) => edit(key, (x) => { x.tech = v; x.tech_level = 1; }, true)),
      d.tech ? select(levels, d.tech_level ?? 1, (v) => edit(key, (x) => { x.tech_level = Number(v); })) : null),
    idRow(key, d), moreBox(key, d), footer(key));
}

// 卡片上会变的小处（没存的点、错），不重画整张（正打着字的框不丢焦点）
function updateCard(key) {
  const el = document.querySelector(`.rcard[data-key="${key}"]`);
  if (!el) return;
  const dirty = recipeDirty(key);
  el.classList.toggle("dirty", dirty);
  el.querySelector(".rsave").disabled = !dirty;
  el.querySelector(".rdiscard").disabled = !R.drafts[key];
  const c = R.checks[key];
  const list = c ? [...c.errors.map((x) => ({ ...x, bad: true })), ...c.warnings] : [];
  el.querySelector(".rerrs").replaceChildren(...list.map((x) => h("div", { class: x.bad ? "bad" : "warn" }, (x.path ? x.path + "：" : "") + x.message)));
}

const SECTIONS = [
  { role: "fuseOut", kind: "fuse", title: "拼成这件", add: "＋ 新的拼法", empty: "没有配方拼得出这件。" },
  { role: "fuseIn", kind: "fuse", title: "用它来拼", add: "＋ 用它拼一件", empty: "这件还不能和别的拼。" },
  { role: "smithOut", kind: "smith", title: "铁匠铺打造这件", add: "＋ 铁匠铺配方", empty: "铁匠铺不打这件。" },
  { role: "smithIn", kind: "smith", title: "铁匠铺拿它当素材", add: "＋ 用它当素材", empty: "铁匠铺的配方里没用到这件。" },
];

// 「合成」页：itemId 没存过（新建的）就先请他存
export function recipesPanel(itemId, unsaved) {
  const box = h("div", { class: "props recipes" });
  renderPanel = () => { if (box.isConnected) box.replaceChildren(...panelKids(itemId, unsaved)); C.onChange(); };
  box.append(...panelKids(itemId, unsaved));
  return box;
}

function panelKids(itemId, unsaved) {
  if (unsaved) return [h("div", { class: "hint" }, "这件还没存过：先保存（Ctrl+S），再给它配合成 —— 配方里写的是它的 id。")];
  const rel = related(itemId);
  const kids = [h("div", { class: "hint" }, "游戏里有两种：局内合成是拿起一件拖到另一件上、两件合一件；铁匠铺打造是拿素材和钱打一件。每条配方是单独的文件，卡片上「保存」，Ctrl+S 也一起存。道具格 Alt+点 打开那件。")];
  for (const sec of SECTIONS) {
    const keys = Object.keys(rel).filter((k) => rel[k] === sec.role).sort();
    const list = keys.map((k) => (sec.kind === "fuse" ? fuseCard(k, itemId) : smithCard(k, itemId)));
    kids.push(h("div", { class: "rsec" },
      h("div", { class: "rsec-head" }, h("span", {}, sec.title), h("span", { class: "sum" }, keys.length ? `${keys.length} 条` : "")),
      ...(list.length ? list : [h("div", { class: "rempty" }, sec.empty)]),
      h("button", { class: "btn small radd", type: "button", onclick: () => newRecipe(sec.kind, sec.role, itemId) }, sec.add)));
  }
  setTimeout(() => Object.keys(rel).forEach(updateCard), 0);
  return kids;
}

// 草稿留底（和道具一起存进浏览器）
export const recipeBackup = () => Object.fromEntries(dirtyRecipes().map((k) => [k, R.drafts[k]]));
export function restoreRecipes(saved) {
  for (const [k, d] of Object.entries(saved || {})) {
    R.drafts[k] = d;
    if (isNewKey(k)) R.newCount = Math.max(R.newCount, Number(k.split(":")[2]) || 0);
    checkSoon(k, 0);
  }
}
