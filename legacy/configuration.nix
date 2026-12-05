{ config, pkgs, ... }:

let
  # Zen Browser 不在 nixpkgs 中，用社区 flake；锁定到具体提交，保证可复现
  zen = builtins.getFlake "github:0xc000022070/zen-browser-flake/cbd51410b65db69661211cdd336d7021818b7279";
in
{
  imports = [ ./hardware-configuration.nix ./nixos-translate.nix ];

  # ========== 系统级配置 ==========

  # 引导设置
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.supportedFilesystems = [ "ntfs" ];

  # 交换文件
  swapDevices = [{
    device = "/swapfile";
    size = 8192;
  }];

  # 系统基础设置
  networking.hostName = "nixos-study";
  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "zh_CN.UTF-8";
  documentation.man.generateCaches = false;
  # 不构建本地 NixOS 手册：store 被 GC 过，这个构建会报缺文件；网上看文档即可
  documentation.nixos.enable = false;

  # Nix 包管理
  nixpkgs.config.allowUnfree = true;
  nix.settings = {
    # 上海交大镜像最快最全，放最前；清华做备份；官方 cache 兜底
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

  # 窗口管理器
  # 注意：原来写的 programs.gnome.enable 在 nixpkgs 里不存在（无效选项），
  # 这正是之前 rebuild 和系统状态对不上的原因。正确写法是下面这个：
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
  # 自动安装 localsend 并放行 TCP/UDP 53317
  programs.localsend.enable = true;

  # 显示管理器
  services.displayManager.gdm.enable = true;
  services.displayManager.defaultSession = "niri";

  # 用户账号
  users.users.heptazero = {
    isNormalUser = true;
    description = "heptazero";
    extraGroups = [ "networkmanager" "wheel" "video" "audio" ];
  };

  # 网络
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

  # 声音服务
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  # SSH 服务
  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = true;

  # Samba 文件共享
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

  # 输入法框架
  i18n.inputMethod = {
    type = "fcitx5";
    enable = true;
    fcitx5.addons = with pkgs; [
      kdePackages.fcitx5-configtool
      fcitx5-rime
    ];
  };

  # 字体（系统级安装）
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    sarasa-gothic
    font-awesome
    nerd-fonts.jetbrains-mono
  ];

  # 系统包
  environment.systemPackages = with pkgs; [
    # ---- 原有 ----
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

    # ---- niri 桌面（阶段一）----
    # 对应你 ~/.config/niri/config.kdl 里已有的快捷键：
    waybar        # 顶栏（Mod+T 旁边那条）
    alacritty     # 终端（Mod+T）
    fuzzel        # 启动器（Mod+D）
    mako          # 通知
    swaylock      # 锁屏（Super+Alt+L）
    # 小工具
    wl-clipboard  # wl-copy / wl-paste
    grim          # 截图
    slurp         # 框选截图区域
    brightnessctl # 亮度键
    playerctl     # 媒体键
    pavucontrol   # 音量面板
    xwayland-satellite # 让 X11 程序（Obsidian / Edge）以后能跑

    # ---- 浏览器 ----
    zen.packages.${pkgs.stdenv.hostPlatform.system}.default # Zen Browser（Firefox 内核）

    # ---- 终端总控 ----
    zellij        # 终端复用器：分屏 / 标签页 / 布局
    yazi          # 终端文件管理器
    lazygit       # 终端 Git 客户端
    fzf           # 模糊搜索（配合 shell 用）
  ];

  # 系统版本
  system.stateVersion = "24.11";

  # --------------------------------------------

  # ========== 用户级配置 ==========

  # 默认 shell
  users.defaultUserShell = pkgs.fish;

  # Fish shell 配置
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
