// 468：Godot 富文本（BBCode）→ HTML，给道具编辑器画游戏里的悬浮说明。只认悬浮说明和战斗力面板用到的那几种标签：
// b i u s / color / font_size / outline_size + outline_color / img / url（词条）/ table + cell / right / center / hint；别的标签去掉、字留着
import { esc } from "./app.js";

// [名=值]（值一直到 ]，可以有空格：[hint=T 1.2/秒 × C 1.0]）或 [名 属性=值 …]（[cell expand=1]）
const TAG = /\[(\/?)([a-z_]+)(?:=([^\]]*))?((?:\s+[a-z_]+=[^\]\s]+)*)\]/g;

// res://… → 后台的 /res/…
const resUrl = (p) => (p.startsWith("res://") ? "/res/" + p.slice(6) : p);

function attrs(s) {
  const out = {};
  for (const m of (s || "").matchAll(/([a-z_]+)=([^\]\s]+)/g)) out[m[1]] = m[2];
  return out;
}

// opts.terms = {词条 id: {name, text}}：词条悬停时 title 显示它的说明（纯文字）
export function bbcodeToHtml(src, opts = {}) {
  const terms = opts.terms || {};
  let out = "";
  const stack = [];
  let last = 0;
  // 一张表：先收齐它的格子，关表时一次画出来（列数、哪列撑开要看全部格子）
  const tables = [];
  const emit = (html) => { if (tables.length && tables[tables.length - 1].cell !== null) tables[tables.length - 1].cell += html; else if (tables.length) tables[tables.length - 1].loose += html; else out += html; };
  const text = (s) => emit(esc(s.replace(/\[lb\]/g, "[").replace(/\[rb\]/g, "]")).replace(/\n/g, "<br>"));
  src = String(src || "");
  for (const m of src.matchAll(TAG)) {
    text(src.slice(last, m.index));
    last = m.index + m[0].length;
    const [, close, name, val, rest] = m;
    if (name === "lb" || name === "rb") { emit(name === "lb" ? "[" : "]"); continue; }
    if (name === "img" && !close) {
      const end = src.indexOf("[/img]", last);
      const path = src.slice(last, end < 0 ? undefined : end);
      last = end < 0 ? src.length : end + 6;
      const [w, hgt] = (val || "").split("x").map((x) => parseInt(x, 10));
      if (/blank\.png$/.test(path)) {     // 表格最后一行撑列宽用的透明图
        emit(`<span class="bb-spacer" style="width:${w || 0}px"></span>`);
        continue;
      }
      const st = [w ? `width:${w}px` : "", hgt ? `height:${hgt}px` : ""].filter(Boolean).join(";");
      emit(`<img class="bb-img" src="${esc(resUrl(path))}" style="${st}" alt="">`);
      continue;
    }
    if (close) {
      if (name === "table") {
        const t = tables.pop();
        if (!t) continue;
        if (t.cell !== null) { t.cells.push({ html: t.cell, expand: t.expand }); t.cell = null; }
        const n = t.cols;
        const expand = Array(n).fill(false);
        t.cells.forEach((c, i) => { if (c.expand) expand[i % n] = true; });
        const colsCss = expand.map((e) => (e ? "minmax(0,1fr)" : "auto")).join(" ");
        emit(`<div class="bb-table" style="grid-template-columns:${colsCss}">${t.cells.map((c) => `<div class="bb-cell">${c.html}</div>`).join("")}</div>`);
        continue;
      }
      if (name === "cell") {
        const t = tables[tables.length - 1];
        if (t && t.cell !== null) { t.cells.push({ html: t.cell, expand: t.expand }); t.cell = null; }
        continue;
      }
      // 关到最近的同名标签
      const at = stack.map((x) => x.name).lastIndexOf(name);
      if (at < 0) continue;
      while (stack.length > at) emit(stack.pop().end);
      continue;
    }
    if (name === "table") { tables.push({ cols: Math.max(1, parseInt(val, 10) || 1), cells: [], cell: null, expand: false, loose: "" }); continue; }
    if (name === "cell") {
      const t = tables[tables.length - 1];
      if (!t) continue;
      if (t.cell !== null) t.cells.push({ html: t.cell, expand: t.expand });
      t.cell = "";
      t.expand = attrs(rest).expand !== undefined && attrs(rest).expand !== "0";
      continue;
    }
    let open = "", end = "</span>";
    switch (name) {
      case "b": open = "<b>"; end = "</b>"; break;
      case "i": open = "<i>"; end = "</i>"; break;
      case "u": open = "<u>"; end = "</u>"; break;
      case "s": open = "<s>"; end = "</s>"; break;
      case "color": open = `<span style="color:${esc(val || "inherit")}">`; break;
      case "font_size": open = `<span style="font-size:${parseInt(val, 10) || 16}px">`; break;
      case "outline_size": open = `<span style="--ol:${parseInt(val, 10) || 0}px">`; break;
      case "outline_color": open = `<span class="bb-outline" style="--olc:${esc(val || "#000")}">`; break;
      case "right": open = `<div style="text-align:right">`; end = "</div>"; break;
      case "center": open = `<div style="text-align:center">`; end = "</div>"; break;
      case "hint": open = `<span class="bb-hint" title="${esc(val || "")}">`; break;
      case "url": {
        const id = (val || "").replace(/^term:/, "");
        const t = terms[id];
        const title = t ? `${plain(t.name)}${t.text ? "：" + plain(t.text) : ""}` : "";
        open = `<span class="bb-term" data-term="${esc(id)}" title="${esc(title)}">`;
        break;
      }
      default: open = "<span>";
    }
    stack.push({ name, end });
    emit(open);
  }
  text(src.slice(last));
  while (stack.length) emit(stack.pop().end);
  return out;
}

// BBCode → 纯文字（悬停说明用）
export function plain(src) {
  return String(src || "").replace(/\[img[^\]]*\][^[]*\[\/img\]/g, "").replace(TAG, "").replace(/\[lb\]/g, "[").replace(/\[rb\]/g, "]");
}
