// 468：道具编辑器网页版的流程测试（Playwright）。先起后台：
//   godot --headless --path <仓库> --script res://tools/editor_app/server.gd -- --port 47800 --token abc
// 再跑：NODE_PATH=$(npm root -g) node tools/editor_app/web_tests/items_flow.js
// 新建武器 → 拖着画形状（默认伤害跟着格数变）→ 增益格（左键画、右键清）→ 改名（悬浮说明跟着变）→ 撤销重做 → 采用推荐 → 保存 → 搜索 → JSON 套用 → 删除（列出谁在用它）。
// 用完探针道具 new_weapon 会删掉，盘上不留东西
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const ROOT = path.resolve(__dirname, '../../..') + '/';
const URL = process.env.EDITOR_URL || 'http://127.0.0.1:47800';
const TOKEN = process.env.EDITOR_TOKEN || 'abc';
(async () => {
  const browser = await chromium.launch({ args: ['--no-proxy-server'] });
  const page = await browser.newPage({ viewport: { width: 1680, height: 1000 } });
  const logs = [];
  page.on('pageerror', (e) => logs.push('pageerror: ' + e.message));
  page.on('console', (m) => { if (m.type() === 'error') logs.push('console: ' + m.text()); });
  const ok = (cond, msg) => { console.log((cond ? 'PASS ' : 'FAIL ') + msg); if (!cond) process.exitCode = 1; };
  await page.goto(`${URL}/items.html?t=${TOKEN}&item=longsword`);
  await page.waitForFunction(() => window.__items && window.__items.S.cur, null, { timeout: 30000 });
  await page.waitForTimeout(800);
  const cellAt = async (x, y) => {
    const g = await page.evaluate(() => { const gr = window.__items.grid(); const r = document.getElementById('grid').getBoundingClientRect(); return { left: r.left, top: r.top, pad: gr.pad, c: gr.cell() }; });
    return [g.left + (x + g.pad + 0.5) * g.c, g.top + (y + g.pad + 0.5) * g.c];
  };
  // 1. 新建武器：马上有一套默认的战斗数据（1 格）
  await page.click('#newWeapon');
  await page.waitForTimeout(900);
  let d = await page.evaluate(() => window.__items.it(window.__items.S.cur));
  ok(d.id === 'new_weapon' && d.tags.includes('weapon'), 'new weapon draft ' + d.id);
  ok(d.combat && d.combat.base_stats && d.combat.base_stats.damage > 0, 'weapon prefilled for 1 cell: ' + JSON.stringify(d.combat && d.combat.base_stats));
  const dmg1 = d.combat.base_stats.damage;
  // 2. 画板换成 1x3，拖着画满三格：伤害跟着格数变
  await page.selectOption('#boardSize', '1x3');
  await page.waitForTimeout(300);
  let [x0, y0] = await cellAt(0, 0); let [x2, y2] = await cellAt(0, 2);
  await page.mouse.move(x0, y0); await page.mouse.down(); await page.mouse.move(x0, (y0 + y2) / 2, { steps: 4 }); await page.mouse.move(x2, y2, { steps: 4 }); await page.mouse.up();
  await page.waitForTimeout(900);
  d = await page.evaluate(() => window.__items.it(window.__items.S.cur));
  ok(JSON.stringify(d.shape) === '["1","1","1"]', 'drag-painted shape ' + JSON.stringify(d.shape));
  ok(d.combat.base_stats.damage > dmg1, `damage follows size: ${dmg1} -> ${d.combat.base_stats.damage}`);
  // 3. 增益格：画在轮廓外 (1,1)；画在轮廓上无效
  await page.keyboard.press('2');
  let [gx, gy] = await cellAt(1, 1); await page.mouse.click(gx, gy);
  let [sx, sy] = await cellAt(0, 1); await page.mouse.click(sx, sy);
  await page.waitForTimeout(300);
  d = await page.evaluate(() => window.__items.it(window.__items.S.cur));
  ok(JSON.stringify(d.adjacency && d.adjacency.grant_cells) === '[[1,1]]', 'grant cell outside only ' + JSON.stringify(d.adjacency));
  // 右键清
  await page.mouse.click(gx, gy, { button: 'right' });
  await page.waitForTimeout(300);
  d = await page.evaluate(() => window.__items.it(window.__items.S.cur));
  ok(!d.adjacency, 'right click clears, empty adjacency dropped');
  await page.mouse.click(gx, gy);
  // 4. 改名字（表单），悬浮说明跟着变
  const nameInput = page.locator('.sec').first().locator('.frow input').first();
  await nameInput.fill('测试长刀');
  await page.waitForTimeout(900);
  const tipText = await page.textContent('#tip');
  ok(tipText.includes('测试长刀'), 'tooltip shows new name');
  ok(tipText.includes('伤害'), 'tooltip has fight section');
  const power = await page.textContent('#power');
  ok(/战斗力/.test(power), 'power panel: ' + power.slice(0, 40));
  // 5. 撤销 / 重做（焦点不在输入框）
  await page.click('.pane-title');
  await page.keyboard.press('Control+z');
  await page.waitForTimeout(300);
  d = await page.evaluate(() => window.__items.it(window.__items.S.cur));
  ok(d.display_name !== '测试长刀', 'undo name -> ' + d.display_name);
  await page.keyboard.press('Control+y');
  await page.waitForTimeout(300);
  d = await page.evaluate(() => window.__items.it(window.__items.S.cur));
  ok(d.display_name === '测试长刀', 'redo name -> ' + d.display_name);
  // 6. 采用推荐
  await page.click('#power button');
  await page.waitForTimeout(700);
  d = await page.evaluate(() => window.__items.it(window.__items.S.cur));
  ok(d.value > 0, 'adopt wrote value ' + d.value + ' rarity ' + d.rarity);
  // 7. 保存
  await page.keyboard.press('Control+s');
  await page.waitForTimeout(1200);
  const file = ROOT + 'data/authoring/items/new_weapon.json';
  ok(fs.existsSync(file), 'saved json exists');
  const saved = JSON.parse(fs.readFileSync(file, 'utf8'));
  ok(saved.display_name === '测试长刀' && saved.description === '' && JSON.stringify(saved.adjacency.grant_cells) === '[[1,1]]', 'saved content ' + JSON.stringify(saved).slice(0, 160));
  ok(fs.existsSync(ROOT + 'data/items/new_weapon.tres'), 'saved tres exists');
  const st = await page.textContent('#statusbar');
  ok(st.includes('已保存') && st.includes('待同步'), 'status: ' + st);
  // 8. 列表里出现、搜得到
  await page.fill('#search', '测试长刀');
  await page.waitForTimeout(200);
  ok((await page.locator('#tree .row').count()) === 1, 'search finds it');
  await page.fill('#search', '');
  // 9. JSON 页签：改了套用
  await page.click('.tabs button:has-text("JSON")');
  const ta = page.locator('.json-box textarea');
  const j = JSON.parse(await ta.inputValue()); j.weight = 7;
  await ta.fill(JSON.stringify(j, null, 2));
  await page.click('.json-box .btn.primary');
  await page.waitForTimeout(500);
  d = await page.evaluate(() => window.__items.it(window.__items.S.cur));
  ok(d.weight === 7, 'json apply');
  await page.click('.tabs button:nth-child(1)');
  // 10. 删除（列出引用 → 删）
  await page.keyboard.press('Control+s');
  await page.waitForTimeout(800);
  await page.click('.toolbar button:has-text("删除")');
  await page.waitForSelector('.dialog');
  const dlg = await page.textContent('.dialog');
  ok(dlg.includes('new_weapon'), 'delete dialog');
  await page.click('.dialog .btn.danger');
  await page.waitForTimeout(800);
  ok(!fs.existsSync(file) && !fs.existsSync(ROOT + 'data/items/new_weapon.tres'), 'deleted files');
  // 11. 删除对话框列出引用：longsword 被别的文件引用
  await page.evaluate(() => window.__items.open('longsword'));
  await page.waitForTimeout(400);
  await page.click('.toolbar button:has-text("删除")');
  await page.waitForSelector('.dialog');
  const refs = await page.locator('.dialog .refs div').count();
  ok(refs > 0, 'longsword refs listed: ' + refs);
  await page.click('.dialog .btn:not(.danger)');
  console.log(logs.join('\n') || 'no page errors');
  await browser.close();
})();
