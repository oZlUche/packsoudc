// 468 补充：道具编辑器「合成」页的流程测试（Playwright）。先起后台：
//   godot --headless --path <仓库> --script res://tools/editor_app/server.gd -- --port 47800 --token abc
// 再跑：NODE_PATH=$(npm root -g) node tools/editor_app/web_tests/recipes_flow.js
// 蜂蜡块「用它来拼」：挑搭档和产物（id 跟着产物起）→ 保存（悬浮说明出现「可拼为」）→ 改 id 再存（换文件名）→ 同样两件再配一条（报已经有了）→ 放弃；
// 长剑「铁匠铺打造这件」：新配方、加素材、钱、材质格 → 保存 → 删除；最后删掉拼法。跑完核对 data/ 一个字节都没变
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const ROOT = path.resolve(__dirname, '../../..') + '/';
const URL = process.env.EDITOR_URL || 'http://127.0.0.1:47800';
const TOKEN = process.env.EDITOR_TOKEN || 'abc';

function snapshot(dirs) {
  const out = {};
  const walk = (d) => {
    for (const n of fs.readdirSync(d, { withFileTypes: true })) {
      const p = path.join(d, n.name);
      if (n.isDirectory()) walk(p);
      else out[path.relative(ROOT, p)] = crypto.createHash('sha1').update(fs.readFileSync(p)).digest('hex');
    }
  };
  for (const d of dirs) walk(ROOT + d);
  return out;
}
const diff = (a, b) => [...new Set([...Object.keys(a), ...Object.keys(b)])].filter((k) => a[k] !== b[k]);
const recipeFile = (dir, id) => `${ROOT}data/authoring/${dir}/${id}.json`;

