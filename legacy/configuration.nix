{ config, pkgs, ... }:

let
  # Zen Browser 不在 nixpkgs 中，用社区 flake；锁定到具体提交，保证可复现
  zen = builtins.getFlake "github:0xc000022070/zen-browser-flake/cbd51410b65db69661211cdd336d7021818b7279";
in
{
  imports = [ ./nixos-translate.nix ];

  # ========== 本地传输 ==========
  # LocalSend：局域网给手机 / Windows 传文件、发文字
  programs.localsend.enable = true;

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

    # ---- 小工具（待分到 screenshot / audio / power）----
    grim          # 截图
    slurp         # 框选截图区域
    brightnessctl # 亮度键
    playerctl     # 媒体键
    pavucontrol   # 音量面板

    # ---- 浏览器 ----
    zen.packages.${pkgs.stdenv.hostPlatform.system}.default

    # ---- 终端工具 ----
    zellij        # 终端复用器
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
