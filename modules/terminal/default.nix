# Module: terminal — shell、字体、终端工具
{ config, pkgs, lib, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
  palette = import ../../shared/palette.nix;

  # 终端 16 色（ANSI）。浅色主题下 bright 不能更亮（会看不见），
  # 所以 bright 与 normal 同色，只把 black/white 两个灰阶槽位留给注释灰和底灰。
  # 你的品红正好是 ANSI 的 magenta 槽，青蓝当 blue，cyan 用亮一档的青。
  ansi = {
    black = palette.fg-strong;
    red = palette.err;
    green = palette.ok;
    yellow = palette.warn;
    blue = palette.accent-alt;
    magenta = palette.accent;
    cyan = palette.cyan;
    white = palette.fg-dim;
  };
  ansiBright = ansi // {
    black = palette.fg-dim;
    white = palette.mist;
  };

  alacrittyColors = ''
    # 由 shared/palette.nix 生成，不要手改
    [colors.primary]
    background = "#${palette.bg}"
    foreground = "#${palette.fg}"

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
    text = "#${palette.bg}"
    cursor = "#${palette.cursor}"

    [colors.selection]
    text = "#${palette.selection-fg}"
    background = "#${palette.selection-bg}"
  '';

  # fish 的 conf.d 会被自动 source，prompt 里就不用自己 source 了
  fishColors = ''
    # 由 shared/palette.nix 生成，不要手改
    set -g c_dir ${palette.accent-alt}
    set -g c_git ${palette.fg-dim}
    set -g c_branch ${palette.warn}
    set -g c_ok ${palette.ok}
    set -g c_err ${palette.err}
  '';
in
{
  home-manager.users.heptazero = {
    xdg.configFile = {
      "fish/config.fish".source = ./config/.config/fish/config.fish;
      "fish/functions/fish_prompt.fish".source = ./config/.config/fish/functions/fish_prompt.fish;
      "fish/conf.d/colors.fish".text = fishColors;
      "bat/config".source = ./config/.config/bat/config;
      "alacritty/alacritty.toml".source = ./config/.config/alacritty/alacritty.toml;
      "alacritty/colors.toml".text = alacrittyColors;
    };
    # 手册是数据，不是可执行文件：放 ~/.local/share/terminal/
    # 安装后的文件名也用英文（仓库里一律不许出现中文文件名/目录名）
    xdg.dataFile."terminal/manual.md".source = ./docs/terminal-manual.md;
    home.file = hmFiles.binFrom ./scripts;
  };

  users.defaultUserShell = pkgs.fish;

  programs.fish.enable = true;
  programs.fish.shellAliases = {
    nconf = "nvim $HOME/nixos-config/hosts/laptop/default.nix";
    nsw = "sudo nixos-rebuild switch --flake $HOME/nixos-config#laptop --log-format internal-json 2>&1 | nom";
  };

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
