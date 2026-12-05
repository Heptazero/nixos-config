#!/usr/bin/env node
// 文件看板 v2：三栏（父/当前/预览）+ 悬浮备注 + 预置白话说明 + 配置类高亮
const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { execFile } = require('node:child_process');

const HOME = os.homedir();
const PORT = Number(process.env.PORT || 8098);
const HOST = process.env.HOST || '127.0.0.1';
const DB = path.join(HOME, '.local/share/fileboard/meta.json');

fs.mkdirSync(path.dirname(DB), { recursive: true });
let meta = {};
try { meta = JSON.parse(fs.readFileSync(DB, 'utf8')); } catch { meta = {}; }
let dirty = false;
setInterval(() => { if (dirty) { try { fs.writeFileSync(DB, JSON.stringify(meta)); } catch {} dirty = false; } }, 1500);

const PROTECTED = ['/nix/store', '/nix/var', '/etc', '/usr', '/bin', '/sbin', '/lib', '/lib64', '/boot', '/run', '/var/lib', '/proc', '/sys', '/dev'];
const isProtected = (p) => PROTECTED.some((x) => p === x || p.startsWith(x + '/'));

const CFG_EXT = new Set(['nix', 'kdl', 'conf', 'cfg', 'json', 'toml', 'yaml', 'yml', 'ini', 'sh', 'bash', 'fish', 'zsh', 'service', 'desktop', 'xml', 'env', 'lock']);
const isCfg = (name) => name.startsWith('.') || CFG_EXT.has((name.split('.').pop() || '').toLowerCase());

// 预置白话说明：第一次见到这个路径就显示，帮你理解它是干嘛的
const HINTS = {
  '/': '整个系统的根，所有东西都挂在这下面',
  '/etc': '系统配置目录。改这里的文件 = 改整台机器',
  '/etc/nixos': '旧的系统配置目录（已不是权威来源，改它不会生效；以 ~/nixos-config 为准）',
  '/etc/nixos/configuration.nix': '旧的主配置快照（迁移前），现在系统由 ~/nixos-config 构建',
  '/etc/nixos/hardware-configuration.nix': '硬件信息（磁盘、内核模块），安装时自动生成，一般别手改',
  '/nix': 'Nix 的仓库区',
  '/nix/store': '所有软件的只读仓库。看起来乱，但不能手删，删了系统会坏',
  '/home': '所有用户的家目录',
  '/home/heptazero': '你的家目录。个人文件、软件配置都在这里',
  '/home/heptazero/.config': '软件配置的家：niri、waybar、fish、输入法都在里面',
  '/home/heptazero/.config/niri': '★ niri 窗口管理器的配置目录',
  '/home/heptazero/.config/niri/config.kdl': '★ niri 主配置：快捷键、窗口布局、动画都在这',
  '/home/heptazero/.config/waybar': '顶栏的布局和配色',
  '/home/heptazero/.config/fish': 'fish shell 的配置',
  '/home/heptazero/.config/fcitx5': '输入法（fcitx5）的配置',
  '/home/heptazero/.local': '用户级程序和数据（不进系统的那些）',
  '/home/heptazero/.local/bin': '自己放的小脚本：看板、截图等',
  '/home/heptazero/.dsh': 'AI 助手的数据目录，会话记录在 sessions/ 里',
  '/home/heptazero/.dsh/sessions': '每个会话的完整日志（看板就是读这里）',
  '/home/heptazero/.cache': '缓存，删了不影响使用，只会重新生成',
  '/home/heptazero/Desktop': '桌面（已清空，临时文件别长期放这）',
  '/home/heptazero/notes': '★ 你的 Obsidian 库：笔记、项目、资料全在里头',
  '/home/heptazero/notes/99_assets': '库里的附件区（图片、PDF 等二进制都放这）',
  '/home/heptazero/notes/99_assets/attachments': '★ 截图自动存这里，文件名是内容哈希，笔记里用 ![[<id>.png]] 引用',
  '/home/heptazero/archive': '完结不常用的整块东西（含旧报告）',
  '/home/heptazero/nixos-config/modules/terminal/docs/终端手册.md': '★ 终端手册正文（Win+Shift+M 打开的就是它）',
  '/home/heptazero/Pictures': '图片（旧的 GNOME/niri 截图在 Screenshots/；新截图直接进库的附件区）',
  '/home/heptazero/mihomo-geo': '代理用的地理位置数据库（mihomo 分流用，13MB 数据）',
  '/home/heptazero/proxy.yaml': '代理配置（系统真正用的是 /etc/nixos/proxy.yaml，这份是副本）',
  '/home/heptazero/proxy.yaml.new': '代理配置新版本（setup-proxy.sh 用）',
  '/boot': '启动分区，放内核和引导器',
  '/run': '运行时状态，重启就没了',
  '/var': '经常变的数据：日志、数据库、缓存',
  '/tmp': '临时文件，重启会清空',
  '/usr': '传统 Linux 的程序目录（NixOS 上基本是空的）',
  '/home/heptazero/nixos-config': '★ 你的 NixOS 配置仓库（git 管理，系统权威配置都在这）',
  '/home/heptazero/nixos-config/default.nix': '组合层：只做 import，不放业务逻辑',
  '/home/heptazero/nixos-config/apply.sh': '把模块里的 config/ 和 scripts/ 软链到 $HOME',
  '/home/heptazero/nixos-config/AGENTS.md': '给所有 AI 会话的架构规则（自动加载）',
  '/home/heptazero/nixos-config/hosts': '设备目录：每台设备一个子目录',
  '/home/heptazero/nixos-config/hosts/laptop': '笔记本这台设备的配置 + 硬件',
  '/home/heptazero/nixos-config/modules': '能力模块：一个功能一个目录',
  '/home/heptazero/nixos-config/modules/core': '系统底座：boot / nix / 用户 / locale / swap',
  '/home/heptazero/nixos-config/modules/network': '网络 + 代理（NetworkManager / mihomo）',
  '/home/heptazero/nixos-config/modules/audio': '声音（pipewire / 音量 / 媒体键）',
  '/home/heptazero/nixos-config/modules/input-method': '中文输入法（fcitx5 + rime）',
  '/home/heptazero/nixos-config/modules/storage': '文件共享（samba）',
  '/home/heptazero/nixos-config/modules/security': 'SSH 远程访问',
  '/home/heptazero/nixos-config/modules/desktop': '图形环境：niri + 顶栏 + 启动器 + GNOME 备用',
  '/home/heptazero/nixos-config/modules/terminal': '终端 / shell / 字体 / 终端工具',
  '/home/heptazero/nixos-config/modules/browser': 'Zen 浏览器',
  '/home/heptazero/nixos-config/modules/translate': '浏览器 + 划词/命令行翻译',
  '/home/heptazero/nixos-config/modules/screenshot': '截图（grim/slurp + Print 键）',
  '/home/heptazero/nixos-config/modules/transfer': '局域网传输（LocalSend）',
  '/home/heptazero/nixos-config/modules/boards': '自建看板服务（8098 文件 / 8099 会话）',
  '/home/heptazero/nixos-config/shared': '跨模块复用的公共代码（只在真复用时放）',
};

