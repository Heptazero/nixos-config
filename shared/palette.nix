# shared/palette.nix —— 全系统唯一颜色来源
#
# 三层，别混：
#   1. 主色 + 面 + 墨：你挑的品红 / 水鸭蓝 / 克莱因蓝 / 霓虹青，面沿用你 Obsidian 主题
#   2. 深浅变体：只为对比度存在（浅底小字、深底色相）
#   3. 语义层：配置文件**只准**读这一段，仓库里不许再出现 #xxxxxx
#
# 换配色 = 只改第 1 段；第 2 段跟着调；第 3 段永远不动。
#
# 关于"有名字的颜色"：CSS 标准色名（Level 4，148 个）里，
# 只有你的霓虹青有对应（cyan / aqua = #00ffff）。
#   品红 #ff0080 没有标准名（CSS 的 rose 不存在，最近的是 mediumvioletred #c71585，偏暗）
#   克莱因蓝 #002fa7 是国际克莱因蓝（IKB）的标准值，但 CSS 里没这个名字
#   水鸭蓝 #1c758b 没有标准名（最近的是 cadetblue #5f9ea0，明显更浅更灰）
# 所以这里坚持存 hex：颜色名既对不上，各程序支持也不统一
# （alacritty 只认 hex，niri 认 CSS 名，fish 认名字但标准不一）。
# 真正有用的"名字"是下面这层语义名——那才是接口。
#
# 对比度（WCAG AA 正文 ≥ 4.5:1）：
#   浅底：#ff0080 3.77（只当面）· #b30059 6.86 · #1c758b 5.29 · #002fa7 10.69 · #134a84 8.97
#   深底 #16181f 上的 16 色见 night-hue 段注释
rec {
  # ── 1. 你挑的四个色 ──
  pink  = "ff0080";  # 品红 / 玫瑰（hue 330°）
  teal  = "1c758b";  # 水鸭蓝 / 青蓝（hue 192°）
  klein = "002fa7";  # 国际克莱因蓝 IKB（hue 223°，复古那味儿就在这）
  neon  = "00ffff";  # 霓虹青（hue 180°，唯一有 CSS 标准名的：cyan/aqua）

  # ── 1. 浅色面（界面：顶栏、通知、启动器） ──
  white = "ffffff";
  gray  = "f4f4f4";
  mist  = "dae4e7";
  azure = "edf3fe";

  # ── 1. 墨（浅底文字） ──
  navy = "0c0c72";
  blue = "134a84";
  dim  = "6b7f9e";

  # ── 1. 深色面（终端、锁屏这类"看内容"的地方） ──
  night      = "16181f";
  night-alt  = "1f222c";
  night-line = "2c3040";
  night-fg   = "d8dbe6";
  night-dim  = "7d869b";

  # ── 2. 深底上的 8 个色相 ──
  # 浅底那套直接搬到 #16181f 上会糊成一片（水鸭蓝只有 3.2:1），
  # 所以每个色相在深底要单独一档。括号里是对 #16181f 的对比度。
  #
  # 15:41 改过蓝和绿，理由不是审美，是生理：
  #   · 蓝：人眼的 S 视锥细胞最少，纯蓝在暗底上对不上焦，看久了会"发毛"。
  #     老值 #4d7cff 又只有 4.76:1，糊 + 刺眼两头占。改成往青偏的 #5ad8e6，
  #     多了 G 通道，眼睛能对焦，对比度也够。
  #   · 绿：老值 #6fd68c 是薄荷绿，亮得发荧光。改成青绿 #2ee6c8（绿得更少、青得更多），
  #     既保住"成功/可执行"的语义，又不再是一片草绿。
  #   · 纯霓虹青 #00ffff 只留给"一屏出现一次"的位置（提示符 ❯），不当正文色。
  night-hue = {
    red     = "ff4d6d";  # 5.52
    green   = "2ee6c8";  # 11.20  青绿（原 6fd68c 薄荷绿，太荧光）
    yellow  = "ffd166";  # 12.29  复古琥珀
    blue    = "5ad8e6";  # 10.47  青蓝（原 4d7cff 纯蓝，暗底上对不上焦）
    magenta = "ff0080";  # 4.70   就是你的品红，深底上反而更好用
    cyan    = "00ffff";  # 14.14  你的霓虹青，只给强调用
    bright-red     = "ff85a8";  # 7.74
    bright-green   = "66f0dd";  # 12.72
    bright-yellow  = "ffe39c";  # 14.11
    bright-blue    = "7fe3ea";  # 11.88
    bright-magenta = "ff66b3";  # 6.59
    bright-cyan    = "66ffff";  # 14.62
  };

  # ── 2. 浅底变体 ──
  pink-deep = "b30059";  # 6.86：品红当小字用
  pink-soft = "ffd4e8";  # 选中底、悬停底
  teal-deep = "14566a";  # 8.17
  green     = "1f7a52";  # 5.30：teal 偏绿，终端/界面都要绿
  amber     = "9a6410";  # 4.99：唯一的外来色相（grep 高亮、diff 行号）
  red       = "be0020";  # 6.54

  # ── 3. 语义层（配置只读这里；这一层是浅色界面的） ──
  bg          = gray;       # 大面积背景
  bg-bright   = white;      # 顶栏、卡片
  bg-dim      = mist;       # 侧栏、行高亮
  bg-hover    = azure;      # 鼠标悬停底
  border      = mist;
  fg          = blue;
  fg-dim      = dim;
  fg-strong   = navy;
  accent      = pink;       # 主强调：光标、焦点环、活动工作区
  accent-deep = pink-deep;  # 同一强调的小字版
  accent-alt  = teal;       # 次强调：链接、目录名、网络
  accent-alt-deep = klein;  # 次强调的悬停/强调版：克莱因蓝
  ok          = green;
  warn        = amber;
  err         = red;
  urgent      = red;
  on-accent   = white;      # 压在 #ff0080 上的字（3.77:1，只给 12px 粗体以上）
}