(async () => {
  for (const [dir, id] of [['recipes', 'fuse_big_pumpkin'], ['recipes', 'zz_flow_fuse'], ['smith_recipes', 'smith_longsword_2']]) {
    if (fs.existsSync(recipeFile(dir, id))) { console.log(`FAIL 盘上已经有 ${dir}/${id}，先删掉再跑`); process.exit(1); }
  }
  const before = snapshot(['data']);
  const browser = await chromium.launch({ args: ['--no-proxy-server'] });
  const page = await browser.newPage({ viewport: { width: 1680, height: 1000 } });
  const logs = [];
  page.on('pageerror', (e) => logs.push('pageerror: ' + e.message));
  page.on('console', (m) => { if (m.type() === 'error') logs.push('console: ' + m.text()); });
  const ok = (cond, msg) => { console.log((cond ? 'PASS ' : 'FAIL ') + msg); if (!cond) process.exitCode = 1; };
  const E = (f, a) => page.evaluate(f, a);
  const pickItem = async (q) => { await page.fill('.dialog input.search', q); await page.waitForTimeout(150); await page.keyboard.press('Enter'); await page.waitForTimeout(250); };
  const draft = (key) => E((k) => window.__items.R.drafts[k]?.data, key);
  const newKey = () => E(() => Object.keys(window.__items.R.drafts).filter((k) => k.includes(':new:')).pop());
  const card = (key) => page.locator(`.rcard[data-key="${key}"]`);

  await page.goto(`${URL}/items.html?t=${TOKEN}&item=beeswax`);
  await page.waitForFunction(() => window.__items && window.__items.S.cur, null, { timeout: 30000 });
  await page.waitForTimeout(800);
  await page.click('#props .tabs .rtab');
  await page.waitForTimeout(300);

  // 1. 用它来拼：蜂蜡块 + 大头菜 → 大南瓜
  await page.locator('.rsec').nth(1).locator('.radd').click();
  const k1 = await newKey();
  let d = await draft(k1);
  ok(d && d.inputs[0] === 'beeswax' && d.adjacent === true, `新拼法：这件先填在一边（${JSON.stringify(d)}）`);
  await card(k1).locator('.req .rslot').nth(1).click();
  await pickItem('turnip');
  await card(k1).locator('.req .rslot').nth(2).click();
  await pickItem('big_pumpkin');
  await page.waitForTimeout(700);
  d = await draft(k1);
  ok(d.inputs[1] === 'turnip' && d.output === 'big_pumpkin' && d.id === 'fuse_big_pumpkin', `挑了搭档和产物，id 跟着产物起：${d.id}`);
  ok((await card(k1).locator('.rerrs').textContent()) === '', '校验没问题');
  ok((await page.textContent('#props .tabs .rtab')).includes('●'), '页签上标着有没存的配方');
  ok((await page.textContent('#statusbar')).includes('1 条配方没存'), '状态栏写着 1 条配方没存');

  // 2. Ctrl+S 存：文件写出来，中间的悬浮说明出现「可拼为 … 大南瓜」
  await page.keyboard.press('Control+S');
  await page.waitForTimeout(1500);
  const saved1 = fs.existsSync(recipeFile('recipes', 'fuse_big_pumpkin')) ? JSON.parse(fs.readFileSync(recipeFile('recipes', 'fuse_big_pumpkin'), 'utf8')) : null;
  ok(saved1 && JSON.stringify(saved1) === JSON.stringify({ id: 'fuse_big_pumpkin', inputs: ['beeswax', 'turnip'], output: 'big_pumpkin', adjacent: true }), `存出规范 JSON：${JSON.stringify(saved1)}`);
  ok((await page.textContent('#tip')).includes('大南瓜'), '悬浮说明里出现了新拼法');
  ok(!(await page.textContent('#statusbar')).includes('配方没存'), '存完状态栏不再提配方');

  // 3. 改 id 再存：换文件名
  const k2 = 'fuse:fuse_big_pumpkin';
  await card(k2).locator('.rid').fill('zz_flow_fuse');
  await page.waitForTimeout(500);
  await card(k2).locator('.rsave').click();
  await page.waitForTimeout(1500);
  ok(fs.existsSync(recipeFile('recipes', 'zz_flow_fuse')) && !fs.existsSync(recipeFile('recipes', 'fuse_big_pumpkin')), '改 id 存：新文件在，旧文件没了');

  // 4. 同样两件再配一条：报已经有了；放弃后卡片消失
  await page.locator('.rsec').nth(1).locator('.radd').click();
  const k3 = await newKey();
  await card(k3).locator('.req .rslot').nth(1).click();
  await pickItem('turnip');
  await card(k3).locator('.req .rslot').nth(2).click();
  await pickItem('candied_fruit');
  await page.waitForTimeout(900);
  ok((await card(k3).locator('.rerrs').textContent()).includes('zz_flow_fuse'), '同样两件已经有拼法：卡片上写出是哪条');
  await card(k3).locator('.rdiscard').click();
  await page.waitForTimeout(300);
  ok((await card(k3).count()) === 0, '放弃：新卡片没了');

  // 5. 铁匠铺：长剑再配一条（素材、钱、材质格），存、删
  await E(() => window.__items.open('longsword'));
  await page.waitForTimeout(800);
  ok((await page.locator('.rsec').nth(2).locator('.rcard').count()) >= 1, '长剑页上列出铁匠铺现有的配方');
  await page.locator('.rsec').nth(2).locator('.radd').click();
  const k4 = await newKey();
  d = await draft(k4);
  ok(d.output === 'longsword' && d.group === 'blade' && d.id === 'smith_longsword_2', `新铁匠铺配方：产物是这件、大类猜成刀剑、id ${d.id}`);
  await card(k4).locator('button:has-text("加素材")').click();
  await pickItem('steel_ingot');
  await card(k4).locator('.rrow').filter({ hasText: '钱' }).locator('input').fill('15');
  await card(k4).locator('button:has-text("加一格")').click();
  await page.waitForTimeout(800);
  d = await draft(k4);
  ok(d.inputs.steel_ingot === 1 && d.funds === 15 && d.material_slots.length === 1, `素材、钱、材质格：${JSON.stringify(d)}`);
  await card(k4).locator('.rsave').click();
  await page.waitForTimeout(1500);
  ok(fs.existsSync(recipeFile('smith_recipes', 'smith_longsword_2')), '铁匠铺配方存出来了');
  page.once('dialog', (dl) => dl.accept());
  await card('smith:smith_longsword_2').locator('button:has-text("删除")').click();
  await page.waitForTimeout(300);
  await page.click('.dialog .btn.primary');
  await page.waitForTimeout(1200);
  ok(!fs.existsSync(recipeFile('smith_recipes', 'smith_longsword_2')), '删除铁匠铺配方');

  // 6. 回蜂蜡块删掉拼法：悬浮说明里也没了
  await E(() => window.__items.open('beeswax'));
  await page.waitForTimeout(800);
  await card('fuse:zz_flow_fuse').locator('button:has-text("删除")').click();
  await page.waitForTimeout(300);
  await page.click('.dialog .btn.primary');
  await page.waitForTimeout(1500);
  ok(!fs.existsSync(recipeFile('recipes', 'zz_flow_fuse')), '删除拼法');
  ok(!(await page.textContent('#tip')).includes('大南瓜'), '悬浮说明里的拼法也没了');

  const left = diff(before, snapshot(['data']));
  ok(left.length === 0, left.length ? `盘上还留着改动：${left.slice(0, 8).join(', ')}` : 'data/ 一个字节都没变');
  ok(logs.length === 0, logs.length ? logs.join('\n') : '页面没有报错');
  await browser.close();
})();
