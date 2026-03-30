import { aiChatJson } from './lib/ai.js';

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ error: 'Method not allowed' });
  }

  try {
    const { model, message, hubContext } = req.body || {};
    if (!message) return res.status(400).json({ error: 'Missing message' });

    const system =
      'You are Credence AI for a classroom shared hub system. ' +
      'Be concise and actionable. If asked to distribute a hub goal, propose an equal distribution and a short justification. ' +
      'Return a plain text response.';

    const user =
      (hubContext ? `Hub context: ${hubContext}\n\n` : '') +
      `User message: ${message}`;

    const data = await aiChatJson({ system, user, model });
    const content = data?.choices?.[0]?.message?.content;
    return res.status(200).json({ text: content || '' });
  } catch (e) {
    return res.status(500).json({ error: e.message || 'AI error' });
  }
}
