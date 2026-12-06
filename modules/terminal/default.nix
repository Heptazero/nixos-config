# Module: terminal — shell、字体、终端工具
{ config, pkgs, lib, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
  palette = import ../../shared/palette.nix;

  # 终端是深色区（夜间模式）：16 色一律从 palette.night* 取，
  # 浅底那套（accent/ok/warn…）是给界面用的，搬到深底上会糊。
  night = {
    bg = palette.night;
    line = palette.night-line;
    fg = palette.night-fg;
    dim = palette.night-dim;
  };
  hue = palette.night-hue;
  ansi = {
    black = night.line;
    red = hue.red;
    green = hue.green;
    yellow = hue.yellow;
    blue = hue.blue;
    magenta = hue.magenta;
    cyan = hue.cyan;
    white = night.fg;
  };
  ansiBright = ansi // {
    black = night.dim;
    red = hue.bright-red;
    green = hue.bright-green;
    yellow = hue.bright-yellow;
    blue = hue.bright-blue;
    magenta = hue.bright-magenta;
    cyan = hue.bright-cyan;
    white = palette.white;
  };

  alacrittyColors = ''
    # 由 shared/palette.nix 生成，不要手改
    [colors.primary]
    background = "#${night.bg}"
    foreground = "#${night.fg}"

    [colors.normal]
    black = "#${ansi.black}"
    red = "#${ansi.red}"
    green = "#${ansi.green}"
    yellow = "#${ansi.yellow}"
    blue = "#${ansi.blue}"
    magenta = "#${ansi.magenta}"
    cyan = "#${ansi.cyan}"
    white = "#${ansi.white}"

    [colors.bright]
    black = "#${ansiBright.black}"
    red = "#${ansiBright.red}"
    green = "#${ansiBright.green}"
    yellow = "#${ansiBright.yellow}"
    blue = "#${ansiBright.blue}"
    magenta = "#${ansiBright.magenta}"
    cyan = "#${ansiBright.cyan}"
    white = "#${ansiBright.white}"

    [colors.cursor]
    text = "#${night.bg}"
    cursor = "#${palette.accent}"

    [colors.selection]
    text = "#${night.fg}"
    background = "#${night.line}"
  '';

  # 打字时的着色：只有 4 种颜色，别的一律正常色。
  # 命令/路径 = 蓝 · 错误 = 红 · 注释和补全建议 = 灰 · 其余一律不染色。
  fishSyntax = ''
    # 由 shared/palette.nix 生成，不要手改
    set -g fish_color_normal         normal
    set -g fish_color_command        ${hue.blue}
    set -g fish_color_param          normal
    set -g fish_color_quote          normal
    set -g fish_color_operator       normal
    set -g fish_color_redirection    normal
    set -g fish_color_escape         ${hue.blue}
    set -g fish_color_error          ${hue.red}
    set -g fish_color_comment        ${night.dim}
    set -g fish_color_autosuggestion ${night.dim}
    set -g fish_color_valid_path     --underline
    set -g fish_color_cwd            ${hue.blue}
    set -g fish_color_cwd_root       ${hue.red}
    set -g fish_color_selection      --background=${night.line}
    set -g fish_color_search_match   --background=${night.line}
    set -g fish_color_disabled       ${night.dim}
  '';

  # fish 的 conf.d 会被自动 source，prompt 里就不用自己 source 了
  fishColors = ''
    # 由 shared/palette.nix 生成，不要手改
    set -g c_dir ${hue.blue}
    set -g c_git ${night.dim}
    set -g c_branch ${hue.yellow}
    set -g c_prompt ${hue.cyan}
    set -g c_err ${hue.red}
  '';
in
{
  home-manager.users.heptazero = {
    xdg.configFile = {
      "fish/config.fish".source = ./config/.config/fish/config.fish;
      "fish/functions/fish_prompt.fish".source = ./config/.config/fish/functions/fish_prompt.fish;
      "fish/conf.d/colors.fish".text = fishColors;
      "fish/conf.d/syntax.fish".text = fishSyntax;
      "bat/config".source = ./config/.config/bat/config;
      "alacritty/alacritty.toml".source = ./config/.config/alacritty/alacritty.toml;
      "alacritty/colors.toml".text = alacrittyColors;
    };
    # 手册是数据，不是可执行文件：放 ~/.local/share/terminal/
    # 安装后的文件名也用英文（仓库里一律不许出现中文文件名/目录名）
    xdg.dataFile."terminal/manual.md".source = ./docs/terminal-manual.md;
    home.file = hmFiles.binFrom ./scripts;

    # nushell：并存，**不**设成默认 shell（下面 users.defaultUserShell 仍是 fish）。
    # 定位是工具而不是家：处理结构化数据（ls | where size > 10mb、JSON/CSV）
    # 比 fish 顺手，但管道语义是「表」不是「文本」，日常敲命令容易别扭。
    #
    # 配色故意不写 hex：这里只关横幅、定编辑模式；颜色全部走 ANSI 色名，
    # 真正的值由 alacritty 的 16 色决定 —— palette 依旧是唯一来源，
    # 换配色时这里一个字都不用改（和 fish 的做法一致）。
    programs.nushell = {
      enable = true;
      settings = {
        show_banner = false;   # 极简：不要每次启动那面横幅
        edit_mode = "emacs";
      };
    };
  };

  users.defaultUserShell = pkgs.fish;

  programs.fish.enable = true;

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    sarasa-gothic
    font-awesome
    nerd-fonts.jetbrains-mono
  ];

  environment.systemPackages = with pkgs; [
    zellij  # 终端复用器
    yazi    # 终端文件管理器
    lazygit # 终端 Git 客户端
    fzf     # 模糊搜索
    bat     # 带语法高亮的 cat（Monokai 主题，见 ~/.config/bat/config）
  ];
}
