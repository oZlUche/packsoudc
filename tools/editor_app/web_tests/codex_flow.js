// 468：百科编辑器网页版的流程测试（Playwright）。先起后台：
//   godot --headless --path <仓库> --script res://tools/editor_app/server.gd -- --port 47800 --token abc
// 再跑：NODE_PATH=$(npm root -g) node tools/editor_app/web_tests/codex_flow.js
// 全部页「游戏记号 → 网页排版 → 游戏记号」来回一趟一字不差 → 新建页 → 打字、加粗、小标题、列表、引用道具、链接、颜色 → 贴图 → 保存 → 删除。
// 用完探针页 zz_probe 连同贴的图一起删掉；最后核对 data/ 和 assets/help/ 一个字节都没变
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const ROOT = path.resolve(__dirname, '../../..') + '/';
const URL = process.env.EDITOR_URL || 'http://127.0.0.1:47800';
const TOKEN = process.env.EDITOR_TOKEN || 'abc';
const PROBE = 'zz_probe';

// 路径 → 内容哈希；.import 由 Godot 导入时改写，只看在不在
function snapshot(dirs) {
  const out = {};
  const walk = (d) => {
    for (const n of fs.readdirSync(d, { withFileTypes: true })) {
      const p = path.join(d, n.name);
      if (n.isDirectory()) walk(p);
      else out[path.relative(ROOT, p)] = p.endsWith('.import') ? 'import' : crypto.createHash('sha1').update(fs.readFileSync(p)).digest('hex');
    }
  };
  for (const d of dirs) walk(ROOT + d);
  return out;
}
function diff(a, b) {
  const keys = new Set([...Object.keys(a), ...Object.keys(b)]);
  return [...keys].filter((k) => a[k] !== b[k]);
}

