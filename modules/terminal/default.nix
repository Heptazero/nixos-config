# Module: terminal — shell、字体、终端工具
{ config, pkgs, lib, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
in
{
  home-manager.users.heptazero = {
    xdg.configFile = {
      "fish/config.fish".source = ./config/.config/fish/config.fish;
      "fish/functions/fish_prompt.fish".source = ./config/.config/fish/functions/fish_prompt.fish;
      "bat/config".source = ./config/.config/bat/config;
      "alacritty/alacritty.toml".source = ./config/.config/alacritty/alacritty.toml;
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