const TYPE_HINT = {
  nix: 'Nix 配置 / 表达式文件', kdl: 'KDL 配置文件（niri、waybar 用）', json: 'JSON 配置 / 数据',
  jsonc: 'JSON 配置（带注释）', toml: 'TOML 配置文件', yaml: 'YAML 配置文件', yml: 'YAML 配置文件',
  conf: '配置文件', cfg: '配置文件', ini: 'INI 配置文件', env: '环境变量文件',
  sh: 'Shell 脚本', bash: 'Shell 脚本', fish: 'Fish 脚本', zsh: 'Shell 脚本',
  md: 'Markdown 文档', txt: '纯文本文件', log: '日志文件',
  png: '图片', jpg: '图片', jpeg: '图片', webp: '图片', gif: '动图', svg: '矢量图', ico: '图标',
  pdf: 'PDF 文档', mp4: '视频', mkv: '视频', webm: '视频', mp3: '音频', flac: '音频', wav: '音频',
  zip: '压缩包', tar: '压缩包', gz: '压缩包', xz: '压缩包', zst: '压缩包', '7z': '压缩包',
  service: 'systemd 服务定义', desktop: '桌面启动项', lock: '锁定文件（记录依赖版本）',
  db: '数据库文件', sqlite: '数据库文件', sock: '套接字（进程通信）',
};
function defaultHint(name, isDir, isLink) {
  if (isLink) return '符号链接：指向别处的快捷方式';
  if (isDir) return '文件夹';
  if (name.startsWith('.')) return '隐藏文件（多半是某个软件的配置）';
  const ext = (name.split('.').pop() || '').toLowerCase();
  return TYPE_HINT[ext] || '普通文件';
}

