// 468：独立编辑器的公共部分 —— 和后台说话、心跳、菜单栏、工具栏、弹窗。百科 / 事件 / 道具三个编辑器共用
const params = new URLSearchParams(location.search);
const TOKEN = params.get("t") || sessionStorage.getItem("editor-token") || "";
sessionStorage.setItem("editor-token", TOKEN);

export async function api(route, data) {
  const opt = { headers: { "X-Token": TOKEN } };
  if (data !== undefined) {
    opt.method = "POST";
    opt.headers["Content-Type"] = "application/json";
    opt.body = JSON.stringify(data);
  }
  const res = await fetch("/api/" + route, opt);
  if (!res.ok && res.status !== 200) throw new Error(`${route}: ${res.status}`);
  return res.json();
}

// 心跳：后台靠它知道窗口还开着；窗口关了发 bye，后台几秒后自己退（作者 12-07：关编辑器后台一定要关）
export function startSession(onPing) {
  let alive = true;
  const beat = async () => {
    try { const r = await api("ping"); alive = true; onPing && onPing(r, true); }
    catch (e) { if (alive) { alive = false; } onPing && onPing(null, false); }
  };
  beat();
  setInterval(beat, 5000);
  addEventListener("pagehide", () => navigator.sendBeacon(`/api/bye?t=${encodeURIComponent(TOKEN)}`));
}

export function h(tag, attrs = {}, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k === "class") el.className = v;
    else if (k === "style" && typeof v === "object") Object.assign(el.style, v);
    else if (k.startsWith("on")) el.addEventListener(k.slice(2), v);
    else if (k === "html") el.innerHTML = v;
    else el.setAttribute(k, v === true ? "" : v);
  }
  for (const kid of kids.flat()) {
    if (kid === null || kid === undefined || kid === false) continue;
    el.append(kid instanceof Node ? kid : document.createTextNode(String(kid)));
  }
  return el;
}

export const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

