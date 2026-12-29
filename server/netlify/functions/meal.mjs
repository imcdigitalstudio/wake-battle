// Spoonly: turns a meal photo or a short description into foods with
// calories and macros. The AI key stays here on the server, never in the app.

// Flash models to try in order. A model Google no longer serves (404) moves to the next one.
const MODELS = (process.env.GEMINI_MODEL || 'gemini-3.6-flash,gemini-3.8-flash,gemini-3.5-flash-lite')
  .split(',')
  .map((m) => m.trim())
  .filter(Boolean);
// The lowest thinking each model takes: quick and cheap answers.
const thinking = (model) => (model.startsWith('gemini-2.') ? { thinkingBudget: 0 } : { thinkingLevel: model.includes('3.8') ? 'low' : 'minimal' });

const SYSTEM = `You are a careful nutrition estimator for a calorie counting app.
List every separate food or drink you can see (or that the user describes), with a realistic portion.
Rules:
- Estimate grams from plate size, utensils and packaging. Use typical restaurant or home portions when unsure.
- Use USDA FoodData Central style values. kcal must be close to protein*4 + carbs*4 + fat*9.
- Count cooking oil, butter, sauces and dressings you can see as their own items.
- Give the same answer for the same photo: be consistent, do not guess wildly.
- "portion" is how a person would say it, like "1 cup", "2 slices", "1 medium".
- "title" is a short, plain name for the whole meal, like "Chicken rice bowl".
- confidence: "high" when foods and portions are clear, "medium" when portions are hard to judge, "low" when the photo is unclear.
- note: one short helpful sentence for the user, for example what you assumed. No medical advice.
- "count" is how many pieces of that food there are when it comes in pieces (6 chicken pieces, 2 chapatis, 3 eggs, 12 fries is NOT pieces: use 1). Use 1 for things like rice, curry or salad.
- If the photo is too blurry or dark to tell what the food is, set blurry to true, is_food to true if you think it is food, and items to [].
- If there is no food or drink, set is_food to false and items to [].
- Never describe or identify people.`;

const SCHEMA = {
  type: 'object',
  properties: {
    is_food: { type: 'boolean' },
    blurry: { type: 'boolean' },
    title: { type: 'string' },
    confidence: { type: 'string', enum: ['high', 'medium', 'low'] },
    note: { type: 'string' },
    items: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          name: { type: 'string' },
          portion: { type: 'string' },
          count: { type: 'integer' },
          grams: { type: 'number' },
          kcal: { type: 'number' },
          protein: { type: 'number' },
          carbs: { type: 'number' },
          fat: { type: 'number' },
        },
        required: ['name', 'portion', 'grams', 'kcal', 'protein', 'carbs', 'fat'],
      },
    },
  },
  required: ['is_food', 'blurry', 'title', 'confidence', 'note', 'items'],
};

const json = (status, body) =>
  new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json' } });

export default async (req) => {
  if (req.method !== 'POST') return json(405, { error: 'POST only' });
  // An extra lock, only if APP_KEY is set on the site. The real money guard
  // is the monthly spending limit on the Google AI account.
  const appKey = process.env.APP_KEY || '';
  if (appKey && req.headers.get('x-app-key') !== appKey) return json(401, { error: 'bad key' });
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey) return json(503, { error: 'not set up' });

  let body;
  try {
    body = await req.json();
  } catch {
    return json(400, { error: 'bad json' });
  }

  const parts = [];
  if (typeof body.image === 'string' && body.image.length > 0) {
    if (body.image.length > 8_000_000) return json(413, { error: 'photo too big' });
    parts.push({ inline_data: { mime_type: body.mime === 'image/png' ? 'image/png' : 'image/jpeg', data: body.image } });
    parts.push({ text: 'Estimate this meal.' + (body.hint ? ` The user says: ${String(body.hint).slice(0, 300)}` : '') });
  } else if (typeof body.fix === 'string' && body.previous) {
    parts.push({
      text:
        `Earlier estimate: ${JSON.stringify(body.previous).slice(0, 4000)}\n` +
        `The user corrects it: "${body.fix.slice(0, 400)}"\n` +
        'Return the full corrected meal. Keep foods the user did not mention the same.',
    });
  } else if (typeof body.text === 'string' && body.text.trim()) {
    parts.push({ text: `The user ate: "${body.text.slice(0, 600)}". Estimate this meal.` });
  } else {
    return json(400, { error: 'send image, text or fix' });
  }

  const askModel = async (model) => {
    const res = await fetch(`https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`, {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-goog-api-key': apiKey },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: SYSTEM }] },
        contents: [{ role: 'user', parts }],
        generationConfig: {
          temperature: 0,
          responseMimeType: 'application/json',
          responseSchema: SCHEMA,
          thinkingConfig: thinking(model),
        },
      }),
    });
    if (res.status === 429) return { status: 429, body: { error: 'busy' } };
    if (!res.ok) {
      let reason = '';
      try {
        reason = String((await res.json())?.error?.message || '').slice(0, 300);
      } catch {}
      return { status: 502, gone: res.status === 404, body: { error: 'ai error', status: res.status, model, reason } };
    }
    const data = await res.json();
    const text = data?.candidates?.[0]?.content?.parts?.map((p) => p.text || '').join('') || '';
    const out = clean(text);
    return out ? { status: 200, body: out } : { status: 502, body: { error: 'bad ai answer', model } };
  };

  const ask = async () => {
    let r;
    for (const model of MODELS) {
      r = await askModel(model);
      if (!r.gone) return r;
    }
    return r;
  };

  // A wrong-shaped answer gets one more try, then the app is told.
  let r = await ask();
  if (r.status === 502) r = await ask();
  return json(r.status, r.body);
};

/** Checks Flash's answer has the fixed shape and sane numbers. Null if not. */
export function clean(text) {
  let out;
  try {
    out = JSON.parse(text);
  } catch {
    return null;
  }
  if (!out || typeof out !== 'object' || typeof out.is_food !== 'boolean' || !Array.isArray(out.items)) return null;
  const n = (v, max) => Math.max(0, Math.min(max, Number(v) || 0));
  const items = out.items
    .filter((i) => i && typeof i.name === 'string' && i.name.trim())
    .slice(0, 20)
    .map((i) => ({
      name: i.name.trim().slice(0, 60),
      portion: String(i.portion || '').slice(0, 40),
      count: Math.max(1, Math.min(50, Math.round(Number(i.count) || 1))),
      grams: n(i.grams, 3000),
      kcal: n(i.kcal, 5000),
      protein: n(i.protein, 400),
      carbs: n(i.carbs, 800),
      fat: n(i.fat, 400),
    }));
  if (out.is_food && !out.blurry && items.length === 0) return null;
  return {
    is_food: out.is_food,
    blurry: out.blurry === true,
    title: String(out.title || '').slice(0, 80),
    confidence: ['high', 'medium', 'low'].includes(out.confidence) ? out.confidence : 'medium',
    note: String(out.note || '').slice(0, 200),
    items,
  };
}

// Served at /api/meal. Each phone can scan at most 30 times a minute, so a
// runaway loop or a stranger can't burn the monthly AI budget fast.
export const config = {
  path: '/api/meal',
  method: 'POST',
  rateLimit: { windowLimit: 30, windowSize: 60, aggregateBy: ['ip', 'domain'] },
};
