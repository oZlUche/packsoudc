// 468：可视化正文框（contenteditable）—— 百科正文、事件正文共用。字存的是游戏的记号（format.js 来回换），
// 这里只管「在排好的版面上改」：段落、小标题、列表、加粗斜体下划线删除线、颜色、在光标处放道具 / 链接小块
import { h } from "./app.js";
import { textToHtml, htmlToText } from "./format.js";

// 颜色在菜单里的中文名（键是游戏的颜色名 TextTemplate.STYLE_NAMES）
export const COLOR_NAMES = { fg: "正文", dim: "暗", hp: "生命", armor: "护甲", stamina: "耐力", mana: "法力", heal: "治疗", grant: "增益", receive: "受益",
  warn: "警告", danger: "危险", good: "好", faith: "信仰", fire: "火焰", frost: "冰霜", thunder: "雷电", toxin: "毒素", true: "真实",
  scorch: "灼烧", chill: "冰冷", shock: "感电", poison: "中毒", bleed: "流血" };

let defaultsSet = false;

export class RichText {
  // opts：ctx（format.js 的上下文）、onChange(text)、defaultColor（「默认颜色」用的字色）、onPasteImages(files)（没有 = 不收图）
  constructor(el, opts) {
    this.el = el;
    this.opts = opts;
    this.lastRange = null;
    if (!defaultsSet) {
      document.execCommand("defaultParagraphSeparator", false, "p");
      document.execCommand("styleWithCSS", false, false);
      defaultsSet = true;
    }
    el.addEventListener("focus", () => { RichText.active = this; this.ensureParagraph(); });
    el.addEventListener("beforeinput", () => this.ensureParagraph());
    el.addEventListener("input", () => this.changed());
    el.addEventListener("paste", async (e) => {
      const files = [...(e.clipboardData?.files || [])].filter((f) => f.type.startsWith("image/"));
      e.preventDefault();
      if (files.length) { if (this.opts.onPasteImages) await this.opts.onPasteImages(files); return; }
      const text = e.clipboardData.getData("text/plain");
      if (text) document.execCommand("insertText", false, text);
    });
    document.addEventListener("selectionchange", () => {
      const sel = getSelection();
      if (sel.rangeCount && el.contains(sel.getRangeAt(0).startContainer)) { this.lastRange = sel.getRangeAt(0).cloneRange(); RichText.active = this; }
    });
  }

  get text() { return htmlToText(this.el, this.opts.ctx); }
  set text(t) {
    this.el.replaceChildren(...(t === "" ? [] : textToHtml(t, this.opts.ctx)));
    this.el.classList.toggle("is-empty", t === "");
  }

  changed() {
    const t = this.text;
    this.el.classList.toggle("is-empty", t === "");
    this.opts.onChange && this.opts.onChange(t);
  }

  // 光标本来就在框里（点工具栏不抢焦点）就别动它；否则回到上次的位置，没有就放到最后
  restoreRange() {
    const el = this.el;
    const sel = getSelection();
    if (document.activeElement === el && sel.rangeCount && el.contains(sel.getRangeAt(0).startContainer)) return;
    el.focus();
    if (this.lastRange && el.contains(this.lastRange.startContainer)) { sel.removeAllRanges(); sel.addRange(this.lastRange); }
    else { const r = document.createRange(); r.selectNodeContents(el); r.collapse(false); sel.removeAllRanges(); sel.addRange(r); }
  }

  // 空的框先放一个空段落再打字（不然 Chrome 把第一行打成光秃秃的字，不在段落里）
  ensureParagraph() {
    const el = this.el;
    const bare = !el.firstChild || [...el.childNodes].every((n) => n.nodeName === "BR" || (n.nodeType === Node.TEXT_NODE && n.textContent === ""));
    if (!bare) return;
    const p = document.createElement("p");
    p.append(document.createElement("br"));
    el.replaceChildren(p);
    const r = document.createRange();
    r.setStart(p, 0);
    r.collapse(true);
    getSelection().removeAllRanges();
    getSelection().addRange(r);
  }

