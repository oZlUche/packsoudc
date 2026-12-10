// 468：形状画板（照 Godot 窗口版的 ShapeEditor）—— 同一张网格上画占格和三种标记格（增益、受益、装载）；道具图按游戏里的大小叠在占格上，
// 标记格画包里格位上的那几个图标（同样的大小：格宽的 2/3，一格上好几种就沿对角线错开）。
// 坐标：原点 (0,0) 是包围盒左上角（不一定被占住），x 向右、y 向下；标记格在轮廓之外，可以是负数，所以四周留边。
// 左键填、右键清，按住拖着画。输出：形状是 "0/1" 数字串的数组，标记格是 [x, y] 偏移（按 y 再按 x 排，免得 git diff 抖）。
// 标记格不能画在占住的格上（装载格可以画在包围盒里空着的格上：弓的弦里）
export const MARKS = ["grant", "receive", "load"];
const MAX_SIDE = 8, MIN_PAD = 2, MAX_PAD = 4;
const key = (x, y) => `${x},${y}`;
const unkey = (k) => k.split(",").map(Number);

export class ShapeGrid {
  constructor(el, { colors, onChange, onHover }) {
    this.el = el;
    this.colors = colors;
    this.fields = colors.fields || { grant: "grant_cells", receive: "receive_cells", load: "load_cells" };
    this.onChange = onChange || (() => {});
    this.onHover = onHover || (() => {});
    this.layer = "shape";
    this.showArt = true;
    this.w = 1; this.h = 1; this.pad = MIN_PAD;
    this.bits = [[false]];
    this.marks = Object.fromEntries(MARKS.map((k) => [k, new Set()]));
    this.art = ""; this.artSize = null;
    this.hover = null;
    this.painting = null;     // 按住拖着画：{add}
    el.classList.add("shape-grid");
    el.addEventListener("contextmenu", (e) => e.preventDefault());
    el.addEventListener("mouseleave", () => { this.hover = null; this.onHover(null); this.render(); });
    addEventListener("mouseup", () => { this.painting = null; });
  }

  // JSON → 画板
  set(rows, adjacency, art) {
    rows = Array.isArray(rows) && rows.length ? rows.map(String) : ["1"];
    this.h = Math.min(MAX_SIDE, rows.length);
    this.w = Math.max(1, Math.min(MAX_SIDE, ...rows.map((r) => r.length)));
    this.bits = Array.from({ length: this.h }, (_, y) => Array.from({ length: this.w }, (_, x) => (rows[y] || "")[x] === "1"));
    for (const k of MARKS) this.marks[k] = new Set((adjacency?.[this.fields[k]] || []).map(([x, y]) => key(x, y)));
    this.setArt(art);
    this.refit();
    this.render();
  }

  setArt(url) {
    if (url === this.art) return;
    this.art = url || "";
    this.artSize = null;
    if (!this.art) return;
    const img = new Image();
    img.onload = () => { if (this.art === url) { this.artSize = [img.naturalWidth, img.naturalHeight]; this.render(); } };
    img.src = this.art;
  }

  shapeRows() { return this.bits.map((r) => r.map((b) => (b ? "1" : "0")).join("")); }
  hasShape() { return this.bits.some((r) => r.some(Boolean)); }
  cellCount() { return this.bits.reduce((n, r) => n + r.filter(Boolean).length, 0); }
  sorted(set) { return [...set].map(unkey).sort((a, b) => (a[1] - b[1]) || (a[0] - b[0])); }
  cells(kind) { return this.sorted(this.marks[kind]); }
  count(kind) { return this.marks[kind].size; }

  growTo(w, h) {
    this.w = Math.max(1, Math.min(MAX_SIDE, w));
    this.h = Math.max(1, Math.min(MAX_SIDE, h));
    this.bits = Array.from({ length: this.h }, (_, y) => Array.from({ length: this.w }, (_, x) => !!(this.bits[y] && this.bits[y][x])));
    this.refit();
    this.render();
    this.onChange("shape");
  }

  clearLayer() {
    if (this.layer === "shape") this.bits = this.bits.map((r) => r.map(() => false));
    else this.marks[this.layer].clear();
    this.render();
    this.onChange(this.layer);
  }

