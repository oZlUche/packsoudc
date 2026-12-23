// P04（Codex 复验）：新字段经现有道具编辑器「打开 → 改无关字段 → 保存」后仍完整。
// 先起后台：godot --headless --path <仓库> --script res://tools/editor_app/server.gd -- --port 47800 --token abc
// 再跑：NODE_PATH=$(npm root -g) node tools/editor_app/web_tests/p04_fields_roundtrip.js <仓库绝对路径>
// 跑完 git checkout -- data/ 放回（会改 lone_king_pack 的名字）。
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const URL = process.env.EDITOR_URL || 'http://127.0.0.1:47800';
const TOKEN = process.env.EDITOR_TOKEN || 'abc';
const ROOT = process.argv[2] || process.cwd();
const FILE = path.join(ROOT, 'data/authoring/items/lone_king_pack.json');
let fails = 0;
const ok = (cond, msg) => { console.log((cond ? 'ok   ' : 'FAIL ') + msg); if (!cond) fails++; };
(async () => {
  const before = JSON.parse(fs.readFileSync(FILE, 'utf8'));
  ok(before.bag_solo && before.bag_solo.block === 1, 'on disk before: ' + JSON.stringify(before.bag_solo));
  const browser = await chromium.launch({ args: ['--no-proxy-server'] });
  const page = await browser.newPage({ viewport: { width: 1600, height: 1000 } });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  await page.goto(`${URL}/items.html?t=${TOKEN}`);
  await page.waitForFunction(() => window.__items && window.__items.S.cur, null, { timeout: 30000 });
  await page.evaluate(() => window.__items.open('lone_king_pack'));
  await page.waitForTimeout(900);
  const props = await page.textContent('#props').catch(() => '') || await page.textContent('body');
  ok(props.includes('独占时每个空格的加成'), 'bag_solo shown in the form (包 section)');
  const nameInput = page.locator('.sec').first().locator('.frow input').first();
  await nameInput.fill('孤王行囊（往返）');
  await page.waitForTimeout(600);
  const d = await page.evaluate(() => window.__items.it('lone_king_pack'));
  ok(JSON.stringify(d.bag_solo) === JSON.stringify(before.bag_solo), 'draft keeps bag_solo: ' + JSON.stringify(d.bag_solo));
  const saved = await page.evaluate(() => window.__items.save('lone_king_pack', true));
  ok(saved === true, 'saved through the page');
  const after = JSON.parse(fs.readFileSync(FILE, 'utf8'));
  ok(after.display_name === '孤王行囊（往返）', 'unrelated field changed: ' + after.display_name);
  ok(JSON.stringify(after.bag_solo) === JSON.stringify(before.bag_solo), 'bag_solo intact on disk: ' + JSON.stringify(after.bag_solo));
  ok((after.description || '') === '', 'description still empty');
  ok(errors.length === 0, 'no page errors ' + errors.join(' | '));
  await browser.close();
  process.exitCode = fails ? 1 : 0;
})();
