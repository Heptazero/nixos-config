#!/usr/bin/env node
// 会话看板：读取 DSH 各会话的日志，汇总每个会话改了什么，网页实时刷新
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { execFileSync } = require('node:child_process');

const HOME = os.homedir();
const DATA = process.env.XDG_DATA_HOME || path.join(HOME, '.local/share');
const SESS_DIR = path.join(HOME, '.dsh/sessions');
const PORT = Number(process.env.PORT || 8099);
const HOST = process.env.HOST || '127.0.0.1';

const cache = new Map();

function listSessionFiles() {
  const out = [];
  if (!fs.existsSync(SESS_DIR)) return out;
  for (const proj of fs.readdirSync(SESS_DIR)) {
    const projDir = path.join(SESS_DIR, proj);
    let st;
    try { st = fs.statSync(projDir); } catch { continue; }
    if (!st.isDirectory()) continue;
    for (const s of fs.readdirSync(projDir)) {
      const f = path.join(projDir, s, 'session.v4.jsonl.zstd');
      if (fs.existsSync(f)) out.push(f);
    }
  }
  return out;
}

function parseSession(file) {
  const st = fs.statSync(file);
  const hit = cache.get(file);
  if (hit && hit.mtime === st.mtimeMs && hit.size === st.size) return hit.data;

  const raw = execFileSync('zstd', ['-dc', file], { maxBuffer: 128 * 1024 * 1024 }).toString('utf8');
  const meta = { id: path.basename(path.dirname(file)), createdAt: 0, cwd: '' };
  let title = '';
  let last = 0;
  const users = [];
  const actions = [];

  for (const line of raw.split('\n')) {
    if (!line.trim()) continue;
    let o;
    try { o = JSON.parse(line); } catch { continue; }
    const t = o.time || 0;
    if (t > last) last = t;

    if (o.type === 'session') {
      meta.id = o.data?.id || meta.id;
      meta.createdAt = o.data?.createdAt || t;
      meta.cwd = o.data?.cwd || '';
    } else if (o.type === 'session/title') {
      title = o.data?.title || title;
    } else if (o.type === 'user/message') {
      const c = o.data?.content;
      const text = Array.isArray(c) ? c.filter((x) => x.type === 'text').map((x) => x.text).join(' ') : '';
      if (text) users.push({ time: t, text: text.slice(0, 300) });
    } else if (o.type === 'tool/call') {
      const name = o.data?.name;
      let args = {};
      try { args = JSON.parse(o.data?.arguments || '{}'); } catch { /* ignore */ }
      if (name === 'write' || name === 'edit') {
        actions.push({ time: t, kind: 'file', text: args.file_path || '' });
      } else if (name === 'bash') {
        actions.push({ time: t, kind: 'cmd', text: (args.description || args.command || '').slice(0, 140) });
      }
    }
  }

  const data = {
    id: meta.id,
    title: title || (users[0]?.text?.slice(0, 42) ?? meta.id),
    cwd: meta.cwd,
    createdAt: meta.createdAt,
    last,
    users,
    actions,
  };
  cache.set(file, { mtime: st.mtimeMs, size: st.size, data });
  return data;
}

