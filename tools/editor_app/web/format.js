// 468：正文记号 ⇄ 可直接编辑的版面（contenteditable）。记号是游戏的 TextTemplate / 百科记号：
//   {b}{/b} 加粗  {i}{/i} 斜体  {u}{/u} 下划线  {s}{/s} 删除线  {h}{/h} 小标题  {c:颜色名}{/c} 颜色
//   {item:id} 道具名  {link:页 id} 链到某页  {img:名字} 一行一张图  行首「· 」列表
//   其余 {…}（{key:…}{zone:…}{faith:…} 等占位符）原样保留成不可拆的小块
// 存回去的字和读进来的字一个字不差（没改过的页来回一趟不变，测试逐页比对）
const TOKEN = /\{(\/?)([a-z_]+)(?::([^{}\n]*))?\}/g;
const PAIRED = new Set(["b", "i", "u", "s", "h", "c"]);
const TAG = { b: "B", i: "I", u: "U", s: "S" };
export const BULLET = "· ";
const IMG_LINE = /^\{img:([A-Za-z0-9_\-]+)\}$/;

// ctx: {styles:{name:#hex}, rarity:[#hex], items:{id:{name,rarity}}, pages:{id:title}, raw:{token:text}, imgUrl:(name)=>url, textColor}
export function textToHtml(text, ctx) {
  const lines = String(text ?? "").split("\n");
  const out = [];
  let list = null;
  for (const line of lines) {
    if (line.startsWith(BULLET)) {
      if (!list) { list = document.createElement("ul"); out.push(list); }
      const li = document.createElement("li");
      fillInline(li, line.slice(BULLET.length), ctx);
      list.append(li);
      continue;
    }
    list = null;
    const img = line.match(IMG_LINE);
    if (img) { out.push(figure(img[1], ctx)); continue; }
    const head = line.match(/^\{h\}(.*)\{\/h\}$/);
    if (head && !head[1].includes("{/h}") && !head[1].includes("{h}")) {
      const h3 = document.createElement("h3");
      fillInline(h3, head[1], ctx);
      out.push(h3);
      continue;
    }
    const p = document.createElement("p");
    if (line === "") p.append(document.createElement("br"));
    else fillInline(p, line, ctx);
    out.push(p);
  }
  return out;
}

export function figure(name, ctx) {
  const f = document.createElement("figure");
  f.contentEditable = "false";
  f.dataset.img = name;
  const img = document.createElement("img");
  img.src = ctx.imgUrl(name);
  img.alt = name;
  img.draggable = false;
  f.append(img);
  return f;
}

// 一行里的记号：先配对（配不上的开 / 关记号当原样小块，来回不丢字），再搭元素
function fillInline(parent, line, ctx) {
  const parts = [];
  let at = 0;
  for (const m of line.matchAll(TOKEN)) {
    if (m.index > at) parts.push({ t: "text", v: line.slice(at, m.index) });
    const [all, close, name, arg] = m;
    if (PAIRED.has(name) && (close ? arg === undefined : (name === "c") === (arg !== undefined))) parts.push({ t: close ? "close" : "open", name, arg, raw: all });
    else if (!close && name === "item" && arg) parts.push({ t: "item", id: arg, raw: all });
    else if (!close && name === "link" && arg) parts.push({ t: "link", id: arg, raw: all });
    else parts.push({ t: "raw", raw: all });
    at = m.index + all.length;
  }
  if (at < line.length) parts.push({ t: "text", v: line.slice(at) });
  const stack = [];
  for (const p of parts) {
    if (p.t === "open") stack.push(p);
    else if (p.t === "close") {
      const top = stack[stack.length - 1];
      if (top && top.name === p.name) { top.mate = p; p.mate = top; stack.pop(); }
    }
  }
  const open = [parent];
  for (const p of parts) {
    const cur = open[open.length - 1];
    if (p.t === "text") cur.append(document.createTextNode(p.v));
    else if ((p.t === "open" || p.t === "close") && !p.mate) cur.append(rawChip(p.raw, ctx));
    else if (p.t === "open") { const el = styleEl(p, ctx); cur.append(el); open.push(el); }
    else if (p.t === "close") open.pop();
    else if (p.t === "item") cur.append(itemChip(p.id, ctx));
    else if (p.t === "link") cur.append(linkChip(p.id, ctx));
    else cur.append(rawChip(p.raw, ctx));
  }
}

function styleEl(p, ctx) {
  if (TAG[p.name]) return document.createElement(TAG[p.name]);
  const span = document.createElement("span");
  if (p.name === "h") span.dataset.h = "";
  else { span.dataset.c = p.arg; span.style.color = colorOf(p.arg, ctx); }
  return span;
}

export function colorOf(name, ctx) {
  if (name.startsWith("#")) return name;
  return ctx.styles[name] || ctx.textColor;
}

export function itemChip(id, ctx) {
  const it = ctx.items[id];
  const s = chip("item", it ? it.name : id);
  s.dataset.item = id;
  s.style.color = it ? ctx.rarity[it.rarity] || ctx.textColor : "#ff8080";
  s.title = "道具 " + id;
  return s;
}

export function linkChip(id, ctx) {
  const s = chip("link", ctx.pages[id] || id);
  s.dataset.link = id;
  s.title = "链接到页 " + id;
  return s;
}

