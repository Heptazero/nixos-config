#!/usr/bin/env python3
"""
rime-corrector: 从 fcitx5 的 key_trace 日志里，学习"改错"模式。

原理（用户的启发式）：
  连续退格（间隔 < BURST_GAP）→ 判定为"删除"
  删除后 AFTER_WINDOW 内又打字 → 判定为"改成"
  删除超过 MAX_DELETE 个字 → 判定为"重写"，不算改错

输出：~/.local/share/rime-corrector/corrections.jsonl（每行一条记录）
"""
import json
import os
import re
import time
from datetime import datetime

BASE = os.path.join(os.environ.get("XDG_DATA_HOME", os.path.expanduser("~/.local/share")), "rime-corrector")
LOG = os.path.join(BASE, "keys.log")
OUT = os.path.join(BASE, "corrections.jsonl")

KEY_RE = re.compile(r"KeyEvent: Key\(([^)]+)\).*Release:(\d) keycode:\s*(\d+) program:\s*(\S+)")
TS_RE = re.compile(r"^D(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d+)")

BURST_GAP = 0.60     # 两次退格间隔小于这个值，算"连续删除"
AFTER_WINDOW = 1.50  # 删除后多久内打的新字算"改成"
MAX_DELETE = 8       # 删除超过这么多字符，判为"重写"而非"改错"


def parse_ts(s):
    return datetime.strptime(s, "%Y-%m-%d %H:%M:%S.%f").timestamp()


def emit(rec):
    with open(OUT, "a", encoding="utf-8") as f:
        f.write(json.dumps(rec, ensure_ascii=False) + "\n")


class App:
    """每个程序独立维护一份状态。"""

    def __init__(self, name):
        self.name = name
        self.buffer = []        # 最近输入的可打印字符
        self.burst_n = 0        # 当前退格连击次数
        self.burst_ts = 0.0     # 上一次退格时间
        self.deleted = []       # 本次删除掉的字符
        self.after = []         # 删除后重新打进去的字符
        self.after_open = False
        self.last_commit_ts = 0.0

    def key(self, k, ts):
        printable = len(k) == 1 and (k.isalnum() or k in "-'")
        if k == "BackSpace":
            if ts - self.burst_ts < BURST_GAP and self.burst_n > 0:
                self.burst_n += 1
            else:
                self._flush_if_done(ts)
                self.burst_n = 1
                self.deleted = []
                self.after = []
                self.after_open = False
            self.burst_ts = ts
            if self.buffer:
                self.deleted.append(self.buffer.pop())
            return

        if printable:
            self.buffer.append(k)
            if self.burst_n > 0 and (ts - self.burst_ts) < AFTER_WINDOW:
                self.after.append(k)
                self.after_open = True
            elif self.burst_n > 0:
                # 超时了，收尾
                self._flush_if_done(ts)
            return

        if k in ("space", "Return", "KP_Enter"):
            self._flush_if_done(ts, commit=True)
            self.buffer = []
            self.last_commit_ts = ts
            return

    def _flush_if_done(self, ts, commit=False):
        if self.burst_n <= 0:
            return
        deleted = "".join(reversed(self.deleted))
        after = "".join(self.after)
        if after and deleted != after:
            emit({
                "ts": datetime.fromtimestamp(self.burst_ts).isoformat(timespec="seconds"),
                "app": self.name,
                "backspaces": self.burst_n,
                "deleted": deleted,
                "typed_after": after,
                "kind": "rewrite" if self.burst_n > MAX_DELETE else "correction",
            })
        self.burst_n = 0
        self.deleted = []
        self.after = []
        self.after_open = False


apps = {}


def handle(app_name, k, ts):
    a = apps.get(app_name)
    if a is None:
        a = apps[app_name] = App(app_name)
    a.key(k, ts)


def main():
    os.makedirs(BASE, exist_ok=True)
    while not os.path.exists(LOG):
        time.sleep(1)
    f = open(LOG, "r", errors="ignore")
    f.seek(0, os.SEEK_END)
    while True:
        line = f.readline()
        if not line:
            time.sleep(0.2)
            continue
        m = KEY_RE.search(line)
        if not m:
            continue
        k, release, _code, app = m.group(1), m.group(2), m.group(3), m.group(4)
        if release == "1":
            continue
        tm = TS_RE.match(line)
        if not tm:
            continue
        try:
            handle(app, k, parse_ts(tm.group(1)))
        except Exception:
            continue


if __name__ == "__main__":
    main()
