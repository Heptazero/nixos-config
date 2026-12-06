# Module: desktop — 图形环境（niri + 顶栏 + 启动器 + GNOME 备用 + 登录器）
{ config, pkgs, lib, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
  palette = import ../../shared/palette.nix;

  # waybar 跑的是 GTK3 CSS：没有 color-mix()，半透明只能先算好再塞进去。
  # Nix 没有十六进制解析内建，借 TOML 的 0x 整数字面量转（TOML 1.0 支持 0x）。
  hex2int = s: (builtins.fromTOML "v = 0x${s}").v;
  rgba = c: a: let
    r = hex2int (builtins.substring 0 2 c);
    g = hex2int (builtins.substring 2 2 c);
    b = hex2int (builtins.substring 4 2 c);
  in "rgba(${toString r}, ${toString g}, ${toString b}, ${a})";

  # 顶栏配色：只暴露 CSS 变量，style.css 里一行色号都不写
  waybarColors = ''
    /* 由 shared/palette.nix 生成，不要手改 */
    :root {
      --bg:           #${palette.bg};
      --bg-bright:    #${palette.bg-bright};
      --bg-dim:       #${palette.bg-dim};
      --bg-hover:     #${palette.bg-hover};
      --border:       #${palette.border};
      --fg:           #${palette.fg};
      --fg-dim:       #${palette.fg-dim};
      --fg-strong:    #${palette.fg-strong};
      --accent:       #${palette.accent};
      --accent-alt:   #${palette.accent-alt};
      --accent-alt-deep: #${palette.accent-alt-deep};
      --ok:           #${palette.ok};
      --warn:         #${palette.warn};
      --err:          #${palette.err};
      --urgent:       #${palette.urgent};
      --on-accent:    #${palette.on-accent};
      --bar-bg:       ${rgba palette.bg-bright "0.93"};
      --tooltip-bg:   ${rgba palette.bg-bright "0.97"};
      --chip-bg:      ${rgba palette.fg-strong "0.06"};
    }
  '';

  # niri 的 KDL 没有 import，只能在求值期把 @占位符@ 换掉。
  niriConfig = builtins.replaceStrings
    [ "@accent@" "@fg-dim@" "@urgent@" "@shadow@" ]
    [ "#${palette.accent}" "#${palette.fg-dim}" "#${palette.urgent}" (rgba palette.fg-strong "0.35") ]
    (builtins.readFile ./config/.config/niri/config.kdl);
in
{
  # 用户级文件：home-manager 声明，apply.sh 不再参与
  home-manager.users.heptazero = {
    xdg.configFile = {
      "niri/config.kdl".text = niriConfig;
      "waybar/config.jsonc".source = ./config/.config/waybar/config.jsonc;
      "waybar/style.css".source = ./config/.config/waybar/style.css;
      "waybar/colors.css".text = waybarColors;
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
