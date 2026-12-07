// 468：按后台给的字段表（schema.gd 从游戏的类里反射出来的）画表单，直接改 JSON。
// 加一种条件 / 后果 / 效果，游戏里登记一行，这里的「添加」列表和表单自动多一项，不用改这个文件。
//
// renderForm(schema, cls, obj, onChange, opts) → 元素。obj 是 JSON 里的那个对象，原地改；改完叫 onChange()。
// 和导出器一样：等于默认值的字段从 JSON 里拿掉。opts.notes = {字段名: [每一项的说明]}（后果 / 条件那一行灰字）；
// opts.fields = 只画这几个字段（分段用）；opts.custom = {字段名: (f, obj, set) => 控件}（这一层的某个字段换成页面自己的控件）。
// 库里现成的规则构件 / 增益（schema.lib）在 JSON 里只写引用（"@id" / id）：卡片上写「来自库」，可以「断开」改成这件自己的一份
import { h, ICONS, pick } from "./app.js";

const isObj = (v) => v && typeof v === "object" && !Array.isArray(v);
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

// 这个对象在某个声明类型下是哪一种：[base 条目, 类名]
export function kindOf(schema, base, obj) {
  const list = schema.bases[base] || [];
  if (!isObj(obj)) return [null, null];
  const e = list.find((x) => x.type && x.type === obj.type) || (list.length === 1 && !list[0].type ? list[0] : null);
  return [e, e ? e.cls : null];
}

// 和导出器一样：等于默认值的字段不写 —— 按字段表比，不按「是不是空」比（DealDamage.damage_stat 默认是 damage，写 "" 是「只用固定值」，不能当空的扔掉）。
// 字段表里没有的键（type、页面上专门改的 id / shape 这些）原样留着
export function canon(schema, cls, o) {
  const entry = schema.classes[cls];
  if (!entry || !isObj(o)) return o;
  const out = {};
  for (const [k, v] of Object.entries(o)) {
    if (v === undefined) continue;
    const f = entry.fields.find((x) => x.name === k);
    if (!f) { out[k] = v; continue; }
    let val = v;
    const sub = (x) => { if (!isObj(x)) return x; const [, c] = kindOf(schema, f.base, x); return c ? canon(schema, c, x) : x; };
    if (f.kind === "obj") val = sub(v);
    else if (f.kind === "objs" && Array.isArray(v)) val = v.map(sub);
    if (same(val, f.default)) continue;
    out[k] = val;
  }
  return out;
}

// 字段现在的值（JSON 里没写 = 默认）
const valueOf = (obj, f) => (obj[f.name] === undefined ? f.default : obj[f.name]);

function put(obj, f, v, onChange) {
  if (v === undefined || same(v, f.default) || (f.kind === "dict" && isObj(v) && !Object.keys(v).length) || (Array.isArray(v) && !v.length && same(f.default, []))) delete obj[f.name];
  else obj[f.name] = v;
  onChange();
}

// FIELD_WHEN：{字段: {别的字段: [允许的值]}}
function visible(entry, obj, f) {
  const when = entry.when && entry.when[f.name];
  if (!when) return true;
  for (const [other, allowed] of Object.entries(when)) {
    const of = entry.fields.find((x) => x.name === other);
    const v = of ? valueOf(obj, of) : obj[other];
    if (!allowed.some((a) => same(a, v))) return false;
  }
  return true;
}

