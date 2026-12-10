// 468：事件编辑器网页版的流程测试（Playwright）。先起后台：
//   godot --headless --path <仓库> --script res://tools/editor_app/server.gd -- --port 47800 --token abc
// 再跑：NODE_PATH=$(npm root -g) node tools/editor_app/web_tests/events_flow.js
// 新建事件 → 书上打字加粗 → 改选项字、加选项 → 给选项加「给道具」后果 → 配图 → 保存 → 挂到节点规则再摘下 → 删除。
// 用完探针事件 new_event 连同配图一起删掉；最后核对 data/ 和 assets/events/ 一个字节都没变
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const ROOT = path.resolve(__dirname, '../../..') + '/';
const URL = process.env.EDITOR_URL || 'http://127.0.0.1:47800';
const TOKEN = process.env.EDITOR_TOKEN || 'abc';
const PROBE = 'new_event';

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
  if (fs.existsSync(`${ROOT}data/authoring/events/${PROBE}.json`)) { console.log(`FAIL 盘上已经有 ${PROBE}，先删掉再跑`); process.exit(1); }
  const before = snapshot(['data', 'assets/events']);
  const browser = await chromium.launch({ args: ['--no-proxy-server'] });
  const page = await browser.newPage({ viewport: { width: 1600, height: 1000 } });
  const logs = [];
  page.on('pageerror', (e) => logs.push('pageerror: ' + e.message));
  page.on('console', (m) => { if (m.type() === 'error') logs.push('console: ' + m.text()); });
  const ok = (cond, msg) => { console.log((cond ? 'PASS ' : 'FAIL ') + msg); if (!cond) process.exitCode = 1; };
  const E = (f, a) => page.evaluate(f, a);
  await page.goto(`${URL}/events.html?t=${TOKEN}&event=event_stranger`);
  await page.waitForFunction(() => window.__events && window.__events.S.cur, null, { timeout: 30000 });
  await page.waitForTimeout(1200);

  // 1. 新建事件，书上打标题和正文，中间一段加粗
  await page.click('#newEvent');
  await page.keyboard.type('测试事件');
  await page.click('#body');
  await page.keyboard.type('你看见一块');
  await page.click('button[title^="加粗"]');
  await page.keyboard.type('石头');
  await page.click('button[title^="加粗"]');
  await page.keyboard.type('。');
  const id = await E(() => window.__events.ev(window.__events.S.cur).id);
  ok(id === PROBE, `新建事件的 id 是 ${PROBE}（${id}）`);
  const text = await E(() => window.__events.ev(window.__events.S.cur).text);
  ok(/\{b\}石头\{\/b\}/.test(text), `正文存成游戏记号：${text}`);

  // 2. 改第一个选项的字，再加一个选项
  await page.fill('.opt[data-i="0"] .key input', '走开');
  await page.click('.opt-add');
  await page.keyboard.press('Control+A');
  await page.keyboard.type('捡起来');
  const labels = await E(() => window.__events.ev(window.__events.S.cur).options.map((o) => o.label));
  ok(JSON.stringify(labels) === JSON.stringify(['走开', '捡起来']), `两个选项：${labels.join(' / ')}`);

  // 3. 第二个选项加「给道具」后果，填 knife（表单是后台从游戏的类里反射出来的）
  await E(() => window.__events.selectOption(1));
  await page.waitForTimeout(300);
  await page.click('.objs[data-field="outcomes"] > .btn.add');
  await page.fill('.dialog input.search', 'give_item');
  await page.waitForTimeout(200);
  await page.keyboard.press('Enter');
  await page.waitForTimeout(300);
  await page.fill('.objs[data-field="outcomes"] .key-input input', 'knife');
  await page.waitForTimeout(900);
  const outs = await E(() => window.__events.norm(window.__events.ev(window.__events.S.cur)).options[1].outcomes);
  ok(JSON.stringify(outs).includes('knife'), `第二个选项的后果：${JSON.stringify(outs)}`);
  const notes = await E(() => [...document.querySelectorAll('.opt .notes')].map((n) => n.textContent));
  ok(notes.length === 2 && notes[1] !== '', `选项底下的说明：${notes[1]}`);

  // 4. 配图（走页面的「配图」按钮和文件框）
  const chooser = page.waitForEvent('filechooser');
  await page.click('.toolbar button[title^="配图"]');
  await (await chooser).setFiles(ROOT + 'assets/events/event_jimie_god.png');
  await page.waitForTimeout(1500);
  const img = await E(() => window.__events.ev(window.__events.S.cur).image);
  ok(img === `res://assets/events/${PROBE}.png` && fs.existsSync(`${ROOT}assets/events/${PROBE}.png`), `配图存成 ${img}`);

  // 5. 保存
  await page.keyboard.press('Control+S');
  await page.waitForTimeout(1500);
  const file = `${ROOT}data/authoring/events/${PROBE}.json`;
  const saved = fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : '';
  ok(saved.includes('捡起来') && saved.includes('knife') && saved.includes(`${PROBE}.png`), '保存写出 JSON（选项、后果、配图都在）');
  const status = await E(() => document.getElementById('statusbar').textContent);
  ok(status.includes('已保存') && await E((p) => window.__events.S.cur === p, PROBE), `保存后状态栏：${status.slice(0, 40)}`);

  // 6. 挂到 standard · event 权重 2，再摘下：节点规则文件回到原样
  const rulesBefore = snapshot(['data/authoring/node_rules']);
  await page.click('.tabs button:first-child');
  await page.fill('.attach input', '2');
  await page.click('button:has-text("挂上 / 改权重")');
  await page.waitForTimeout(1200);
  const placed = await E(() => document.getElementById('placement').textContent);
  ok(/2/.test(placed) && placed.includes('standard'), `挂上：${placed}`);
  await page.click('button:has-text("摘下")');
  await page.waitForTimeout(1200);
  const rules = diff(rulesBefore, snapshot(['data/authoring/node_rules']));
  ok(rules.length === 0, rules.length ? `摘下后节点规则还有改动：${rules.join(', ')}` : '摘下后节点规则文件逐字节回到原样');

  // 7. 删除事件：JSON、.tres、配图一起删
  await page.click('.menubar .menu-btn:has-text("文件")');
  await page.click('.dropdown .item:has-text("删除这个事件")');
  await page.waitForTimeout(300);
  await page.click('.dialog .btn.primary');
  await page.waitForTimeout(1500);
  ok(!fs.existsSync(file) && !fs.existsSync(`${ROOT}assets/events/${PROBE}.png`), '删除后 JSON 和配图都没了');
  ok(await E((p) => window.__events.S.cur !== p, PROBE), '删除后打开了别的事件');

  // 贴的图在后台另起一个 Godot 导入；导入完后台会把没主人的 .import 删掉，等它做完再核对
  await page.waitForFunction(() => !document.getElementById('statusbar').textContent.includes('正在导入'), null, { timeout: 120000 }).catch(() => ok(false, '导入两分钟还没完'));
  await page.waitForTimeout(1500);
  const left = diff(before, snapshot(['data', 'assets/events']));
  ok(left.length === 0, left.length ? `盘上还留着改动：${left.slice(0, 8).join(', ')}` : 'data/ 和 assets/events/ 一个字节都没变');
  ok(logs.length === 0, logs.length ? logs.join('\n') : '页面没有报错');
  await browser.close();
})();