const PAGE = `<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>会话看板</title>
<style>
  :root { color-scheme: dark; }
  body { margin:0; padding:20px; background:#0f1116; color:#cdd3de;
         font:13px/1.6 "JetBrainsMono Nerd Font","Sarasa Gothic SC",monospace; }
  h1 { font-size:16px; margin:0 0 14px; color:#e5e9f0; }
  .sub { color:#6b7387; font-size:12px; margin-bottom:18px; }
  .grid { display:grid; gap:14px; }
  .card { background:#161a22; border:1px solid #262c3a; border-radius:10px; padding:14px; }
  .head { display:flex; align-items:baseline; gap:10px; flex-wrap:wrap; }
  .dot { width:8px; height:8px; border-radius:50%; background:#3a4152; display:inline-block; }
  .dot.live { background:#a3be8c; box-shadow:0 0 8px #a3be8c; }
  .title { font-weight:700; color:#e5e9f0; }
  .meta { color:#6b7387; font-size:11px; margin-left:auto; }
  .ask { margin:10px 0 8px; padding:8px 10px; background:#1d2330; border-left:3px solid #88c0d0; border-radius:4px; color:#d8dee9; white-space:pre-wrap; }
  ul { margin:6px 0 0; padding-left:16px; }
  li { margin:2px 0; color:#9aa3b5; }
  .k-file { color:#ebcb8b; }
  .k-cmd { color:#81a1c1; }
  .t { color:#4c5366; font-size:11px; margin-right:6px; }
</style></head>
<body>
<h1>会话看板 <span class="sub">—— 每个 DSH 会话都改了什么</span></h1>
<div class="sub" id="sub">加载中…</div>
<pre id="notes" style="background:#161a22;border:1px solid #262c3a;border-radius:10px;padding:12px;white-space:pre-wrap;color:#9aa3b5;margin:0 0 14px;font-size:12px"></pre>
<div class="grid" id="grid"></div>
<script>
const esc = s => String(s).replace(/[&<>]/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;'}[c]));
const fmt = t => t ? new Date(t).toLocaleString('zh-CN', {hour12:false}) : '-';
const ago = t => { if(!t) return '-'; const s=Math.floor((Date.now()-t)/1000);
  if (s<60) return s+' 秒前'; if (s<3600) return Math.floor(s/60)+' 分钟前';
  if (s<86400) return Math.floor(s/3600)+' 小时前'; return Math.floor(s/86400)+' 天前'; };

async function tick(){
  try {
    const [r, nr] = await Promise.all([fetch('/api/sessions'), fetch('/api/notes')]);
    const list = await r.json();
    document.getElementById('notes').textContent = await nr.text();
    document.getElementById('sub').textContent =
      '共 ' + list.length + ' 个会话 · 更新于 ' + new Date().toLocaleTimeString('zh-CN',{hour12:false}) + ' · 每 3 秒刷新';
    document.getElementById('grid').innerHTML = list.map(s => {
      const live = s.last && (Date.now() - s.last) < 90000;
      const acts = s.actions.slice(-8).reverse().map(a =>
        '<li><span class="t">' + new Date(a.time).toLocaleTimeString('zh-CN',{hour12:false}) + '</span>' +
        '<span class="k-' + a.kind + '">' + (a.kind==='file'?'改文件 ':'命令 ') + esc(a.text) + '</span></li>').join('');
      return '<div class="card"><div class="head"><span class="dot ' + (live?'live':'') + '"></span>' +
        '<span class="title">' + esc(s.title) + '</span>' +
        '<span class="meta">' + ago(s.last) + ' · ' + esc(s.id.slice(0,22)) + '…</span></div>' +
        '<div class="ask">' + esc(s.users[0]?.text || '(无用户消息)').slice(0,180) + '</div>' +
        '<ul>' + (acts || '<li>（还没有文件/命令操作）</li>') + '</ul></div>';
    }).join('');
  } catch(e) {
    document.getElementById('sub').textContent = '读取失败：' + e;
  }
}
tick(); setInterval(tick, 3000);
</script></body></html>`;

const server = http.createServer((req, res) => {
  try {
    if (req.url.startsWith('/api/notes')) {
      const f = path.join(DATA, 'session-board/notes.md');
      const text = fs.existsSync(f) ? fs.readFileSync(f, 'utf8') : '（还没有共享记录）';
      res.writeHead(200, { 'content-type': 'text/plain; charset=utf-8', 'cache-control': 'no-store' });
      res.end(text);
      return;
    }
    if (req.url.startsWith('/api/sessions')) {
      const list = listSessionFiles().map(parseSession).sort((a, b) => b.last - a.last);
      res.writeHead(200, { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' });
      res.end(JSON.stringify(list));
      return;
    }
    res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' });
    res.end(PAGE);
  } catch (e) {
    res.writeHead(500, { 'content-type': 'text/plain; charset=utf-8' });
    res.end('error: ' + e.message);
  }
});

server.listen(PORT, HOST, () => {
  console.log(`会话看板已启动: http://${HOST}:${PORT}`);
});