// 线条图标（16 格，描边），照 Fluent 的样子手画
const svg = (d) => `<svg viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
export const ICONS = {
  newpage: svg('<path d="M5 2.5h6l4 4v11H5z"/><path d="M11 2.5v4h4"/><path d="M10 10v5M7.5 12.5h5"/>'),
  save: svg('<path d="M4 3h10l3 3v11H4z"/><path d="M7 3v4h6V3"/><rect x="7" y="11" width="7" height="6"/>'),
  sync: svg('<path d="M6 15h-.5a3.5 3.5 0 0 1-.4-7A5 5 0 0 1 14.8 7a3.5 3.5 0 0 1 .7 6.9"/><path d="M10 10v7M7.5 12.5 10 10l2.5 2.5"/>'),
  undo: svg('<path d="M7 5 3.5 8.5 7 12"/><path d="M3.5 8.5H12a4.5 4.5 0 0 1 0 9H9"/>'),
  redo: svg('<path d="m13 5 3.5 3.5L13 12"/><path d="M16.5 8.5H8a4.5 4.5 0 0 0 0 9h3"/>'),
  list: svg('<circle cx="4.5" cy="5.5" r=".8" fill="currentColor"/><circle cx="4.5" cy="10" r=".8" fill="currentColor"/><circle cx="4.5" cy="14.5" r=".8" fill="currentColor"/><path d="M8 5.5h9M8 10h9M8 14.5h9"/>'),
  image: svg('<rect x="2.5" y="3.5" width="15" height="13" rx="1.5"/><circle cx="7" cy="8" r="1.5"/><path d="m3 15 4.5-4.5 3 3 2-2 4.5 4"/>'),
  item: svg('<path d="M6 7V5.5a4 4 0 0 1 8 0V7"/><path d="M3.5 7h13l-1 10h-11z"/>'),
  link: svg('<path d="M8.5 11.5a3 3 0 0 0 4.2 0l3-3a3 3 0 0 0-4.2-4.2l-1 1"/><path d="M11.5 8.5a3 3 0 0 0-4.2 0l-3 3a3 3 0 0 0 4.2 4.2l1-1"/>'),
  clear: svg('<path d="M4 4h10M9 4l-3 12"/><path d="m12 12 5 5M17 12l-5 5"/>'),
  panel: svg('<rect x="2.5" y="3.5" width="15" height="13" rx="1.5"/><path d="M12.5 3.5v13"/>'),
  nav: svg('<rect x="2.5" y="3.5" width="15" height="13" rx="1.5"/><path d="M7.5 3.5v13"/>'),
  trash: svg('<path d="M3.5 5.5h13M8 5.5V3.5h4v2M5 5.5l1 11.5h8l1-11.5"/>'),
  search: svg('<circle cx="8.5" cy="8.5" r="5"/><path d="m12.5 12.5 4.5 4.5"/>'),
  up: svg('<path d="M10 16V4M5 9l5-5 5 5"/>'),
  down: svg('<path d="M10 4v12M5 11l5 5 5-5"/>'),
  plus: svg('<path d="M10 4v12M4 10h12"/>'),
  chev: '<svg class="chev" viewBox="0 0 10 10"><path d="M2 3.5 5 6.5 8 3.5" fill="none" stroke="currentColor" stroke-width="1.4"/></svg>',
};

// 工具栏按钮：mousedown 不抢焦点（正文里的选区留着）
export function tbButton({ icon, glyph, glyphStyle, label, title, action, cls = "" }) {
  const b = h("button", { class: "tb " + cls, title: title || label || "", type: "button" });
  if (icon) b.insertAdjacentHTML("beforeend", ICONS[icon]);
  if (glyph) b.append(h("span", { class: "glyph", style: glyphStyle || {} }, glyph));
  if (label) b.append(h("span", {}, label));
  b.addEventListener("mousedown", (e) => e.preventDefault());
  b.addEventListener("click", () => action && action());
  return b;
}
export const tbSep = () => h("span", { class: "tb-sep" });
export const tbSpace = () => h("span", { class: "tb-space" });

// 菜单栏：menus = [{title, items: () => [{label, key, action, checked, disabled, swatch} | "-"]}]
export function menubar(el, menus) {
  let open = null;
  const close = () => { if (open) { open.drop.remove(); open.btn.classList.remove("open"); open = null; } };
  const show = (btn, m) => {
    close();
    const drop = h("div", { class: "dropdown" });
    for (const it of m.items()) {
      if (it === "-") { drop.append(h("div", { class: "sep" })); continue; }
      const row = h("div", { class: "item" + (it.checked ? " checked" : "") + (it.disabled ? " disabled" : "") },
        it.swatch ? h("span", { class: "swatch", style: { background: it.swatch } }) : null,
        h("span", {}, it.label), it.key ? h("span", { class: "key" }, it.key) : null);
      row.addEventListener("mousedown", (e) => e.preventDefault());
      row.addEventListener("click", () => { close(); it.action && it.action(); });
      drop.append(row);
    }
    const r = btn.getBoundingClientRect();
    drop.style.left = r.left + "px";
    drop.style.top = r.bottom + 2 + "px";
    document.body.append(drop);
    btn.classList.add("open");
    open = { btn, drop };
  };
  for (const m of menus) {
    const btn = h("button", { class: "menu-btn", type: "button" }, m.title);
    btn.addEventListener("mousedown", (e) => { e.preventDefault(); open && open.btn === btn ? close() : show(btn, m); });
    btn.addEventListener("mouseenter", () => { if (open && open.btn !== btn) show(btn, m); });
    el.append(btn);
  }
  document.addEventListener("mousedown", (e) => { if (open && !open.drop.contains(e.target) && !el.contains(e.target)) close(); });
  addEventListener("keydown", (e) => { if (e.key === "Escape") close(); });
  addEventListener("blur", close);
}

// 弹窗
export function dialog({ title, body, buttons = [], width }) {
  return new Promise((resolve) => {
    const foot = h("div", { class: "dlg-foot" });
    const dlg = h("div", { class: "dialog", style: width ? { width } : {} },
      h("div", { class: "dlg-title" }, title), h("div", { class: "dlg-body" }, body), foot);
    const back = h("div", { class: "backdrop" }, dlg);
    const done = (v) => { back.remove(); removeEventListener("keydown", onKey, true); resolve(v); };
    const onKey = (e) => { if (e.key === "Escape") { e.stopPropagation(); done(null); } };
    for (const b of buttons) foot.append(h("button", { class: "btn " + (b.cls || ""), type: "button", onclick: () => done(b.value) }, b.label));
    back.addEventListener("mousedown", (e) => { if (e.target === back) done(null); });
    addEventListener("keydown", onKey, true);
    document.body.append(back);
    const first = dlg.querySelector("input, textarea, select");
    if (first) setTimeout(() => first.focus(), 0);
    dlg.done = done;
  });
}

export async function confirmBox(title, text, okLabel = "确定", danger = false) {
  return (await dialog({ title, body: h("div", { class: "hint", style: { fontSize: "14px", color: "var(--text)" } }, text),
    buttons: [{ label: okLabel, value: true, cls: danger ? "primary danger" : "primary" }, { label: "取消", value: false }] })) === true;
}

// 搜索挑一个：rows = [{id, name, sub, color}]
export function pick(title, rows) {
  return new Promise((resolve) => {
    const input = h("input", { class: "search", placeholder: "搜索名字或 id" });
    const list = h("div", { class: "pick-list" });
    let shown = [], sel = 0, dlgEl;
    const fill = () => {
      const q = input.value.trim().toLowerCase();
      shown = rows.filter((r) => !q || (r.name + " " + r.id + " " + (r.sub || "")).toLowerCase().includes(q)).slice(0, 400);
      sel = 0;
      list.replaceChildren(...shown.map((r, i) => {
        const o = h("div", { class: "opt" + (i === sel ? " sel" : "") }, r.img !== undefined ? h("img", { class: "pick-img", src: r.img || "data:," }) : null,
          h("span", { style: r.color ? { color: r.color } : {} }, r.name), h("span", { class: "sub" }, r.sub || r.id));
        o.addEventListener("click", () => finish(r.id));
        return o;
      }));
    };
    const finish = (id) => { back.remove(); resolve(id); };
    input.addEventListener("input", fill);
    input.addEventListener("keydown", (e) => {
      if (e.key === "ArrowDown" || e.key === "ArrowUp") {
        e.preventDefault();
        sel = Math.max(0, Math.min(shown.length - 1, sel + (e.key === "ArrowDown" ? 1 : -1)));
        [...list.children].forEach((c, i) => c.classList.toggle("sel", i === sel));
        list.children[sel]?.scrollIntoView({ block: "nearest" });
      } else if (e.key === "Enter" && shown[sel]) finish(shown[sel].id);
      else if (e.key === "Escape") finish(null);
    });
    dlgEl = h("div", { class: "dialog" }, h("div", { class: "dlg-title" }, title), h("div", { class: "dlg-body" }, input, list),
      h("div", { class: "dlg-foot" }, h("button", { class: "btn", type: "button", onclick: () => finish(null) }, "取消")));
    const back = h("div", { class: "backdrop" }, dlgEl);
    back.addEventListener("mousedown", (e) => { if (e.target === back) finish(null); });
    document.body.append(back);
    fill();
    setTimeout(() => input.focus(), 0);
  });
}

let toastTimer = 0;
export function toast(text, ms = 2600) {
  document.querySelector(".toast")?.remove();
  const t = h("div", { class: "toast" }, text);
  document.body.append(t);
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => t.remove(), ms);
}

// 贴在某个元素上方的小浮窗（状态栏点开问题列表）
export function popover(anchor, content) {
  document.querySelector(".popover")?.remove();
  const p = h("div", { class: "popover" }, content);
  document.body.append(p);
  const r = anchor.getBoundingClientRect();
  p.style.left = Math.max(8, Math.min(r.left, innerWidth - p.offsetWidth - 8)) + "px";
  p.style.top = r.top - p.offsetHeight - 6 + "px";
  const off = (e) => { if (!p.contains(e.target) && e.target !== anchor) { p.remove(); document.removeEventListener("mousedown", off); } };
  setTimeout(() => document.addEventListener("mousedown", off), 0);
  return p;
}

// 选图：文件对话框 → dataURL 数组
export function chooseImages(multiple = false) {
  return new Promise((resolve) => {
    const input = h("input", { type: "file", accept: "image/png,image/jpeg,image/webp", style: { display: "none" } });
    if (multiple) input.multiple = true;
    input.addEventListener("change", async () => { resolve(await Promise.all([...input.files].map(readDataUrl))); input.remove(); });
    document.body.append(input);
    input.click();
  });
}
export const readDataUrl = (file) => new Promise((ok) => { const r = new FileReader(); r.onload = () => ok(r.result); r.readAsDataURL(file); });