  // 边要装得下已有的标记格（读老道具时看不见标记比画错更糟）
  refit() {
    let need = MIN_PAD;
    for (const set of Object.values(this.marks)) for (const k of set) {
      const [x, y] = unkey(k);
      need = Math.max(need, -x, -y, x - this.w + 1, y - this.h + 1);
    }
    this.pad = Math.min(MAX_PAD, Math.max(MIN_PAD, need));
  }

  cols() { return this.w + this.pad * 2; }
  rows() { return this.h + this.pad * 2; }
  cell() { return Math.max(22, Math.min(56, Math.floor(440 / Math.max(this.cols(), this.rows())))); }
  inBox(x, y) { return x >= 0 && y >= 0 && x < this.w && y < this.h; }
  filled(x, y) { return this.inBox(x, y) && this.bits[y][x]; }

  apply(x, y, add) {
    if (this.layer === "shape") {
      if (!this.inBox(x, y) || this.bits[y][x] === add) return false;     // 形状只画在包围盒里；要更大先调画板尺寸
      this.bits[y][x] = add;
      return true;
    }
    if (this.filled(x, y)) return false;     // 标记格在轮廓之外
    const set = this.marks[this.layer];
    const k = key(x, y);
    if (add === set.has(k)) return false;
    if (add) set.add(k); else set.delete(k);
    return true;
  }

  render() {
    const c = this.cell(), cols = this.cols(), rows = this.rows(), C = this.colors;
    const el = this.el;
    el.style.width = cols * c + "px";
    el.style.height = rows * c + "px";
    el.style.setProperty("--cell", c + "px");
    const frag = document.createDocumentFragment();
    for (let gy = 0; gy < rows; gy++) for (let gx = 0; gx < cols; gx++) {
      const x = gx - this.pad, y = gy - this.pad;
      const d = document.createElement("div");
      d.className = "sg-cell" + (this.inBox(x, y) ? " box" : "") + (this.filled(x, y) ? " on" : "") + (x === 0 && y === 0 ? " origin" : "");
      d.style.left = gx * c + "px"; d.style.top = gy * c + "px";
      const here = MARKS.filter((k) => this.marks[k].has(key(x, y)));
      here.forEach((k, i) => d.append(this.mark(k, i, here.length, c)));
      if (this.hover && this.hover[0] === x && this.hover[1] === y) d.classList.add("hover");
      d.addEventListener("mousedown", (e) => {
        if (e.button !== 0 && e.button !== 2) return;
        e.preventDefault();
        const add = e.button === 0;
        this.painting = { add };
        if (this.apply(x, y, add)) { this.render(); this.onChange(this.layer); }
      });
      d.addEventListener("mouseenter", () => {
        this.hover = [x, y];
        this.onHover([x, y]);
        if (this.painting && this.apply(x, y, this.painting.add)) { this.render(); this.onChange(this.layer); return; }
        el.querySelector(".sg-cell.hover")?.classList.remove("hover");
        d.classList.add("hover");
      });
      frag.append(d);
    }
    if (this.art && this.showArt) {
      const img = document.createElement("img");
      img.className = "sg-art" + (this.layer === "shape" ? "" : " dim");
      img.src = this.art;
      img.alt = "";
      // 按图自己的大小画（@2x 一格 160），形状改了图也不跟着拉伸：哪里对不上一眼看得出
      const [aw, ah] = this.artSize || [this.w * 160, this.h * 160];
      Object.assign(img.style, { left: this.pad * c + "px", top: this.pad * c + "px", width: (aw / 160) * c + "px", height: (ah / 160) * c + "px" });
      frag.append(img);
    }
    el.replaceChildren(frag);
    el.dataset.layer = this.layer;
    el.style.setProperty("--receive", C.receive);
  }

  // 包里格位上的图标：边长 = 格宽 × 2/3；一格上好几种沿对角线错开（同 InventoryView._draw_marker）
  mark(kind, i, n, c) {
    const side = c * (this.colors.icon_scale || 0.67);
    const at = n > 1 ? 2 + (c - side - 4) * (i / (n - 1)) : (c - side) / 2;
    const m = document.createElement("img");
    m.className = "sg-mark";
    m.src = this.colors.icons[kind];
    m.alt = "";
    Object.assign(m.style, { left: at + "px", top: at + "px", width: side + "px", height: side + "px" });
    return m;
  }
}