(async () => {
  if (fs.existsSync(`${ROOT}data/authoring/help_pages/${PROBE}.json`)) { console.log(`FAIL 盘上已经有 ${PROBE}，先删掉再跑`); process.exit(1); }
  const before = snapshot(['data', 'assets/help']);
  const browser = await chromium.launch({ args: ['--no-proxy-server'] });
  const page = await browser.newPage({ viewport: { width: 1600, height: 1000 } });
  const logs = [];
  page.on('pageerror', (e) => logs.push('pageerror: ' + e.message));
  page.on('console', (m) => { if (m.type() === 'error') logs.push('console: ' + m.text()); });
  const ok = (cond, msg) => { console.log((cond ? 'PASS ' : 'FAIL ') + msg); if (!cond) process.exitCode = 1; };
  const E = (f, a) => page.evaluate(f, a);
  await page.goto(`${URL}/codex.html?t=${TOKEN}`);
  await page.waitForFunction(() => window.__codex && window.__codex.S.cur, null, { timeout: 30000 });
  await page.waitForTimeout(1200);

  // 1. 每一页的中英正文来回转一趟
  const rt = await E(() => {
    const { S, textToHtml, htmlToText } = window.__codex;
    const bad = [];
    let n = 0;
    for (const p of Object.values(S.saved)) for (const t of [p.text || '', (p.texts || {}).en || '']) {
      const div = document.createElement('div');
      div.append(...textToHtml(t, S.ctx));
      n += 1;
      if (htmlToText(div, S.ctx) !== t) bad.push(p.id);
    }
    return { n, pages: Object.keys(S.saved).length, bad };
  });
  ok(rt.bad.length === 0, `${rt.pages} 页 ${rt.n} 段正文来回一趟${rt.bad.length ? '，不一致：' + rt.bad.join(', ') : '一字不差'}`);

  // 2. 新建页，打字、加粗、小标题、列表
  await page.click('#newPage');
  await page.fill('#title', '探针页');
  await page.fill('#props .field:nth-of-type(1) input', PROBE);
  await page.click('#body');
  await page.keyboard.type('第一行普通字');
  await page.keyboard.press('Enter');
  await page.keyboard.type('这里要加粗。');
  await page.keyboard.press('ArrowLeft');
  await page.keyboard.down('Shift'); for (let i = 0; i < 2; i++) await page.keyboard.press('ArrowLeft'); await page.keyboard.up('Shift');
  await page.click('button[title^="加粗"]');
  await page.keyboard.press('End');
  await page.keyboard.press('Enter');
  await page.keyboard.type('小标题行');
  await page.selectOption('select.tb-select', 'h3');
  await page.keyboard.press('End');
  await page.keyboard.press('Enter');
  await page.selectOption('select.tb-select', 'p');
  await page.keyboard.type('列表一');
  await page.click('button[title^="列表"]');
  await page.keyboard.press('Enter');
  await page.keyboard.type('列表二');
  await page.keyboard.press('Enter');
  await page.keyboard.press('Enter');

  // 3. 引用道具、链接到别的页，再打两个字上色
  await page.keyboard.type('引用 ');
  await page.click('button[title^="引用道具"]');
  await page.fill('.dialog input', 'bone_dice');
  await page.keyboard.press('Enter');
  await page.keyboard.type(' 和链接 ');
  await page.click('button[title^="链接到别的"]');
  await page.fill('.dialog input', 'armor');
  await page.waitForTimeout(100);
  await page.keyboard.press('Enter');
  await page.keyboard.type(' 火字');
  await page.keyboard.down('Shift'); for (let i = 0; i < 2; i++) await page.keyboard.press('ArrowLeft'); await page.keyboard.up('Shift');
  await page.click('button[title="颜色"]');
  await page.click('.dropdown .item:has-text("火焰")');
  await page.keyboard.press('End');
  await page.waitForTimeout(300);
  const text = await E(() => window.__codex.page(window.__codex.S.cur).text);
  const want = ['第一行普通字', '这里要{b}加粗{/b}。', '{h}小标题行{/h}', '· 列表一', '· 列表二', '{item:bone_dice}', '{link:armor}', '{c:fire}火字{/c}'];
  const miss = want.filter((w) => !text.includes(w));
  ok(miss.length === 0, miss.length ? `正文缺：${miss.join(' ')}\n${text}` : '正文存成游戏记号（加粗、小标题、列表、道具、链接、颜色）');

  // 4. Ctrl+V 贴一张宽图：自动缩小、存进 assets/help/shots/zh/，正文多一行 {img:}
  const dataUrl = await E(() => { const c = document.createElement('canvas'); c.width = 1600; c.height = 400; const g = c.getContext('2d'); g.fillStyle = '#c84'; g.fillRect(0, 0, 1600, 400); return c.toDataURL('image/png'); });
  await E(async (u) => { const b = await (await fetch(u)).blob(); const dt = new DataTransfer(); dt.items.add(new File([b], 'x.png', { type: 'image/png' })); document.getElementById('body').dispatchEvent(new ClipboardEvent('paste', { clipboardData: dt, bubbles: true, cancelable: true })); }, dataUrl);
  await page.waitForTimeout(1500);
  const text2 = await E(() => window.__codex.page(window.__codex.S.cur).text);
  const img = (text2.match(/\{img:([^}]+)\}/) || [])[1];
  ok(!!img && fs.existsSync(`${ROOT}assets/help/shots/zh/${img}.png`), `贴图存成 assets/help/shots/zh/${img}.png`);

  // 5. 保存
  await page.keyboard.press('Control+s');
  await page.waitForTimeout(2500);
  const file = `${ROOT}data/authoring/help_pages/${PROBE}.json`;
  const saved = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : '';
  ok(saved.includes('{b}加粗{/b}') && saved.includes(`{img:${img}}`), '保存写出 JSON（正文和图都在）');
  const st = await E(() => ({ cur: window.__codex.S.cur, errors: window.__codex.S.errors }));
  ok(st.cur === PROBE && !(st.errors || []).length, `保存后打开的是 ${st.cur}，校验没有错`);

  // 6. 删除这一页：JSON、.tres、贴的图一起删
  await page.click('.menubar .menu-btn:has-text("文件")');
  await page.click('.dropdown .item:has-text("删除这一页")');
  await page.click('.dialog .btn.primary');
  await page.waitForTimeout(2000);
  ok(!fs.existsSync(file) && !(await E((p) => p in window.__codex.S.saved, PROBE)), '删除后页面列表和盘上都没了这一页');
  if (img && fs.existsSync(`${ROOT}assets/help/shots/zh/${img}.png`)) {
    ok(false, `删除后贴的图还在：assets/help/shots/zh/${img}.png（已手动删掉）`);
    for (const f of [`${img}.png`, `${img}.png.import`]) fs.rmSync(`${ROOT}assets/help/shots/zh/${f}`, { force: true });
  }

  // 贴的图在后台另起一个 Godot 导入；导入完后台会把没主人的 .import 删掉，等它做完再核对
  await page.waitForFunction(() => !document.getElementById('statusbar').textContent.includes('正在导入'), null, { timeout: 120000 }).catch(() => ok(false, '导入两分钟还没完'));
  await page.waitForTimeout(1500);
  const left = diff(before, snapshot(['data', 'assets/help']));
  ok(left.length === 0, left.length ? `盘上还留着改动：${left.slice(0, 8).join(', ')}` : 'data/ 和 assets/help/ 一个字节都没变');
  ok(logs.length === 0, logs.length ? logs.join('\n') : '页面没有报错');
  await browser.close();
})();