const DOT_HINT = {
  '.bash_history': 'bash 的历史命令记录', '.bashrc': 'bash 启动配置', '.profile': '登录时的环境配置',
  '.ssh': 'SSH 密钥和连接配置（敏感）', '.gnupg': 'GPG 密钥目录（敏感）', '.cache': '缓存目录（删了会重新生成）',
  '.config': '软件配置目录', '.local': '用户级程序和数据', '.dsh': 'AI 助手的数据目录',
  '.nix-profile': '当前用户的软件环境（软链接）', '.gitconfig': 'git 全局配置',
  Desktop: '桌面', Documents: '文档', Downloads: '下载', Pictures: '图片', Music: '音乐', Videos: '视频', Public: '共享目录', Templates: '模板',
};
const MIME = {
  png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', webp: 'image/webp', gif: 'image/gif',
  svg: 'image/svg+xml', bmp: 'image/bmp', ico: 'image/x-icon', avif: 'image/avif',
  pdf: 'application/pdf', mp4: 'video/mp4', webm: 'video/webm', mkv: 'video/x-matroska', mov: 'video/quicktime',
  mp3: 'audio/mpeg', flac: 'audio/flac', wav: 'audio/wav', ogg: 'audio/ogg', m4a: 'audio/mp4', opus: 'audio/ogg',
  txt: 'text/plain; charset=utf-8', md: 'text/plain; charset=utf-8', log: 'text/plain; charset=utf-8',
};
const KIND = {
  image: ['png', 'jpg', 'jpeg', 'webp', 'gif', 'svg', 'bmp', 'ico', 'avif'],
  pdf: ['pdf'],
  audio: ['mp3', 'flac', 'wav', 'ogg', 'm4a', 'opus'],
  video: ['mp4', 'webm', 'mkv', 'mov'],
};
const extOf = (n) => (n.split('.').pop() || '').toLowerCase();
function kindOf(ext) { for (const k of Object.keys(KIND)) if (KIND[k].includes(ext)) return k; return null; }

const sizeCache = new Map();
function dirSize(p, depth, budget) {
  if (depth > 5 || budget.n > 30000) return 0;
  let total = 0, ents;
  try { ents = fs.readdirSync(p, { withFileTypes: true }); } catch { return 0; }
  for (const e of ents) {
    budget.n++;
    const full = path.join(p, e.name);
    try {
      if (e.isSymbolicLink()) continue;
      if (e.isDirectory()) total += dirSize(full, depth + 1, budget);
      else total += fs.lstatSync(full).blocks * 512;
    } catch {}
  }
  return total;
}
function cachedDirSize(p) {
  const hit = sizeCache.get(p);
  if (hit && Date.now() - hit.t < 30000) return hit.size;
  const size = dirSize(p, 0, { n: 0 });
  sizeCache.set(p, { t: Date.now(), size });
  return size;
}

function perms(mode) {
  const s = ['r', 'w', 'x']; let out = '';
  for (let i = 8; i >= 0; i--) out += (mode >> i) & 1 ? s[(8 - i) % 3] : '-';
  return out;
}

function listDir(p) {
  const ents = fs.readdirSync(p, { withFileTypes: true });
  const me = process.getuid();
  const out = [];
  for (const e of ents) {
    const full = path.join(p, e.name);
    let st;
    try { st = fs.lstatSync(full, { bigint: true }); } catch { continue; }
    const dev = String(st.dev), ino = String(st.ino), id = dev + ':' + ino;
    const m = meta[id] || {};
    const mode = Number(st.mode) & 0o7777;
    const isDir = e.isDirectory();
    const writable = Number(st.uid) === me && (mode & 0o200) !== 0;
    const sys = isProtected(full) || (Number(st.uid) === 0 && !writable);
    out.push({
      name: e.name, path: full, id, isDir, isLink: e.isSymbolicLink(),
      size: isDir ? cachedDirSize(full) : Number(st.blocks) * 512,
      apparent: Number(st.size),
      system: sys, readonly: !writable,
      cfg: !isDir && isCfg(e.name),
      note: m.note || '',
      tags: m.tags || [],
      hint: HINTS[full] || DOT_HINT[e.name] || defaultHint(e.name, isDir, e.isSymbolicLink()),
      mtime: Number(st.mtimeMs),
      mode: '0' + mode.toString(8),
      perms: perms(mode),
    });
  }
  return out;
}

function detectEncoding(buf) {
  if (buf.length >= 3 && buf[0] === 0xef && buf[1] === 0xbb && buf[2] === 0xbf) return { enc: 'UTF-8 (BOM)', dec: 'utf-8', from: 3 };
  if (buf.length >= 2 && buf[0] === 0xff && buf[1] === 0xfe) return { enc: 'UTF-16 LE', dec: 'utf-16le', from: 2 };
  if (buf.length >= 2 && buf[0] === 0xfe && buf[1] === 0xff) return { enc: 'UTF-16 BE', dec: 'utf-16be', from: 2 };
  let nul = 0;
  for (let i = 0; i < Math.min(buf.length, 4096); i++) if (buf[i] === 0) nul++;
  if (nul > 0) return { enc: 'binary', dec: null, from: 0 };
  const ok = (e) => { try { new TextDecoder(e, { fatal: true }).decode(buf); return true; } catch { return false; } };
  if (ok('utf-8')) return { enc: 'UTF-8', dec: 'utf-8', from: 0 };
  if (ok('gb18030')) return { enc: 'GB18030/GBK', dec: 'gb18030', from: 0 };
  return { enc: 'Latin-1', dec: 'iso-8859-1', from: 0 };
}

