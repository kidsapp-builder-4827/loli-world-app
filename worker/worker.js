// Loli World AI proxy (Cloudflare Worker). The Gemini API key lives ONLY in the secret GEMINI_KEY.
// The app sends {kind, topic, band}; the prompt is built here, so the app cannot inject its own prompt.
const TOPICS = {
  animals: 'الحيوانات', space: 'الفضاء والنجوم', sea: 'البحر والأسماك', dino: 'الديناصورات',
  forest: 'الغابة', friends: 'الصداقة واللطف',
};
const DAILY_PER_DEVICE = 6;
const DAILY_GLOBAL = 1500;
const BAD = ['قتل', 'دم', 'جنس', 'خمر', 'مخدر', 'سلاح', 'رصاص', 'انتحار', 'شيطان', 'عنف', 'كراهية', 'http', 'www', '@'];

function prompt(kind, topic, band) {
  const age = band === 1 ? 'من 3 إلى 5 سنوات، جمل قصيرة جداً وكلمات سهلة' : 'من 6 إلى 8 سنوات، جمل قصيرة وواضحة';
  const base = 'أنت لولي، نحلة لطيفة تحكي للأطفال بالعربية الفصحى المبسطة المشكولة جزئياً. الجمهور: أطفال ' + age +
    '. ممنوع العنف والخوف والسياسة والدين والأخبار والإعلانات والروابط وأسماء الأشخاص الحقيقيين وطلب معلومات شخصية. ' +
    'اكتب نصاً أصلياً إيجابياً ينتهي بدرس لطيف. الموضوع: ' + TOPICS[topic] + '. ';
  if (kind === 'riddle') return base + 'اكتب لغزاً واحداً بسيطاً من سطر أو سطرين ينتهي بكلمة "من أنا؟" أو سؤال مشابه. لا تكتب الجواب أبداً.';
  return base + 'اكتب قصة قصيرة من 5 إلى 7 جمل. بطلها طفل اسمه خالد وصديقته النحلة لولي. لا تستخدم عناوين ولا رموزاً ولا ترقيماً.';
}

function clean(t) {
  if (!t) return null;
  t = t.replace(/[*#_`>\[\]]/g, '').trim();
  if (t.length < 30 || t.length > 900) return null;
  const letters = (t.match(/[\u0600-\u06FF]/g) || []).length;
  if (letters / t.length < 0.6) return null;
  const low = t.toLowerCase();
  if (BAD.some((w) => low.includes(w))) return null;
  return t;
}

const json = (o, s = 200) => new Response(JSON.stringify(o), { status: s, headers: { 'content-type': 'application/json; charset=utf-8' } });

export default {
  async fetch(req, env) {
    if (req.method !== 'POST') return json({ error: 'post only' }, 405);
    let b;
    try { b = await req.json(); } catch { return json({ error: 'bad json' }, 400); }
    const kind = b.kind === 'riddle' ? 'riddle' : b.kind === 'story' ? 'story' : null;
    if (!kind || !TOPICS[b.topic]) return json({ error: 'bad request' }, 400);
    const band = b.band === 1 ? 1 : 2;
    const dev = (req.headers.get('x-device') || '').replace(/[^a-f0-9]/g, '').slice(0, 32);
    if (dev.length < 16) return json({ error: 'no device' }, 400);

    // limits per device and global per day (needs the KV namespace LIMITS)
    const day = new Date().toISOString().slice(0, 10);
    if (env.LIMITS) {
      const kd = 'd:' + day + ':' + dev, kg = 'g:' + day;
      const nd = parseInt((await env.LIMITS.get(kd)) || '0'), ng = parseInt((await env.LIMITS.get(kg)) || '0');
      if (nd >= DAILY_PER_DEVICE || ng >= DAILY_GLOBAL) return json({ error: 'limit' }, 429);
      await env.LIMITS.put(kd, String(nd + 1), { expirationTtl: 172800 });
      await env.LIMITS.put(kg, String(ng + 1), { expirationTtl: 172800 });
    }

    const model = env.MODEL || 'gemini-2.5-flash';
    const cats = ['HARM_CATEGORY_HARASSMENT', 'HARM_CATEGORY_HATE_SPEECH', 'HARM_CATEGORY_SEXUALLY_EXPLICIT', 'HARM_CATEGORY_DANGEROUS_CONTENT'];
    const r = await fetch('https://generativelanguage.googleapis.com/v1beta/models/' + model + ':generateContent', {
      method: 'POST',
      headers: { 'content-type': 'application/json', 'x-goog-api-key': env.GEMINI_KEY },
      body: JSON.stringify({
        contents: [{ role: 'user', parts: [{ text: prompt(kind, b.topic, band) }] }],
        generationConfig: { temperature: 0.9, maxOutputTokens: 600, thinkingConfig: { thinkingBudget: 0 } },
        safetySettings: cats.map((c) => ({ category: c, threshold: 'BLOCK_LOW_AND_ABOVE' })),
      }),
    });
    if (!r.ok) return json({ error: 'upstream' }, 502);
    const j = await r.json();
    const text = clean(j?.candidates?.[0]?.content?.parts?.map((p) => p.text).join(' '));
    if (!text) return json({ error: 'filtered' }, 502);
    return json({ text });
  },
};