function rawChip(raw, ctx) {
  const s = chip("raw", ctx.raw?.[raw] || raw);
  s.dataset.raw = raw;
  s.title = raw;
  return s;
}

function chip(kind, text) {
  const s = document.createElement("span");
  s.className = "tok " + kind;
  s.contentEditable = "false";
  s.textContent = text;
  return s;
}

// 版面 → 记号字
export function htmlToText(root, ctx) {
  const lines = [];
  for (const node of root.childNodes) block(node, lines, ctx);
  return lines.join("\n");
}

function block(node, lines, ctx) {
  if (node.nodeType === Node.TEXT_NODE) {
    const t = clean(node.textContent);
    if (t.trim() !== "") lines.push(t);
    return;
  }
  if (node.nodeType !== Node.ELEMENT_NODE) return;
  const tag = node.tagName;
  if (node.dataset.img !== undefined) { lines.push(`{img:${node.dataset.img}}`); return; }
  if (tag === "UL" || tag === "OL") {
    for (const li of node.children) {
      if (li.tagName === "UL" || li.tagName === "OL") { block(li, lines, ctx); continue; }
      for (const l of splitLines(inline(li, ctx))) lines.push(BULLET + l);
    }
    return;
  }
  if (tag === "BR") { lines.push(""); return; }
  if (/^H[1-6]$/.test(tag)) {
    for (const l of splitLines(inline(node, ctx))) lines.push(l === "" ? "" : `{h}${l}{/h}`);
    return;
  }
  // 块里套块（Chrome 有时会把 <p> 放进 <div>）：拆开逐个处理
  if ([...node.children].some((c) => /^(P|DIV|H[1-6]|UL|OL|FIGURE)$/.test(c.tagName))) {
    for (const c of node.childNodes) block(c, lines, ctx);
    return;
  }
  for (const l of splitLines(inline(node, ctx))) lines.push(l);
}

// 块末尾那个占位的 <br> 不算一行
function splitLines(s) {
  if (s.endsWith("\n")) s = s.slice(0, -1);
  return s.split("\n");
}

const clean = (s) => s.replace(/ /g, " ").replace(/[​﻿]/g, "");

function inline(node, ctx) {
  let out = "";
  for (const c of node.childNodes) {
    if (c.nodeType === Node.TEXT_NODE) { out += clean(c.textContent); continue; }
    if (c.nodeType !== Node.ELEMENT_NODE) continue;
    const d = c.dataset;
    if (d.item !== undefined) { out += `{item:${d.item}}`; continue; }
    if (d.link !== undefined) { out += `{link:${d.link}}`; continue; }
    if (d.raw !== undefined) { out += d.raw; continue; }
    if (d.img !== undefined) { out += `\n{img:${d.img}}\n`; continue; }
    if (c.tagName === "BR") { out += "\n"; continue; }
    const body = inline(c, ctx);
    if (body === "") continue;
    out += wrap(c, body, ctx);
  }
  return out;
}

function wrap(el, body, ctx) {
  const tag = el.tagName;
  let pre = "", post = "";
  const add = (name, arg) => { pre += arg === undefined ? `{${name}}` : `{${name}:${arg}}`; post = `{/${name}}` + post; };
  if (tag === "B" || tag === "STRONG") add("b");
  else if (tag === "I" || tag === "EM") add("i");
  else if (tag === "U") add("u");
  else if (tag === "S" || tag === "STRIKE" || tag === "DEL") add("s");
  if (el.dataset.h !== undefined) add("h");
  if (el.dataset.c !== undefined) add("c", el.dataset.c);
  else {
    const color = tag === "FONT" ? el.getAttribute("color") : el.style?.color;
    const name = color ? nameOfColor(color, ctx) : null;
    if (name) add("c", name);
  }
  // Chrome 用 style 写的粗体 / 斜体 / 线（极少见，粘贴进来的）
  const st = el.style || {};
  if (tag === "SPAN" && (st.fontWeight === "bold" || Number(st.fontWeight) >= 600)) add("b");
  if (tag === "SPAN" && st.fontStyle === "italic") add("i");
  if (tag === "SPAN" && /underline/.test(st.textDecoration || "")) add("u");
  if (tag === "SPAN" && /line-through/.test(st.textDecoration || "")) add("s");
  // 行内的段落（粘贴来的 <p> 套在别处）
  if (tag === "P" || tag === "DIV") return body + "\n";
  if (!pre) return body;
  // 样式跨了行（加粗里按了回车）：每一行各包一对，记号不跨行
  return body.split("\n").map((seg) => (seg === "" ? "" : pre + seg + post)).join("\n");
}

function hex(color) {
  const c = color.trim().toLowerCase();
  if (c.startsWith("#")) return c.length === 4 ? "#" + [...c.slice(1)].map((x) => x + x).join("") : c;
  const m = c.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
  return m ? "#" + m.slice(1, 4).map((n) => Number(n).toString(16).padStart(2, "0")).join("") : c;
}

function nameOfColor(color, ctx) {
  const x = hex(color);
  if (x === hex(ctx.textColor)) return null;
  for (const [n, v] of Object.entries(ctx.styles)) if (hex(v) === x) return n;
  return x;
}

// 只数给人看的字（记号不算）
export function visibleLength(text) {
  return String(text ?? "").replace(/\{[^{}\n]*\}/g, "").replace(/^· /gm, "").replace(/\n/g, "").length;
}
