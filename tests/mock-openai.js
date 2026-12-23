// Tiny OpenAI-compatible mock endpoint used by tests/smoke.ps1.
// Usage: node tests/mock-openai.js [port]
const http = require('http');
const port = Number(process.argv[2] || 8765);

function json(res, code, value) {
  const body = JSON.stringify(value);
  res.writeHead(code, { 'Content-Type': 'application/json', 'Content-Length': Buffer.byteLength(body) });
  res.end(body);
}

function reply(res, content) {
  json(res, 200, {
    id: 'mock-completion',
    object: 'chat.completion',
    model: 'mock/tiny-chat',
    choices: [{ index: 0, message: { role: 'assistant', content }, finish_reason: 'stop' }],
  });
}

const server = http.createServer((req, res) => {
  let raw = '';
  req.on('data', (chunk) => { raw += chunk; });
  req.on('end', () => {
    if (req.method === 'GET' && req.url === '/v1/models') {
      json(res, 200, { object: 'list', data: [{ id: 'mock/tiny-chat', object: 'model' }] });
      return;
    }
    if (req.method !== 'POST' || req.url !== '/v1/chat/completions') {
      json(res, 404, { error: { message: 'not found' } });
      return;
    }
    let body;
    try { body = JSON.parse(raw); } catch { json(res, 400, { error: { message: 'invalid json' } }); return; }
    const messages = body.messages || [];
    const all = messages.map((m) => m.content || '').join('\n');
    const lastUser = [...messages].reverse().find((m) => m.role === 'user');
    const said = lastUser ? String(lastUser.content || '') : '';

    if (all.includes('choose an AI model') || all.includes('exact id from the list')) {
      reply(res, JSON.stringify({ model: 'mock/tiny-chat', reason: 'only model offered by the mock endpoint' }));
      return;
    }
    if (said.includes('Reply with the single word OK')) {
      reply(res, 'OK');
      return;
    }
    if (said.includes('delete the test file')) {
      reply(res, JSON.stringify({
        action: 'ask', confidence: 0.9, command: 'del /q mock.tmp',
        question: 'Delete mock.tmp? (y/n)', choices: ['y', 'n'], answer: '',
      }));
      return;
    }
    const action = {
      action: 'run', confidence: 0.95, command: 'echo mock-ok',
      question: '', choices: [], answer: '',
    };
    reply(res, JSON.stringify(action));
  });
});

server.listen(port, '127.0.0.1', () => {
  console.log('mock-openai listening on http://127.0.0.1:' + port + '/v1');
});