function fileDetails(p) {
  const st = fs.lstatSync(p, { bigint: true });
  const mode = Number(st.mode) & 0o7777;
  const base = {
    path: p, name: path.basename(p), id: String(st.dev) + ':' + String(st.ino),
    isDir: st.isDirectory(), isLink: st.isSymbolicLink(),
    size: Number(st.size), blocks: Number(st.blocks), disk: Number(st.blocks) * 512,
    mode: '0' + mode.toString(8), perms: perms(mode),
    uid: Number(st.uid), gid: Number(st.gid), nlink: Number(st.nlink),
    mtime: Number(st.mtimeMs), atime: Number(st.atimeMs), ctime: Number(st.ctimeMs),
    system: isProtected(p), hint: HINTS[p] || '',
  };
  if (base.isLink) { try { base.target = fs.readlinkSync(p); } catch {} }
  if (base.isDir) {
    try { base.entries = fs.readdirSync(p).length; } catch { base.entries = 0; }
    base.preview = { kind: 'dir' };
    return base;
  }
  const ext = path.extname(p).slice(1).toLowerCase();
  const k = kindOf(ext);
  if (k) { base.preview = { kind: k, mime: MIME[ext] || 'application/octet-stream' }; return base; }
  try {
    const fd = fs.openSync(p, 'r');
    const buf = Buffer.alloc(131072);
    const n = fs.readSync(fd, buf, 0, buf.length, 0);
    fs.closeSync(fd);
    const chunk = buf.subarray(0, n);
    const { enc, dec, from } = detectEncoding(chunk);
    if (enc === 'binary') {
      const hex = [];
      for (let i = 0; i < Math.min(n, 256); i += 16) {
        const row = chunk.subarray(i, i + 16);
        hex.push(row.toString('hex').replace(/(.{2})/g, '$1 ').padEnd(48) + ' |' + row.toString('latin1').replace(/[^\x20-\x7e]/g, '.') + '|');
      }
      base.preview = { kind: 'binary', encoding: 'binary', hex: hex.join('\n') };
      return base;
    }
    let text;
    try { text = new TextDecoder(dec || 'utf-8', { fatal: false }).decode(chunk.subarray(from)); }
    catch { text = new TextDecoder('utf-8').decode(chunk.subarray(from)); }
    base.preview = { kind: 'text', encoding: enc, text: text.split('\n').slice(0, 400).map((l) => l.slice(0, 600)).join('\n'), truncated: n >= buf.length };
  } catch (e) { base.preview = { kind: 'error', error: String(e.message || e) }; }
  return base;
}

function findNiriSocket() {
  try {
    const dir = '/run/user/' + process.getuid();
    let best = null, bt = 0;
    for (const f of fs.readdirSync(dir)) {
      if (!/^niri\.wayland-.*\.sock$/.test(f)) continue;
      const full = path.join(dir, f);
      const t = fs.statSync(full).mtimeMs;
      if (t > bt) { bt = t; best = full; }
    }
    return best;
  } catch { return null; }
}

