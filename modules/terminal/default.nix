# Module: terminal — shell、字体、终端工具
{ config, pkgs, lib, ... }:
{
  users.defaultUserShell = pkgs.fish;

  programs.fish.enable = true;
  programs.fish.shellAliases = {
    nconf = "sudo nvim /etc/nixos/configuration.nix";
    nsw = "sudo nixos-rebuild switch --log-format internal-json |& nom";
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
  ];
}
