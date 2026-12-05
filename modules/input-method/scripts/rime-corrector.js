#!/usr/bin/env node
/*
 * rime-corrector: 从 fcitx5 的 key_trace 日志里学习"改错"模式。
 *
 * 启发式：
 *   连续退格（间隔 < BURST_GAP）        -> "删除"
 *   删除后 AFTER_WINDOW 内又打字        -> "改成"
 *   删除超过 MAX_DELETE 个字符          -> "重写"，不算改错
 *
 * 输出：~/.local/share/rime-corrector/corrections.jsonl
 */
'use strict';

const fs = require('fs');
const os = require('os');
const path = require('path');

const BASE = path.join(process.env.XDG_DATA_HOME || path.join(os.homedir(), '.local/share'), 'rime-corrector');
const LOG = path.join(BASE, 'keys.log');
const OUT = path.join(BASE, 'corrections.jsonl');

const KEY_RE = /KeyEvent: Key\((\w+) states=\d+\).*Release:(\d) keycode:\s*(\d+) program:\s*(\S+)/;
const TS_RE = /^D(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d+)/;

const BURST_GAP = 0.60;
const AFTER_WINDOW = 1.50;
const MAX_DELETE = 8;

function parseTs(s) {
  // "2026-12-01 11:25:00.100000" -> 秒（JS 只认 3 位小数，先截断）
  const [d, t] = s.split(' ');
  const [hms, frac = '000'] = t.split('.');
  const ms = frac.slice(0, 3).padEnd(3, '0');
  return Date.parse(`${d}T${hms}.${ms}`) / 1000;
}

class AppState {
  constructor(name) {
    this.name = name;
    this.buffer = [];
    this.burstN = 0;
    this.burstTs = 0;
    this.deleted = [];
    this.after = [];
  }

  key(k, ts) {
    const printable = k.length === 1 && /[a-zA-Z0-9\-']/.test(k);

    if (k === 'BackSpace') {
      if (ts - this.burstTs < BURST_GAP && this.burstN > 0) {
        this.burstN += 1;
      } else {
        this.flush();
        this.burstN = 1;
        this.deleted = [];
        this.after = [];
      }
      this.burstTs = ts;
      if (this.buffer.length) this.deleted.push(this.buffer.pop());
      return;
    }

    if (printable) {
      this.buffer.push(k);
      if (this.burstN > 0 && ts - this.burstTs < AFTER_WINDOW) {
        this.after.push(k);
      }
      return;
    }

    if (k === 'space' || k === 'Return' || k === 'KP_Enter') {
      this.flush();
      this.buffer = [];
    }
  }

  flush() {
    if (this.burstN <= 0) return;
    const deleted = this.deleted.slice().reverse().join('');
    const after = this.after.join('');
    if (after && deleted !== after) {
      const rec = {
        ts: new Date(this.burstTs * 1000).toISOString(),
        app: this.name,
        backspaces: this.burstN,
        deleted: deleted,
        typed_after: after,
        kind: this.burstN > MAX_DELETE ? 'rewrite' : 'correction',
      };
      try {
        fs.appendFileSync(OUT, JSON.stringify(rec) + '\n');
      } catch (e) { /* ignore */ }
    }
    this.burstN = 0;
    this.deleted = [];
    this.after = [];
  }
}

const apps = new Map();
function handle(app, k, ts) {
  let st = apps.get(app);
  if (!st) { st = new AppState(app); apps.set(app, st); }
  st.key(k, ts);
}

function sleep(ms) { return new Promise((r) => setTimeout(r, ms)); }

async function main() {
  fs.mkdirSync(BASE, { recursive: true });
  while (!fs.existsSync(LOG)) await sleep(1000);

  let pos = fs.statSync(LOG).size; // 从文件末尾开始（只处理新内容）
  const buf = Buffer.alloc(1 << 16);

  while (true) {
    let fd;
    try { fd = fs.openSync(LOG, 'r'); } catch (e) { await sleep(1000); continue; }
    const n = fs.readSync(fd, buf, 0, buf.length, pos);
    fs.closeSync(fd);
    if (n <= 0) { await sleep(200); continue; }
    pos += n;
    const chunk = buf.toString('utf8', 0, n);
    for (const line of chunk.split('\n')) {
      const m = KEY_RE.exec(line);
      if (!m) continue;
      if (m[2] === '1') continue; // 只处理按下，不处理松开
      const tm = TS_RE.exec(line);
      if (!tm) continue;
      try { handle(m[4], m[1], parseTs(tm[1])); } catch (e) { /* ignore */ }
    }
  }
}

main();