  cmd(name, arg) {
    this.restoreRange();
    document.execCommand(name, false, arg);
    this.changed();
  }

  currentBlock() {
    const sel = getSelection();
    if (!sel.rangeCount) return null;
    let n = sel.getRangeAt(0).startContainer;
    while (n && n.parentNode !== this.el) n = n.parentNode;
    return n && n.parentNode === this.el ? n : null;
  }

  toggleHeading() {
    this.restoreRange();
    const b = this.currentBlock();
    this.cmd("formatBlock", b && b.tagName === "H3" ? "<p>" : "<h3>");
  }

  // 列表自己做（Chrome 的 insertUnorderedList 会在 <p> 里套 <ul>，回车后光标乱跑）：选中的每一行进 / 出列表
  toggleList() {
    this.restoreRange();
    const el = this.el;
    const sel = getSelection();
    if (!sel.rangeCount) return;
    const range = sel.getRangeAt(0);
    const lines = [];
    for (const b of [...el.children]) {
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
      this.lastRange = r.cloneRange();
    }
    this.changed();
  }

  // name = 游戏的颜色名；null = 默认颜色
  applyColor(name, styles) {
    this.restoreRange();
    document.execCommand("foreColor", false, name === null ? this.opts.defaultColor : styles[name]);
    // foreColor 出来的是 <font color>：换成带颜色名的（同色的名字不止一个时，记住作者挑的那个）
    for (const f of [...this.el.querySelectorAll("font[color]")]) {
      const span = document.createElement("span");
      if (name !== null) { span.dataset.c = name; span.style.color = styles[name]; }
      span.append(...f.childNodes);
      f.replaceWith(span);
    }
    this.changed();
  }

  // 在光标处放一个不可拆的小块（道具名、页链接）
  insertNode(node) {
    this.restoreRange();
    const sel = getSelection();
    const r = sel.getRangeAt(0);
    r.deleteContents();
    r.insertNode(node);
    const after = document.createRange();
    after.setStartAfter(node);
    after.collapse(true);
    sel.removeAllRanges();
    sel.addRange(after);
    this.lastRange = after.cloneRange();
    this.changed();
  }

  // 工具栏按钮的亮 / 灭
  state() {
    const inside = this.el.contains(getSelection().anchorNode);
    const out = { inside };
    for (const k of ["bold", "italic", "underline", "strikeThrough"]) out[k] = inside && document.queryCommandState(k);
    const b = inside ? this.currentBlock() : null;
    out.list = !!b && b.tagName === "UL";
    out.heading = !!b && b.tagName === "H3";
    return out;
  }
}
RichText.active = null;

// 颜色按游戏里的顺序：默认 / 常用色 / 伤害类型 / 元素状态，各一组
export function colorItems(meta, apply) {
  const out = [{ label: "默认颜色", action: () => apply(null) }, "-"];
  for (const name of meta.style_order) {
    if (!meta.styles[name]) continue;
    out.push({ label: COLOR_NAMES[name] || name, swatch: meta.styles[name], action: () => apply(name) });
    if (name === "faith" || name === "true") out.push("-");
  }
  return out;
}

// 贴在 anchor 下面的两列颜色面板
export function colorMenu(anchor, items) {
  document.querySelector(".dropdown.colors")?.remove();
  const r = anchor.getBoundingClientRect();
  const drop = h("div", { class: "dropdown colors", style: { left: r.left + "px", top: r.bottom + 2 + "px" } });
  for (const it of items) {
    if (it === "-") { drop.append(h("div", { class: "sep" })); continue; }
    const row = h("div", { class: "item" }, it.swatch ? h("span", { class: "swatch", style: { background: it.swatch } }) : null, h("span", {}, it.label));
    row.addEventListener("mousedown", (e) => e.preventDefault());
    row.addEventListener("click", () => { drop.remove(); it.action(); });
    drop.append(row);
  }
  document.body.append(drop);
  setTimeout(() => document.addEventListener("mousedown", function off(e) { if (!drop.contains(e.target)) { drop.remove(); document.removeEventListener("mousedown", off); } }), 0);
}