export function renderForm(schema, cls, obj, onChange, opts = {}) {
  const entry = schema.classes[cls];
  const box = h("div", { class: "form" });
  if (!entry) { box.append(h("div", { class: "hint" }, `（不认得的类型 ${cls}）`)); return box; }
  const fields = opts.fields ? entry.fields.filter((f) => opts.fields.includes(f.name)) : entry.fields;
  const shownNow = () => fields.filter((f) => visible(entry, obj, f)).map((f) => f.name).join(",");
  let shown = shownNow();
  // 改了某个字段：有别的字段因此藏起来就拿掉它的值（JSON 里不留看不见的旧值）；显示的字段变了才整块重画（不然打字时焦点会丢）
  const changed = () => {
    for (const f of entry.fields) if (!visible(entry, obj, f) && obj[f.name] !== undefined) delete obj[f.name];
    onChange();
    if (entry.when && shownNow() !== shown) { shown = shownNow(); box.replaceWith(renderForm(schema, cls, obj, onChange, opts)); }
  };
  for (const f of fields) {
    if (!visible(entry, obj, f)) continue;
    const custom = opts.custom && opts.custom[f.name];
    const row = custom ? line(f, custom(f, obj, (x) => put(obj, f, x, changed))) : fieldRow(schema, f, obj, changed, opts);
    if (row) box.append(row);
  }
  if (!fields.length) box.append(h("div", { class: "hint" }, "（没有要填的）"));
  return box;
}

// 库里的那一件（按引用找）
const libOf = (schema, base, ref) => (schema.lib && schema.lib[base] || []).find((r) => r.ref === ref) || null;
const clone = (o) => JSON.parse(JSON.stringify(o));

function labelEl(f) { return h("label", { title: f.tip || f.name }, f.label || f.name); }
const line = (f, ...ctl) => h("div", { class: "frow" }, labelEl(f), h("div", { class: "ctl" }, ...ctl));

function numberInput(value, f, onSet) {
  const el = h("input", { type: "number", value: value ?? "", step: f.step ?? (f.kind === "int" || f.whole ? 1 : "any") });
  if (f.min !== undefined) el.min = f.min;
  if (f.max !== undefined) el.max = f.max;
  el.addEventListener("input", () => {
    if (el.value === "") return onSet(undefined);
    const n = f.kind === "int" || f.whole ? parseInt(el.value, 10) : parseFloat(el.value);
    if (!Number.isNaN(n)) onSet(n);
  });
  return el;
}

// 一张键表变成 {键: 名}
const names = (schema, set) => Object.fromEntries((schema.keysets[set] || []).map(([k, n]) => [k, n]));

function keyInput(schema, f, value, onSet) {
  const rows = schema.keysets[f.set] || [];
  const nm = names(schema, f.set);
  const shown = h("span", { class: "key-name" });
  const el = h("input", { value: value ?? "", spellcheck: "false", placeholder: f.nullable ? "（不用）" : "" });
  const refresh = () => { shown.textContent = el.value === "" ? "" : nm[el.value] !== undefined ? nm[el.value] : "（列表里没有）"; shown.classList.toggle("bad", el.value !== "" && nm[el.value] === undefined); };
  el.addEventListener("input", () => { onSet(el.value.trim()); refresh(); });
  const btn = h("button", { class: "btn small", type: "button", title: "从列表里挑" , html: ICONS.search });
  btn.addEventListener("click", async () => {
    const id = await pick("挑一个：" + (f.label || f.name), rows.map(([k, n]) => ({ id: k, name: n || k, sub: k })));
    if (id !== null && id !== undefined) { el.value = id; onSet(id); refresh(); }
  });
  refresh();
  return h("div", { class: "key-input" }, el, btn, shown);
}

function fieldRow(schema, f, obj, changed, opts) {
  const v = valueOf(obj, f);
  const set = (x) => put(obj, f, x, changed);
  switch (f.kind) {
    case "bool": {
      const cb = h("input", { type: "checkbox", checked: !!v });
      cb.addEventListener("change", () => set(cb.checked));
      return h("div", { class: "frow" }, h("span", {}), h("label", { class: "check", title: f.tip || f.name }, cb, f.label || f.name));
    }
    case "int": case "float":
      return line(f, numberInput(v, f, (n) => set(n === undefined ? f.default : n)));
    case "enum": case "senum": {
      const sel = h("select", {}, ...f.options.map(([val, lab]) => h("option", { value: val, selected: val === v }, lab === val ? val : `${lab}`)));
      sel.addEventListener("change", () => set(sel.value));
      return line(f, sel);
    }
    case "string": {
      const el = h("input", { value: v ?? "", spellcheck: "false" });
      el.addEventListener("input", () => set(el.value));
      return line(f, el);
    }
    case "text": {
      const el = h("textarea", { rows: 2, spellcheck: "false" });
      el.value = v ?? "";
      el.addEventListener("input", () => set(el.value));
      return line(f, el);
    }
    case "key":
      return line(f, keyInput(schema, f, v, (x) => set(x)));
    case "pair": {
      const cur = Array.isArray(v) ? [...v] : [0, 0];
      const a = numberInput(cur[0], f, (n) => { cur[0] = n ?? 0; set([...cur]); });
      const b = numberInput(cur[1], f, (n) => { cur[1] = n ?? 0; set([...cur]); });
      return line(f, h("div", { class: "pair" }, a, b));
    }
    case "dict":
      return dictRow(schema, f, obj, changed, opts);
    case "list":
      return listRow(schema, f, obj, changed);
    case "objs":
      return objsBlock(schema, f, obj, changed, opts);
    case "obj":
      return objBlock(schema, f, obj, changed, opts);
  }
  return null;
}

