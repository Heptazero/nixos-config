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

  # 顶栏配色。waybar 跑的是 GTK3 的 CSS，它**不支持** CSS 变量（var()/:root），
  # 只认 GTK 自己的 @define-color + @名字。这条 14:45 踩过：写 :root 会让 waybar 直接退出。
  #
  # 只有 3 个颜色：灰（常态）· 品红（活动）· 红（异常）。多一个都不给。
  waybarColors = ''
    /* 由 shared/palette.nix 生成，不要手改 */
    @define-color bar_bg ${rgba palette.night "0.94"};
    @define-color chip_bg ${rgba palette.night-fg "0.07"};
    @define-color tooltip_bg ${rgba palette.night-alt "0.98"};
    @define-color line ${rgba palette.night-fg "0.12"};
    @define-color fg #${palette.night-fg};
    @define-color fg_dim #${palette.night-dim};
    @define-color accent #${palette.accent};
    @define-color on_accent #${palette.white};
    @define-color alert #${palette.night-hue.red};
  '';

  # niri 的 KDL 没有 import，只能在求值期把 @占位符@ 换掉。
  # @polkit-agent@ 必须是完整 store 路径：polkit_gnome 只把程序装在 libexec/，
  # 不进 PATH，所以写命令名会「找不到命令」直接失败（静默，看不出来）。
  niriConfig = builtins.replaceStrings
    [ "@accent@" "@fg-dim@" "@urgent@" "@shadow@" "@polkit-agent@" ]
    [ "#${palette.accent}" "#${palette.fg-dim}" "#${palette.urgent}" (rgba palette.fg-strong "0.35") "${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1" ]
    (builtins.readFile ./config/.config/niri/config.kdl);

  # 快捷键热图的配色。热图是浅色页面（不用夜间模式），
  # 所以取 palette 的浅色那套。颜色只在这里出现一次 —— keys 脚本本身不写 hex，
  # 它把这份文件原样嵌进 HTML。
  rgbOf = c: "${toString (hex2int (builtins.substring 0 2 c))},"
          + "${toString (hex2int (builtins.substring 2 2 c))},"
          + "${toString (hex2int (builtins.substring 4 2 c))}";
  keysTheme = ''
    /* 由 shared/palette.nix 生成，不要手改 */
    :root{
      --bg: #${palette.bg};
      --card: #${palette.bg-bright};
      --line: #${palette.border};
      --fg: #${palette.fg};
      --dim: #${palette.fg-dim};
      --sel: #${palette.accent-alt-deep};
      --on-hot: #${palette.on-accent};
      --hot: ${rgbOf palette.accent};
      --cool: ${rgbOf palette.accent-alt};
    }
  '';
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
    xdg.dataFile."keys/theme.css".text = keysTheme;

    # 动作清单是「人写的声明」，不是软件生成的状态 —— 所以必须进仓库，
    # 否则重装后 ~/.local/share 一清空，act --list 就什么都不认得了。
    xdg.dataFile = {
      "actions/registry.tsv".source = ./docs/actions-registry.tsv;
      "actions/README.md".source = ./docs/actions-readme.md;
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

    # 授权弹窗的「询问方」。polkitd 判定「需要用户确认」之后，
    # 得有程序去弹那个窗口；没有它，提权的 GUI 操作会静默失败。
    # 由 niri 的 spawn-at-startup 拉起（见 config.kdl）。
    polkit_gnome

    cliphist      # 剪贴板历史，wl-paste --watch 往里存，Mod+V 调出
    imv           # 看图（Wayland 原生，键盘操作）
    mpv           # 视频
  ];

  # 双击什么文件用什么程序打开。不设的话文件管理器只能猜，
  # 经常出现「双击图片没反应」——不是坏了，是没人告诉它用谁开。
  home-manager.users.heptazero.xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "image/png" = "imv.desktop";
      "image/jpeg" = "imv.desktop";
      "image/gif" = "imv.desktop";
      "image/webp" = "imv.desktop";
      "image/bmp" = "imv.desktop";
      "image/svg+xml" = "imv.desktop";
      "video/mp4" = "mpv.desktop";
      "video/webm" = "mpv.desktop";
      "video/x-matroska" = "mpv.desktop";
      "video/quicktime" = "mpv.desktop";
    };
  };
}