const server = http.createServer((req, res) => {
  const send = (code, type, body) => { res.writeHead(code, { 'content-type': type, 'cache-control': 'no-store' }); res.end(body); };
  try {
    const u = new URL(req.url, 'http://x');
    if (u.pathname === '/api/list') return send(200, 'application/json; charset=utf-8', JSON.stringify(listDir(u.searchParams.get('path') || HOME)));
    if (u.pathname === '/api/file') return send(200, 'application/json; charset=utf-8', JSON.stringify(fileDetails(u.searchParams.get('path'))));
    if (u.pathname === '/api/raw') {
      const p = u.searchParams.get('path') || '';
      try {
        const st = fs.statSync(p);
        if (!st.isFile()) return send(400, 'text/plain', 'not a file');
        const mime = MIME[path.extname(p).slice(1).toLowerCase()] || 'application/octet-stream';
        res.writeHead(200, { 'content-type': mime, 'content-length': st.size, 'cache-control': 'no-store' });
        fs.createReadStream(p).pipe(res);
      } catch (e) { send(404, 'text/plain', 'not found'); }
      return;
    }
    if (u.pathname === '/api/meta' && req.method === 'POST') {
      let body = '';
      req.on('data', (c) => (body += c));
      req.on('end', () => {
        try {
          const { id, note, tags } = JSON.parse(body);
          if (id) { meta[id] = { note: note || '', tags: Array.isArray(tags) ? tags : [] }; dirty = true; }
          send(200, 'application/json', '{"ok":true}');
        } catch { send(400, 'text/plain', 'bad json'); }
      });
      return;
    }
    if (u.pathname === '/api/open' && req.method === 'POST') {
      let body = '';
      req.on('data', (c) => (body += c));
      req.on('end', () => {
        try {
          const { path: p } = JSON.parse(body);
          const env = { ...process.env };
          const sock = findNiriSocket();
          if (sock) env.NIRI_SOCKET = sock;
          execFile('niri', ['msg', 'action', 'spawn', '--', 'xdg-open', p], { env }, (err) => {
            send(200, 'application/json', JSON.stringify({ ok: !err, error: err ? String(err.message) : null }));
          });
        } catch { send(400, 'text/plain', 'bad json'); }
      });
      return;
    }
    send(200, 'text/html; charset=utf-8', PAGE);
  } catch (e) { send(500, 'text/plain; charset=utf-8', 'error: ' + e.message); }
});

