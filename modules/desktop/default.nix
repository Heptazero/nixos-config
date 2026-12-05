# Module: desktop — 图形环境（niri + 顶栏 + 启动器 + GNOME 备用 + 登录器）
{ config, pkgs, lib, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
in
{
  # 用户级文件：home-manager 声明，apply.sh 不再参与
  home-manager.users.heptazero = {
    xdg.configFile = {
      "niri/config.kdl".source = ./config/.config/niri/config.kdl;
      "waybar/config.jsonc".source = ./config/.config/waybar/config.jsonc;
      "waybar/style.css".source = ./config/.config/waybar/style.css;
    };
    home.file = hmFiles.binFrom ./scripts;
  };

  # GNOME 作为备用桌面
  services.desktopManager.gnome.enable = true;

  # 精简 GNOME：保留桌面本体，去掉用不上的应用
  environment.gnome.excludePackages = with pkgs; [
    gnome-calendar
    snapshot
    gnome-characters
    gnome-clocks
    gnome-contacts
    simple-scan
    geary
    gnome-maps
    gnome-music
    decibels
    showtime
    gnome-weather
    gnome-connections
    gnome-console
    yelp
    epiphany
    gnome-tour
    gnome-color-manager
  ];
  services.gnome.rygel.enable = false; # DLNA 媒体共享

  # niri：注册成登录会话 + 自动配置 portal / keyring / dbus
  programs.niri.enable = true;

  # 登录器 + 默认会话
  services.displayManager.gdm.enable = true;
  services.displayManager.defaultSession = "niri";

  environment.systemPackages = with pkgs; [
    waybar        # 顶栏
    alacritty     # 终端
    fuzzel        # 启动器
    mako          # 通知
    swaylock      # 锁屏
    wl-clipboard  # wl-copy / wl-paste
    xwayland-satellite # X11 程序支持
  ];
}