// 字典：文字表（语言 → 文字）、权重表（id → 权重）、属性表（键 → 数）、其他（JSON）
function dictRow(schema, f, obj, changed, opts) {
  const d = isObj(obj[f.name]) ? { ...obj[f.name] } : {};
  const set = () => put(obj, f, Object.keys(d).length ? { ...d } : undefined, changed);
  if (f.flavor === "text") {
    const langs = (opts.langs || ["en"]).filter((l) => l !== "zh");
    return line(f, h("div", { class: "dict" }, ...langs.map((lang) => {
      const el = h("input", { value: d[lang] ?? "", placeholder: "空着 = 用中文" });
      el.addEventListener("input", () => { if (el.value === "") delete d[lang]; else d[lang] = el.value; set(); });
      return h("div", { class: "drow" }, h("span", { class: "lang" }, lang), el);
    })));
  }
  if (f.flavor === "weights" || f.flavor === "stat") {
    const wrap = h("div", { class: "dict" });
    const draw = () => {
      wrap.replaceChildren(...Object.entries(d).map(([k, w]) => {
        const kin = keyInput(schema, { ...f, nullable: false }, k, (nk) => { if (nk === k || nk === "") return; const val = d[k]; delete d[k]; d[nk] = val; k = nk; set(); });
        const num = h("input", { type: "number", value: w, step: "any", class: "num" });
        num.addEventListener("input", () => { const n = parseFloat(num.value); if (!Number.isNaN(n)) { d[k] = n; set(); } });
        const del = h("button", { class: "btn small icon", type: "button", title: "去掉", onclick: () => { delete d[k]; set(); draw(); } }, "×");
        return h("div", { class: "drow" }, kin, num, del);
      }), h("button", { class: "btn small", type: "button", onclick: async () => {
        const rows = (schema.keysets[f.set] || []).filter(([k]) => !(k in d));
        const id = await pick("加一项：" + (f.label || f.name), rows.map(([k, n]) => ({ id: k, name: n || k, sub: k })));
        if (id) { d[id] = 1; set(); draw(); }
      } }, "＋ 加一项"));
    };
    draw();
    return line(f, wrap);
  }
  const ta = h("textarea", { rows: 3, spellcheck: "false", class: "mono" });
  ta.value = Object.keys(d).length ? JSON.stringify(d, null, 1) : "";
  ta.addEventListener("input", () => {
    try { const x = ta.value.trim() === "" ? {} : JSON.parse(ta.value); if (isObj(x)) { ta.classList.remove("bad"); put(obj, f, Object.keys(x).length ? x : undefined, changed); } }
    catch (e) { ta.classList.add("bad"); }
  });
  return line(f, ta);
}

