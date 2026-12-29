// Tests the helper with made-up Flash answers (no real key, no internet).
// Run: node --test server/test
import test from 'node:test';
import assert from 'node:assert/strict';
import handler, { clean } from '../netlify/functions/meal.mjs';

const good = {
  is_food: true, blurry: false, title: 'Chicken biryani', confidence: 'high', note: '',
  items: [{ name: 'Chicken biryani', portion: '1 plate', count: 1, grams: 350, kcal: 620, protein: 30, carbs: 80, fat: 18 }],
};
const flash = (obj) => ({ ok: true, status: 200, json: async () => ({ candidates: [{ content: { parts: [{ text: typeof obj === 'string' ? obj : JSON.stringify(obj) }] } }] }) });
const post = (body) => new Request('https://x/api/meal', { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });

function mock(...answers) {
  const calls = [];
  globalThis.fetch = async (url, init) => {
    calls.push(JSON.parse(init.body));
    return answers.length > 1 ? answers.shift() : answers[0];
  };
  return calls;
}

test.beforeEach(() => { process.env.GEMINI_API_KEY = 'test'; delete process.env.APP_KEY; });

test('a good answer comes back clean', async () => {
  const calls = mock(flash(good));
  const res = await handler(post({ image: 'aGVsbG8=', mime: 'image/jpeg' }));
  assert.equal(res.status, 200);
  const out = await res.json();
  assert.equal(out.items[0].name, 'Chicken biryani');
  assert.equal(out.items[0].count, 1);
  assert.equal(calls.length, 1);
  assert.equal(calls[0].generationConfig.temperature, 0);
  assert.ok(calls[0].contents[0].parts[0].inline_data);
});

test('a wrong-shaped answer is asked once more', async () => {
  const calls = mock(flash('not json'), flash(good));
  const res = await handler(post({ image: 'aGVsbG8=' }));
  assert.equal(res.status, 200);
  assert.equal(calls.length, 2);
});

test('two bad answers give an error, not a third try', async () => {
  const calls = mock(flash('{"items": "x"}'));
  const res = await handler(post({ image: 'aGVsbG8=' }));
  assert.equal(res.status, 502);
  assert.equal(calls.length, 2);
});

test('busy Google passes on as 429', async () => {
  mock({ ok: false, status: 429, json: async () => ({}) });
  assert.equal((await handler(post({ text: 'two eggs' }))).status, 429);
});

test('no key on the site says not set up', async () => {
  delete process.env.GEMINI_API_KEY;
  assert.equal((await handler(post({ text: 'two eggs' }))).status, 503);
});

test('app key is checked only when set', async () => {
  process.env.APP_KEY = 'abc';
  mock(flash(good));
  assert.equal((await handler(post({ text: 'rice' }))).status, 401);
});

test('blurry and not-food answers', () => {
  assert.equal(clean(JSON.stringify({ is_food: true, blurry: true, title: '', items: [] })).blurry, true);
  assert.equal(clean(JSON.stringify({ is_food: false, blurry: false, title: '', items: [] })).is_food, false);
  // Food with no items is a broken answer.
  assert.equal(clean(JSON.stringify({ is_food: true, blurry: false, title: 'x', items: [] })), null);
});

test('numbers are kept sane', () => {
  const out = clean(JSON.stringify({ ...good, items: [{ name: ' Rice ', grams: -5, kcal: 99999, count: 0, protein: 'x', carbs: 3, fat: 1 }] }));
  assert.deepEqual(out.items[0], { name: 'Rice', portion: '', count: 1, grams: 0, kcal: 5000, protein: 0, carbs: 3, fat: 1 });
});

test('bad requests', async () => {
  assert.equal((await handler(new Request('https://x', { method: 'GET' }))).status, 405);
  assert.equal((await handler(post({}))).status, 400);
});

test('a model Google stopped serving moves to the next Flash model', async () => {
  const urls = [];
  const answers = [{ ok: false, status: 404, json: async () => ({ error: { message: 'not found' } }) }, flash(good)];
  globalThis.fetch = async (url) => { urls.push(url); return answers.shift(); };
  const res = await handler(post({ text: 'two eggs' }));
  assert.equal(res.status, 200);
  assert.equal(urls.length, 2);
  assert.notEqual(urls[0], urls[1]);
});

test('a Google error passes on its reason', async () => {
  mock({ ok: false, status: 400, json: async () => ({ error: { message: 'API key not valid' } }) });
  const res = await handler(post({ text: 'two eggs' }));
  assert.equal(res.status, 502);
  assert.equal((await res.json()).reason, 'API key not valid');
});
