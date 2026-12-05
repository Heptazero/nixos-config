{ config, pkgs, ... }:

let
  # Zen Browser 不在 nixpkgs 中，用社区 flake；锁定到具体提交，保证可复现
  zen = builtins.getFlake "github:0xc000022070/zen-browser-flake/cbd51410b65db69661211cdd336d7021818b7279";
in
{
  imports = [ ./nixos-translate.nix ];

  # ========== 窗口管理器 / 桌面 ==========
  services.desktopManager.gnome.enable = true;

  # 精简 GNOME：保留桌面本体，去掉用不上的应用
  environment.gnome.excludePackages = with pkgs; [
    gnome-calendar      # 日历
    snapshot            # 相机
    gnome-characters    # 字符表
    gnome-clocks        # 时钟 / 闹钟
    gnome-contacts      # 通讯录
    simple-scan         # 扫描仪
    geary               # 邮件客户端
    gnome-maps          # 地图
    gnome-music         # 音乐
    decibels            # 音频播放
    showtime            # 视频播放
    gnome-weather       # 天气
    gnome-connections   # 远程桌面
    gnome-console       # GNOME 自带终端
    yelp                # 帮助
    epiphany            # GNOME 浏览器
    gnome-tour          # 新手导览
    gnome-color-manager # 色彩配置
  ];
  services.gnome.rygel.enable = false; # DLNA 媒体共享

  # niri：注册成登录会话 + 自动配置 portal / keyring / dbus
  programs.niri.enable = true;

  # LocalSend：局域网给手机 / Windows 传文件、发文字
  programs.localsend.enable = true;

  # 显示管理器
  services.displayManager.gdm.enable = true;
  services.displayManager.defaultSession = "niri";

  # ========== 网络 ==========
  networking.networkmanager.enable = true;
  networking.timeServers = [
    "time.windows.com"
    "0.nixos.pool.ntp.org"
    "1.nixos.pool.ntp.org"
  ];
  networking.firewall.allowedTCPPorts = [ 22 ];

  # 代理服务
  services.mihomo = {
    enable = true;
    configFile = "/etc/nixos/proxy.yaml";
  };

  # ========== 声音 ==========
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  # ========== SSH ==========
  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = true;

  # ========== Samba ==========
  services.samba = {
    enable = true;
    openFirewall = true;
    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "security" = "user";
        "guest ok" = "no";
      };
      nixos_config = {
        "path" = "/home/heptazero/shared";
        "browseable" = "yes";
        "read only" = "no";
        "guest ok" = "no";
        "create mask" = "0644";
        "directory mask" = "0755";
        "force user" = "heptazero";
        "valid users" = "heptazero";
      };
    };
  };

  # ========== 输入法 ==========
  i18n.inputMethod = {
    type = "fcitx5";
    enable = true;
    fcitx5.addons = with pkgs; [
      kdePackages.fcitx5-configtool
      fcitx5-rime
    ];
  };

  # ========== 字体 ==========
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    sarasa-gothic
    font-awesome
    nerd-fonts.jetbrains-mono
  ];

  # ========== 系统包 ==========
  environment.systemPackages = with pkgs; [
    # ---- 基础工具 ----
    neovim
    nom
    mihomo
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

    # ---- niri 桌面 ----
    waybar        # 顶栏
    alacritty     # 终端
    fuzzel        # 启动器
    mako          # 通知
    swaylock      # 锁屏
    wl-clipboard  # wl-copy / wl-paste
    grim          # 截图
    slurp         # 框选截图区域
    brightnessctl # 亮度键
    playerctl     # 媒体键
    pavucontrol   # 音量面板
    xwayland-satellite # X11 程序支持

    # ---- 浏览器 ----
    zen.packages.${pkgs.stdenv.hostPlatform.system}.default

    # ---- 终端工具 ----
    zellij        # 终端复用器：分屏 / 标签页 / 布局
    yazi          # 终端文件管理器
    lazygit       # 终端 Git 客户端
    fzf           # 模糊搜索
  ];

  # ========== 用户级 ==========
  users.defaultUserShell = pkgs.fish;

  programs.fish.enable = true;
  programs.fish.shellAliases = {
    nconf = "sudo nvim /etc/nixos/configuration.nix";
    nsw = "sudo nixos-rebuild switch --log-format internal-json |& nom";
  };

  # 环境变量
  environment.variables = {
    http_proxy = "http://127.0.0.1:7890";
    https_proxy = "http://127.0.0.1:7890";
    all_proxy = "socks5://127.0.0.1:7891";
    GTK_IM_MODULE = "fcitx";
    QT_IM_MODULE = "fcitx";
    XMODIFIERS = "@im=fcitx";
  };

  # Bash/Zsh 别名
  environment.shellAliases = {
    nconf = "sudo nvim /etc/nixos/configuration.nix";
    nsw = "sudo nixos-rebuild switch --log-format internal-json |& nom";
  };

}
