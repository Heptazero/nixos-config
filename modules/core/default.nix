# Module: core — 系统底座（boot / nix / 用户 / locale / swap）
{ config, pkgs, lib, ... }:
{
  # 引导
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.supportedFilesystems = [ "ntfs" ];

  # 交换文件
  swapDevices = [{
    device = "/swapfile";
    size = 8192;
  }];

  # 语言与时间
  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "zh_CN.UTF-8";
  documentation.man.generateCaches = false;
  # store 被 GC 过后手册构建会报缺文件，网上看文档即可
  documentation.nixos.enable = false;

  # Nix
  nixpkgs.config.allowUnfree = true;
  nix.settings = {
    substituters = [
      "https://mirror.sjtu.edu.cn/nix-channels/store"
      "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
      "https://cache.nixos.org/"
    ];
    trusted-public-keys = [ "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=" ];
    auto-optimise-store = true;
    experimental-features = [ "nix-command" "flakes" ];
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  # 用户
  users.users.heptazero = {
    isNormalUser = true;
    description = "heptazero";
    extraGroups = [ "networkmanager" "wheel" "video" "audio" ];
  };

  system.stateVersion = "24.11";

  # 底座工具：无独立开关的默认工具箱
  environment.systemPackages = with pkgs; [
    neovim
    nom
    ntfs3g
    git
    curl
    wget
    htop
    btop
    fastfetch
    unzip
    pciutils
    usbutils
    brightnessctl
  ];

  # ~/.local/bin 进 PATH：脚本之间用命令名互相调用，不写路径
  environment.localBinInPath = true;

  environment.shellAliases = {
    nconf = "nvim $HOME/nixos-config/hosts/laptop/default.nix";
    nsw = "sudo nixos-rebuild switch -I nixos-config=$HOME/nixos-config/default.nix --log-format internal-json |& nom";
  };
}