const PAGE = `<!doctype html><html lang="zh-CN"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>文件看板</title>
<style>
:root{color-scheme:light}
body{margin:0;background:#f7f8fa;color:#1f2430;font:var(--fs,13px)/1.5 "JetBrainsMono Nerd Font","Sarasa Gothic SC",monospace;overflow:hidden}
#top{display:flex;gap:8px;align-items:center;padding:8px 12px;border-bottom:1px solid #e2e5ea;background:#fff}
#path{flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;color:#2563a8;font-weight:600}
button{background:#eef1f5;color:#1f2430;border:1px solid #d6dbe3;border-radius:6px;padding:3px 9px;cursor:pointer;font:inherit}
button:hover{background:#e2e7ee}
select{background:#fff;border:1px solid #d6dbe3;border-radius:6px;padding:2px 5px;font:inherit}
#cols{display:grid;grid-template-columns:1fr 1fr 1fr;height:calc(100vh - 45px)}
.col{display:flex;flex-direction:column;border-right:1px solid #e2e5ea;min-width:0;min-height:0;overflow:hidden;background:#fff}
.col:last-child{border-right:none;background:#fbfcfe}
.h{padding:5px 10px;font-size:0.85em;color:#5b6270;background:#f1f4f8;border-bottom:1px solid #e2e5ea;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.list{flex:1;min-height:0;overflow:auto;position:relative}
.pv{height:100%;box-sizing:border-box}
#listR pre{max-height:none;margin:0;border:none;border-radius:0;white-space:pre-wrap;word-break:break-all}
.empty{padding:44px 16px;color:#9aa3b5;text-align:center;line-height:2.1;font-size:0.92em}
.row{display:flex;gap:6px;align-items:center;padding:4px 9px;border-bottom:1px solid #f4f6f9;cursor:pointer;white-space:nowrap}
.row:hover{background:#eef4fc}
.row.sel{background:#dce9fa}
.row.cur{background:#e8f0fb;font-weight:600}
.row.sys{background:#fdf1f1}
.row.sys:hover{background:#fbe6e6}
.row .nm{flex:1;overflow:hidden;text-overflow:ellipsis}
.row .sz{color:#8b93a7;font-size:0.85em}
.tag{font-size:0.77em;padding:0 4px;border-radius:3px;background:#e3f0f7;color:#25636f}
.t-sys{background:#f7d9dc;color:#8c2f38}
.t-cfg{background:#fdf0d5;color:#8a5a00}
.t-ro{background:#e6e8ec;color:#5b6270}
.nm.cfg{color:#8a5a00}
.nm.sys{color:#8c2f38}
#tip{position:fixed;z-index:99;max-width:380px;background:#fffef8;border:1px solid #d8cba0;border-radius:8px;padding:8px 10px;box-shadow:0 6px 24px rgba(30,30,10,.15);display:none;font-size:0.92em;pointer-events:none}
#tip b{color:#8a5a00}
#tip .t1{font-weight:700;margin-bottom:3px}
#tip .meta{color:#8b93a7;font-size:0.85em;margin-top:3px}
#dv{flex:0 0 auto;padding:8px 10px;border-top:1px solid #e2e5ea;background:#fff;max-height:42%;overflow:auto}
#dv h4{margin:0 0 4px;font-size:0.92em;word-break:break-all}
.kv{display:grid;grid-template-columns:74px 1fr;gap:1px 8px;font-size:0.85em;color:#3a4150}
.kv b{color:#5b6270}
pre{margin:6px 0 0;padding:8px;background:#f6f8fb;border:1px solid #e2e5ea;border-radius:6px;max-height:150px;overflow:auto;white-space:pre-wrap;word-break:break-all;font-size:0.85em}
textarea{width:100%;box-sizing:border-box;height:44px;background:#fff;border:1px solid #d6dbe3;border-radius:6px;padding:5px;font:inherit;resize:vertical}
input[type=text]{width:100%;box-sizing:border-box;background:#fff;border:1px solid #d6dbe3;border-radius:6px;padding:5px;font:inherit}
.lbl{color:#5b6270;font-size:0.77em;margin:6px 0 2px}
</style></head><body>
<div id="top">
  <button id="up">↑ 上一级</button><button id="root">/</button><button id="home">~</button>
  <div id="path">…</div>
  <select id="sort"><option value="name">名称</option><option value="size" selected>大小</option><option value="time">时间</option><option value="type">类型</option></select>
  <label style="font-size:0.85em;color:#5b6270;white-space:nowrap"><input type="checkbox" id="hid" style="vertical-align:-2px"> 显示隐藏</label>
  <button id="dir">↓</button><button id="refresh">刷新</button>
  <button id="fmo" title="缩小文字">A−</button><button id="fpl" title="放大文字">A+</button>
</div>
<div id="cols">
  <div class="col"><div class="h" id="hL">上级</div><div class="list" id="listL"></div></div>
  <div class="col"><div class="h" id="hC">当前</div><div class="list" id="listC"></div></div>
  <div class="col"><div class="h" id="hR">预览</div><div class="list" id="listR"></div><div id="dv" style="display:none"></div></div>
</div>
<div id="tip"></div>
<script>
let cur='/home/heptazero', sel=null, itemsC=[], itemsL=[], itemsR=[], sortKey='size', asc=false;
let showHidden = localStorage.getItem('fb_hid') === '1';
const vis = (a) => showHidden ? a : a.filter(x => !x.name.startsWith('.'));
const $=id=>document.getElementById(id);
const esc=s=>String(s).replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const fmt=n=>{n=Number(n)||0;if(n<1024)return n+' B';const u=['K','M','G','T'];let i=-1;do{n/=1024;i++}while(n>=1024&&i<3);return n.toFixed(n<10?1:0)+u[i]};
const ts=n=>n?new Date(Number(n)).toLocaleString('zh-CN',{hour12:false}):'-';
const ENC=encodeURIComponent;
function parentOf(p){ if(!p||p==='/')return null; const i=p.lastIndexOf('/'); return i<=0?'/':p.slice(0,i); }
function sortArr(a){
  const b=a.slice(), d=asc?1:-1;
  b.sort((x,y)=>{
    if(sortKey==='name') return d*x.name.localeCompare(y.name);
    if(sortKey==='size') return d*(x.size-y.size);
    if(sortKey==='time') return d*(x.mtime-y.mtime);
    const tx=(x.isDir?'0':'1')+(x.name.split('.').pop()||'').toLowerCase();
    const ty=(y.isDir?'0':'1')+(y.name.split('.').pop()||'').toLowerCase();
    return d*tx.localeCompare(ty);
  });
  return b;
}
function rowHtml(it,cls){
  const bits=[];
  if(it.system) bits.push('<span class="tag t-sys">系统</span>');
  if(it.cfg) bits.push('<span class="tag t-cfg">配置</span>');
  if(it.readonly&&!it.system) bits.push('<span class="tag t-ro">只读</span>');
  if(it.note||it.hint) bits.push('<span class="tag">✎</span>');
  return '<div class="row '+cls+(it.system?' sys':'')+'" data-p="'+esc(it.path)+'">'+
    '<span class="nm'+(it.cfg?' cfg':'')+(it.system?' sys':'')+'">'+(it.isDir?'▸ ':(it.isLink?'⟶ ':'  '))+esc(it.name)+'</span>'+
    bits.join('')+'<span class="sz">'+fmt(it.size)+'</span></div>';
}
async function apiList(p){ return fetch('/api/list?path='+ENC(p)).then(r=>r.json()).catch(()=>[]); }
async function render(){
  const parent=parentOf(cur);
  const [kids,sibs]=await Promise.all([apiList(cur), parent?apiList(parent):Promise.resolve([])]);
  itemsC=vis(sortArr(kids)); itemsL=vis(sortArr(sibs));
  $('hL').textContent=parent||'(无上级)'; $('hC').textContent=cur;
  $('listL').innerHTML=itemsL.map(it=>rowHtml(it, it.path===cur?'cur':'')).join('');
  $('listC').innerHTML=itemsC.map(it=>rowHtml(it, it.path===sel?'sel':'')).join('');
  $('path').textContent=cur; document.title=cur+' — 文件看板';
}
function clearRight(){
  $('listR').innerHTML='<div class="empty">点中间的文件 → 右边看内容<br>点中间的文件夹 → 右边看下一级<br><span style="color:#c3c9d4">鼠标悬停还能看说明</span></div>';
  $('hR').textContent='预览'; $('dv').style.display='none'; itemsR=[];
}
async function pick(p){
  const it=itemsC.find(x=>x.path===p)||itemsL.find(x=>x.path===p)||itemsR.find(x=>x.path===p);
  if(!it) return;
  sel=p;
  document.querySelectorAll('#listC .row').forEach(r=>r.classList.toggle('sel',r.dataset.p===p));
  if(it.isDir){
    const kids=vis(sortArr(await apiList(p)));
    itemsR=kids; $('hR').textContent=p;
    $('listR').innerHTML=kids.length?kids.map(k=>rowHtml(k,'')).join(''):'<div class="empty">（空文件夹）</div>';
    showEditor(it,{kind:'dir',entries:kids.length});
  } else {
    itemsR=[]; $('hR').textContent=it.name;
    await preview(it);
  }
}
async function preview(it){
  const R=$('listR');
  R.innerHTML='<div class="row" style="color:#8b93a7">加载中…</div>';
  const info=await fetch('/api/file?path='+ENC(it.path)).then(r=>r.json()).catch(()=>null);
  const pv=info&&info.preview;
  const raw='/api/raw?path='+ENC(it.path);
  let h='';
  if(pv&&pv.kind==='text') h='<pre>'+esc(pv.text)+(pv.truncated?'\\n…（已截断）':'')+'</pre>';
  else if(pv&&pv.kind==='image') h='<div class="pv" style="display:flex;align-items:center;justify-content:center;background:#f2f4f7"><img src="'+raw+'" style="max-width:100%;max-height:100%;object-fit:contain"></div>';
  else if(pv&&pv.kind==='pdf') h='<div class="pv"><iframe src="'+raw+'" style="width:100%;height:100%;border:0;background:#fff"></iframe></div>';
  else if(pv&&pv.kind==='audio') h='<div class="pv" style="display:flex;align-items:center;justify-content:center"><audio controls src="'+raw+'" style="width:80%"></audio></div>';
  else if(pv&&pv.kind==='video') h='<div class="pv" style="display:flex;align-items:center;justify-content:center;background:#000"><video controls src="'+raw+'" style="max-width:100%;max-height:100%"></video></div>';
  else if(pv&&pv.kind==='binary') h='<pre>'+esc(pv.hex||'（二进制文件）')+'</pre>';
  else h='<pre>（无法预览：'+(pv&&pv.error||'未知')+'）</pre>';
  R.innerHTML=h;
  showEditor(it,pv||{});
}
async function navTo(p,isDir){
  if(isDir){
    if(p===cur){ if(sel){ sel=null; await render(); clearRight(); } return; }
    cur=p; sel=null; await render(); clearRight();
  } else {
    await pick(p);
  }
}
function showEditor(it,pv){
  const d=$('dv'); d.style.display='block';
  const L=[];
  L.push('<h4>'+esc(it.name)+'</h4><div class="kv">');
  L.push('<b>唯一ID</b><span>'+esc(it.id||'-')+'</span>');
  L.push('<b>磁盘占用</b><span>'+fmt(it.size)+'</span>');
  L.push('<b>表观大小</b><span>'+it.apparent+' 字节</span>');
  L.push('<b>权限</b><span>'+esc(it.mode||'-')+' '+esc(it.perms||'')+'</span>');
  L.push('<b>修改时间</b><span>'+ts(it.mtime)+'</span>');
  if(pv&&pv.encoding) L.push('<b>编码</b><span>'+esc(pv.encoding)+'</span>');
  if(pv&&pv.kind==='dir') L.push('<b>子项数</b><span>'+(pv.entries||0)+'</span>');
  L.push('</div>');
  if(it.hint) L.push('<div style="margin:6px 0;padding:6px 8px;background:#fffef2;border-left:3px solid #d8b54a;border-radius:4px">'+esc(it.hint)+'</div>');
  L.push('<div class="lbl">备注（悬浮显示）</div><textarea id="n">'+esc(it.note)+'</textarea>');
  L.push('<div class="lbl">标签（逗号分隔）</div><input id="t" type="text" value="'+esc(it.tags.join(', '))+'">');
  L.push('<div style="margin-top:6px"><button id="save">保存</button> <button id="open">打开</button> <button id="cppath">复制路径</button> <span id="msg" style="color:#2e7d32"></span></div>');
  d.innerHTML=L.join('');
  $('save').onclick=async()=>{
    const note=$('n').value, tags=$('t').value.split(',').map(s=>s.trim()).filter(Boolean);
    await fetch('/api/meta',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({id:it.id,note,tags})});
    it.note=note; it.tags=tags; $('msg').textContent='已保存';
  };
  $('open').onclick=()=>fetch('/api/open',{method:'POST',headers:{'content-type':'application/json'},body:JSON.stringify({path:it.path})});
  $('cppath').onclick=()=>{ (navigator.clipboard||{}).writeText ? navigator.clipboard.writeText(it.path).then(()=>{$('msg').textContent='路径已复制'}) : ($('msg').textContent=it.path); };
}
function attachHover(listEl,getItems){
  listEl.addEventListener('mouseover',e=>{
    const r=e.target.closest('.row'); if(!r) return;
    const it=getItems().find(x=>x.path===r.dataset.p); if(!it){$('tip').style.display='none';return}
    const tip=$('tip');
    let h='<div class="t1">'+esc(it.name)+'</div>';
    if(it.hint) h+='<div style="color:#7a5a00">'+esc(it.hint)+'</div>';
    if(it.note) h+='<div style="margin-top:4px"><b>备注：</b>'+esc(it.note)+'</div>';
    if(it.tags&&it.tags.length) h+='<div style="margin-top:4px">'+it.tags.map(t=>'<span class="tag">'+esc(t)+'</span>').join(' ')+'</div>';
    h+='<div class="meta" style="word-break:break-all">'+esc(it.path)+'</div>';
    h+='<div class="meta">'+fmt(it.size)+' · '+ts(it.mtime)+' · '+esc(it.id)+'</div>';
    tip.innerHTML=h; tip.style.display='block';
    const x=Math.min(e.clientX+14,innerWidth-390), y=Math.min(e.clientY+16,innerHeight-170);
    tip.style.left=x+'px'; tip.style.top=y+'px';
  });
  listEl.addEventListener('mouseleave',()=>{$('tip').style.display='none'});
}
attachHover($('listC'),()=>itemsC); attachHover($('listL'),()=>itemsL); attachHover($('listR'),()=>itemsR);
$('listL').addEventListener('click',e=>{const r=e.target.closest('.row');if(!r)return;
  const it=itemsL.find(x=>x.path===r.dataset.p); if(it) navTo(it.path,it.isDir);});
$('listC').addEventListener('click',e=>{const r=e.target.closest('.row');if(!r)return;
  const it=itemsC.find(x=>x.path===r.dataset.p); if(it) pick(it.path);});
$('listR').addEventListener('click',e=>{const r=e.target.closest('.row');if(!r)return;
  const it=itemsR.find(x=>x.path===r.dataset.p); if(it) navTo(it.path,it.isDir);});
$('up').onclick=()=>{const p=parentOf(cur); if(p){ cur=p; sel=null; render().then(clearRight); }};
$('root').onclick=()=>{ cur='/'; sel=null; render().then(clearRight); };
$('home').onclick=()=>{ cur='/home/heptazero'; sel=null; render().then(clearRight); };
$('refresh').onclick=()=>{ render().then(()=>{ if(sel) pick(sel); }); };
$('sort').onchange=e=>{ sortKey=e.target.value; render().then(()=>{ if(sel) pick(sel); }); };
$('hid').checked=showHidden;
$('hid').onchange=e=>{ showHidden=e.target.checked; localStorage.setItem('fb_hid',showHidden?'1':'0'); render().then(()=>{ if(sel) pick(sel); }); };
$('dir').onclick=()=>{ asc=!asc; $('dir').textContent=asc?'↑':'↓'; render().then(()=>{ if(sel) pick(sel); }); };
let fsSize=Number(localStorage.getItem('fb_fs')||13);
function applyFs(){ document.documentElement.style.setProperty('--fs',fsSize+'px'); }
$('fmo').onclick=()=>{ fsSize=Math.max(10,fsSize-1); localStorage.setItem('fb_fs',fsSize); applyFs(); };
$('fpl').onclick=()=>{ fsSize=Math.min(22,fsSize+1); localStorage.setItem('fb_fs',fsSize); applyFs(); };
applyFs();
render();

</script></body></html>`;

server.listen(PORT, HOST, () => console.log('文件看板: http://' + HOST + ':' + PORT));