// 简单数组：有键表的一块一块（名字 + ×，「＋」从列表里挑）；没有的一行字，逗号隔开
function listRow(schema, f, obj, changed) {
  const arr = Array.isArray(obj[f.name]) ? [...obj[f.name]] : [];
  const set = (a) => put(obj, f, a.length ? a : undefined, changed);
  if (f.set) {
    const nm = names(schema, f.set);
    const wrap = h("div", { class: "chips" });
    const draw = () => wrap.replaceChildren(...arr.map((k, i) => h("span", { class: "chip-tag", title: k }, nm[k] || k,
      h("button", { type: "button", title: "去掉", onclick: () => { arr.splice(i, 1); set([...arr]); draw(); } }, "×"))),
      h("button", { class: "btn small", type: "button", onclick: async () => {
        const id = await pick("加一项：" + (f.label || f.name), (schema.keysets[f.set] || []).filter(([k]) => !arr.includes(k)).map(([k, n]) => ({ id: k, name: n || k, sub: k })));
        if (id) { arr.push(id); set([...arr]); draw(); }
      } }, "＋"));
    draw();
    return line(f, wrap);
  }
  const text = f.elem === "cell" ? arr.map((c) => c.join(",")).join("; ") : arr.join(", ");
  const el = h("input", { value: text, spellcheck: "false", placeholder: f.elem === "cell" ? "x,y; x,y" : "用逗号隔开" });
  el.addEventListener("input", () => {
    const parts = el.value.split(f.elem === "cell" ? ";" : /[,，]/).map((s) => s.trim()).filter((s) => s !== "");
    let out = parts;
    if (f.elem === "int") out = parts.map((s) => parseInt(s, 10)).filter((n) => !Number.isNaN(n));
    else if (f.elem === "float") out = parts.map((s) => parseFloat(s)).filter((n) => !Number.isNaN(n));
    else if (f.elem === "cell") out = parts.map((s) => s.split(",").map((x) => parseInt(x, 10))).filter((c) => c.length === 2 && !c.some(Number.isNaN));
    set(out);
  });
  return line(f, el);
}

// 选一种类型（只有一种、库里也没有现成的就直接用它）；库里现成的排在后面，名字前写「库：」，选了返回 {ref}
async function chooseType(schema, base, title) {
  const list = schema.bases[base] || [];
  const lib = (schema.lib && schema.lib[base]) || [];
  if (list.length === 1 && !lib.length) return list[0];
  const rows = [...list.map((e) => ({ id: "t:" + (e.type || e.cls), name: (lib.length ? "新建：" : "") + e.label, sub: e.type || e.cls })),
    ...lib.map((r) => ({ id: "r:" + r.ref, name: "库：" + r.label, sub: r.ref }))];
  const id = await pick(title, rows);
  if (!id) return null;
  if (id.startsWith("r:")) return { ref: id.slice(2) };
  return list.find((e) => "t:" + (e.type || e.cls) === id) || null;
}

const sub = (opts) => ({ ...opts, notes: null, fields: null, custom: null });

// 引用库里现成的一件：只读的一张卡（名字、说明），「断开」= 复制一份进这件道具、之后自己改
function libCard(schema, base, ref, note, unlink, extra = []) {
  const r = libOf(schema, base, ref);
  const card = h("div", { class: "card lib" }, h("div", { class: "card-head" },
    h("span", { class: "card-title", title: ref }, r ? "来自库：" + r.label : "库里没有：" + ref),
    h("span", { class: "space" }),
    r ? h("button", { class: "btn small", type: "button", title: "复制一份进这件道具，之后改它不影响库里那一件", onclick: unlink }, "断开") : null,
    ...extra));
  if (note) card.append(h("div", { class: "card-note" }, note));
  else if (r && r.help && r.help !== r.label) card.append(h("div", { class: "card-note" }, r.help));
  return card;
}
const fresh = (e) => (e.type ? { type: e.type } : {});

