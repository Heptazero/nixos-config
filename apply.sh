#!/usr/bin/env bash
# 把 modules/*/config/ 下的文件软链到 $HOME 对应位置
# 约定：modules/<feature>/config/<相对$HOME的路径>
set -euo pipefail
cd "$(dirname "$0")"

count=0
while IFS= read -r -d '' f; do
  rel=${f#*/config/}          # 去掉 "modules/<feature>/config/" 前缀
  dest="$HOME/$rel"
  mkdir -p "$(dirname "$dest")"
  ln -sf "$(pwd)/$f" "$dest"
  echo "  ~/$rel  ->  $f"
  count=$((count+1))
done < <(find modules -path '*/config/*' -type f -print0)

echo "完成，共 $count 个软链"
