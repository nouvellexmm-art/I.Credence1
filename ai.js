export async function aiChatJson({ system, user, model }) {
  const key = process.env.AI_API_KEY;
  if (!key) {
    const err = new Error('AI_API_KEY is not set');
    err.code = 'NO_KEY';
    throw err;
  }

  const baseUrl = (process.env.AI_BASE_URL || 'https://api.openai.com/v1').replace(/\/+$/, '');
  const m = model || process.env.AI_DEFAULT_MODEL || 'openai/gpt-4o-mini';

  const res = await fetch(`${baseUrl}/chat/completions`, {
    method: 'POST',
    headers: {
      Authorization: `Bearer ${key}`,
      'Content-Type': 'application/json',
      ...(process.env.AI_HTTP_REFERER ? { 'HTTP-Referer': process.env.AI_HTTP_REFERER } : {}),
      ...(process.env.AI_X_TITLE ? { 'X-Title': process.env.AI_X_TITLE } : {}),
    },
    body: JSON.stringify({
      model: m,
      temperature: 0.4,
      messages: [
        { role: 'system', content: system },
        { role: 'user', content: user },
      ],
    }),
  });

  const text = await res.text();
  if (!res.ok) {
    const e = new Error(text || `AI HTTP ${res.status}`);
    e.status = res.status;
    throw e;
  }

  return JSON.parse(text);
}