// 对象数组：一项一张卡片（类型名、说明一行、↑ ↓ ×），卡片里是这一种的表单
function objsBlock(schema, f, obj, changed, opts) {
  const arr = Array.isArray(obj[f.name]) ? obj[f.name] : [];
  const notes = (opts.notes && opts.notes[f.name]) || [];
  const box = h("div", { class: "objs", "data-field": f.name });
  const commit = () => { put(obj, f, arr.length ? arr : undefined, changed); };
  const draw = () => {
    const cards = arr.map((item, i) => {
      const moves = [
        h("button", { class: "btn small icon", type: "button", title: "往前挪", html: ICONS.up, onclick: () => { if (i > 0) { [arr[i - 1], arr[i]] = [arr[i], arr[i - 1]]; commit(); draw(); } } }),
        h("button", { class: "btn small icon", type: "button", title: "往后挪", html: ICONS.down, onclick: () => { if (i < arr.length - 1) { [arr[i + 1], arr[i]] = [arr[i], arr[i + 1]]; commit(); draw(); } } }),
        h("button", { class: "btn small icon", type: "button", title: "删掉这一项", html: ICONS.trash, onclick: () => { arr.splice(i, 1); commit(); draw(); } })];
      if (typeof item === "string") return libCard(schema, f.base, item, notes[i], () => { arr[i] = clone(libOf(schema, f.base, item).data); commit(); draw(); }, moves);
      const [e, cls] = kindOf(schema, f.base, item);
      const head = h("div", { class: "card-head" },
        h("span", { class: "card-title", title: e ? e.help : "" }, e ? e.label : (isObj(item) ? item.type || "？" : String(item))),
        h("span", { class: "space" }), ...moves);
      const card = h("div", { class: "card" }, head);
      if (notes[i]) card.append(h("div", { class: "card-note" }, notes[i]));
      if (cls) card.append(renderForm(schema, cls, item, () => { commit(); }, sub(opts)));
      else card.append(h("div", { class: "hint" }, "（这一项界面里改不了：" + JSON.stringify(item) + "）"));
      return card;
    });
    const add = h("button", { class: "btn small add", type: "button", onclick: async () => {
      const e = await chooseType(schema, f.base, "添加：" + (f.label || f.name));
      if (!e) return;
      arr.push(e.ref ? e.ref : fresh(e));
      if (!Array.isArray(obj[f.name])) obj[f.name] = arr;
      commit(); draw();
    } }, "＋ 添加" + (f.label || ""));
    box.replaceChildren(h("div", { class: "objs-head", title: f.tip || "" }, `${f.label || f.name}（${arr.length}）`), ...cards, add);
  };
  draw();
  return box;
}

// 单个对象字段：没有 = 一个「设置」按钮；有 = 一张卡片（可换类型、可去掉）
function objBlock(schema, f, obj, changed, opts) {
  const box = h("div", { class: "objs" });
  const choose = async () => {
    const e = await chooseType(schema, f.base, "设置：" + (f.label || f.name));
    if (e) { obj[f.name] = e.ref ? e.ref : fresh(e); changed(); draw(); }
  };
  const draw = () => {
    const item = obj[f.name];
    if (typeof item === "string") {
      box.replaceChildren(h("div", { class: "objs-head", title: f.tip || "" }, f.label || f.name),
        libCard(schema, f.base, item, null, () => { obj[f.name] = clone(libOf(schema, f.base, item).data); changed(); draw(); }, [
          h("button", { class: "btn small", type: "button", onclick: choose }, "换…"),
          h("button", { class: "btn small icon", type: "button", title: "去掉", html: ICONS.trash, onclick: () => { delete obj[f.name]; changed(); draw(); } })]));
      return;
    }
    if (!isObj(item)) {
      box.replaceChildren(h("div", { class: "objs-head", title: f.tip || "" }, f.label || f.name),
        h("button", { class: "btn small add", type: "button", onclick: choose }, "＋ 设置"));
      return;
    }
    const [e, cls] = kindOf(schema, f.base, item);
    const card = h("div", { class: "card" }, h("div", { class: "card-head" },
      h("span", { class: "card-title", title: e ? e.help : "" }, (f.label || f.name) + "：" + (e ? e.label : item.type || "？")),
      h("span", { class: "space" }),
      h("button", { class: "btn small icon", type: "button", title: "去掉", html: ICONS.trash, onclick: () => { delete obj[f.name]; changed(); draw(); } })));
    if (cls) card.append(renderForm(schema, cls, item, changed, sub(opts)));
    box.replaceChildren(card);
  };
  draw();
  return box;
}
