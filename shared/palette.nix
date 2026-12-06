# shared/palette.nix —— 全系统唯一颜色来源
#
# 三层结构，别混：
#   1. 主色 + 面 + 墨：你的两个偏好色（品红 #ff0080、青蓝 #1c758b），
#      面沿用你 Obsidian 主题的白/灰，墨沿用它的蓝黑文字
#   2. 深浅变体：只在需要对比度的地方用（白底小字、悬停底、终端槽位）
#   3. 语义层：配置文件**只准**读这一段，仓库里不许再出现 #xxxxxx
#
# 换配色 = 只改第 1 段；第 2 段跟着调；第 3 段永远不动。
#
# 补充说明：
#   - #ff0080 在 CSS 里叫 rose，标准值是 #ff007f，你选的跟它基本一样。
#   - #1c758b 不是群青（群青是 #3f00ff 那种深蓝紫，hue 265°），
#     它是青蓝/水鸭蓝，hue 192°。跟品红作对色，比真正的群青耐看。
#   - 白底对比度（WCAG AA 要求正文 ≥ 4.5:1）：
#       #ff0080 = 3.77  ← 撑不住小字，所以小字用 pink-deep
#       #1c758b = 5.29  ← 够用
#       pink-deep #b30059 = 6.86
rec {
  # ── 1. 主色：你选的那两个 ──
  pink = "ff0080";  # 品红 / rose
  teal = "1c758b";  # 青蓝 / 水鸭蓝

  # ── 1. 面（沿用你 Obsidian 主题，已经偏青，跟 teal 天生配套） ──
  white = "ffffff";  # 卡片、顶栏
  gray  = "f4f4f4";  # 大面积背景
  mist  = "dae4e7";  # 边框、侧栏、非活动
  azure = "edf3fe";  # 悬停底

  # ── 1. 墨（沿用你 Obsidian 主题的蓝黑文字） ──
  navy = "0c0c72";  # 最深的标题/强调文字
  blue = "134a84";  # 正文
  dim  = "6b7f9e";  # 注释、次要文字

  # ── 2. 深浅变体 ──
  pink-deep = "b30059";  # 白底小字、悬停、严重态（6.86:1）
  pink-soft = "ffd4e8";  # 选中底、悬停底
  teal-deep = "14566a";  # 深一档的青（8.17:1）
  cyan      = "2d8497";  # 亮一档的青（终端 cyan 槽位，3.93:1，只给装饰用）
  green     = "1f7a52";  # teal 偏绿：终端必须有绿（diff 增行、可执行文件）
  amber     = "9a6410";  # 唯一的外来色相：grep 高亮、diff 行号、git 分支需要暖黄

  # ── 2. 状态色 ──
  red = "be0020";  # 错误（跟品红同族但更深，靠明度区分）

  # ── 3. 语义层（配置只读这里） ──
  bg          = gray;       # 大面积背景：终端、通知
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
  accent-alt-deep = teal-deep;
  ok          = green;
  warn        = amber;
  err         = red;
  urgent      = red;        # 需要你注意的窗口
  on-accent   = white;      # 压在 #ff0080 上的字（3.77:1，只用于 12px 粗体以上）
  selection-bg = pink-soft;
  selection-fg = pink-deep;
  cursor       = pink;
}
