// Touch-only Android browser journey. Use the isolated server from docs/TESTING.md.
import assert from 'node:assert/strict';
import { mkdir, writeFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { resolve } from 'node:path';
import { assertQaUrl, chromiumLaunchOptions, createQaPage, observeMainScript,
  waitForSemantics, waitForUiSettled } from './browser_support.mjs';

const args = process.argv.slice(2);
const value = flag => args.includes(flag) ? args[args.indexOf(flag) + 1] : undefined;
const url = assertQaUrl(value('--url'));
const expected = value('--expected-hash')?.toLowerCase();
assert.match(expected ?? '', /^[a-f0-9]{64}$/, 'Supply --expected-hash for the isolated main.dart.js.');
const out = resolve(value('--out') ?? `.local/reports/mobile-${Date.now()}`);
await mkdir(out, { recursive: true });
const { chromium, devices } = createRequire(resolve('upstream/tool/offline_test/package.json'))('playwright');
const browser = await chromium.launch(chromiumLaunchOptions());
const report = { url, expected, fixture: 'upstream/test/saves/felix_1_0.json',
  userAgent: devices['Pixel 7'].userAgent, deviceScaleFactor: 3,
  scenarios: [], pageErrors: [], consoleErrors: [], failedRequests: [] };
console.log(out);

// Locator.tap() may scroll an accessibility element into view independently
// of the painted Flutter canvas. Only aim where a finger can actually land.
function measureButton(node) {
  const box = node.getBoundingClientRect();
  const x = Math.round(box.left + box.width / 2), y = Math.round(box.top + box.height / 2);
  const hit = node.getRootNode().elementFromPoint(x, y);
  const tolerance = 2; // CSS rounding at fractional layout boundaries
  return {
    x, y, box: box.toJSON(), hit: hit?.id || hit?.tagName,
    inView: box.width > 0 && box.height > 0 && box.left >= -tolerance && box.top >= -tolerance
      && box.right <= innerWidth + tolerance && box.bottom <= innerHeight + tolerance,
    ownsCenter: !!hit && node.contains(hit),
  };
}

async function swipeUp(session, page, { width, height }) {
  const dispatch = (type, touchPoints) => session.send('Input.dispatchTouchEvent', { type, touchPoints });
  const finger = t => [{ x: Math.round(width / 2), y: Math.round(height * (.27 + .55 * (1 - t) ** 2)) }];
  await dispatch('touchStart', finger(0));
  for (let i = 1; i <= 14; ++i) {
    await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => resolve())));
    await dispatch('touchMove', finger(i / 14));
  }
  await dispatch('touchEnd', []);
  await waitForUiSettled(page);
}

async function review(viewport) {
  const name = `${viewport.width}x${viewport.height}`;
  const run = { name, taps: [], swipes: [], screenshots: [], status: 'running' };
  report.scenarios.push(run);
  let step = 'title';
  const { context, page } = await createQaPage(browser, {
    report, errorContext: () => ({ name, step }), timeout: 10000,
    device: { viewport, userAgent: report.userAgent, deviceScaleFactor: report.deviceScaleFactor,
      isMobile: true, hasTouch: true },
  });
  const verifyLoaded = observeMainScript(page, run);
  const session = await context.newCDPSession(page);
  const pending = new Set();
  context.on('request', request => pending.add(request));
  for (const event of ['requestfinished', 'requestfailed']) context.on(event, request => pending.delete(request));
  const button = pattern => page.getByRole('button', { name: pattern }).first();
  async function aim(pattern, scroll = false) {
    step = String(pattern);
    const target = page.getByRole('button', { name: pattern, disabled: false }).first();
    await target.waitFor();
    await waitForUiSettled(page);
    let point = await target.evaluate(measureButton);
    for (let i = 0; scroll && i < 3 && point.box.bottom > viewport.height + 2; ++i) {
      run.swipes.push(step);
      await swipeUp(session, page, viewport);
      point = await target.evaluate(measureButton);
    }
    assert.ok(point.inView && point.ownsCenter, `Unreachable ${step}: ${JSON.stringify(point)}`);
    return point;
  }
  async function tap(pattern, scroll = false) {
    const { x, y, box } = await aim(pattern, scroll);
    await page.touchscreen.tap(x, y);
    run.taps.push({ step, x, y, box });
    await waitForUiSettled(page);
  }
  async function capture(label) {
    const file = `${name}-${label}.png`;
    await page.screenshot({ path: resolve(out, file), scale: 'css' });
    run.screenshots.push(file);
  }
  try {
    await page.goto(url, { waitUntil: 'domcontentloaded' });
    await waitForSemantics(page, /Start a New Game/);
    await verifyLoaded(expected);
    await waitForUiSettled(page);
    await capture('title');
    const actual = await page.evaluate(() => ({ width: innerWidth, height: innerHeight }));
    assert.deepEqual(actual, viewport, 'Game must use the phone CSS viewport.');
    const loadTap = pattern => tap(pattern, viewport.width > viewport.height);
    const [picker] = await Promise.all([page.waitForEvent('filechooser'), loadTap(/^Import a Save/)]);
    await picker.setFiles(resolve(report.fixture));
    await waitForSemantics(page, /Save imported/);
    await loadTap(/^(?:Enter\s+)?Continue\b/i);
    await loadTap(/^Load & Manage Saves/);
    await loadTap(/^A(?:\s|$)/);
    await loadTap(/^L Load Game/);
    await waitForSemantics(page, /Save & exit/);
    await waitForUiSettled(page);
    await capture('hq');
    await tap(/^Daily plan/);
    await capture('plan');
    await tap(/^Close daily plan/);
    await tap(/^Equipment/);
    await capture('equipment');
    await tap(/Back|Return/);
    await waitForSemantics(page, /Daily plan/);
    await tap(/^Orders(?:$|\s)/);
    await tap(/^Business(?:$|\s)/);
    await capture('tasks');
    await tap(/^Map/);
    await capture('map');
    await tap(/^Tasks/);
    await tap(/^Prepare Solicit Donations/);
    run.confirm = await aim(/^Confirm order$/);
    await capture('draft');
    await tap(/^Cancel prepared order$/);
    await button(/^Confirm order$/).waitFor({ state: 'hidden' });
    await tap(/^Return to planning; keep assigned orders$/);
    await waitForSemantics(page, /Save & exit/);
    await button(/^Prepare Solicit Donations/).waitFor({ state: 'hidden' });
    await capture('returned');
    run.status = 'passed';
  } catch (error) {
    run.status = 'failed';
    run.failure = { step, error: String(error), pending: [...pending].map(request => ({
      url: request.url(), worker: request.serviceWorker()?.url(),
    })) };
    await capture('failure').catch(() => {});
    run.failure.buttons = await buttonList(page).catch(() => []);
  } finally {
    console.log(name, run.status, run.failure?.error ?? '');
    await context.close();
  }
}

async function buttonList(page) {
  return page.getByRole('button').evaluateAll(nodes => nodes.map(node => ({
    label: node.getAttribute('aria-label') ?? node.innerText, rect: node.getBoundingClientRect().toJSON(),
  })));
}

try {
  for (const viewport of [{ width: 384, height: 750 }, { width: 824, height: 360 }]) await review(viewport);
  assert.ok(report.scenarios.every(run => run.status === 'passed'), 'Check mobile report and failure captures.');
  assert.deepEqual(report.pageErrors, []);
  assert.deepEqual(report.consoleErrors, []);
  assert.deepEqual(report.failedRequests, []);
} finally {
  await browser.close();
  await writeFile(resolve(out, 'report.json'), JSON.stringify(report, null, 2));
}
