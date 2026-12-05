#!/usr/bin/env bash
# 把模块里的配置和脚本软链到 $HOME，让系统直接读到仓库版本。
# 约定：
#   modules/<feature>/config/<相对$HOME>   →  $HOME/<相对$HOME>
#   modules/<feature>/scripts/<相对路径>   →  $HOME/.local/bin/<相对路径>
set -euo pipefail
cd "$(dirname "$0")"
c=0

# config/ → $HOME/
while IFS= read -r -d '' f; do
  rel=${f#*/config/}
  dest="$HOME/$rel"
  mkdir -p "$(dirname "$dest")"
  ln -sf "$(pwd)/$f" "$dest"
  echo "  ~/$rel  ->  $f"
  c=$((c+1))
done < <(find modules -path '*/config/*' -type f -print0 2>/dev/null)

# scripts/ → $HOME/.local/bin/（保留子目录结构）
mkdir -p "$HOME/.local/bin"
while IFS= read -r -d '' f; do
  rel=${f#*/scripts/}
  dest="$HOME/.local/bin/$rel"
  mkdir -p "$(dirname "$dest")"
  ln -sf "$(pwd)/$f" "$dest"
  echo "  ~/.local/bin/$rel  ->  $f"
  c=$((c+1))
done < <(find modules -path '*/scripts/*' -type f -print0 2>/dev/null)

echo "完成，共 $c 个软链"
