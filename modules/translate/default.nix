# Module: translate — 浏览器 + 划词/命令行翻译
{ pkgs, lib, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
in
{
  home-manager.users.heptazero.home.file = hmFiles.binFrom ./scripts;

  environment.systemPackages = with pkgs; [
    microsoft-edge    # Edge 浏览器（unfree）
    crow-translate    # 划词 / 快捷键翻译 GUI
    translate-shell   # 命令行 trans
  ];

  # 划词翻译：监听 primary selection，弹 fuzzel 显示译文
  systemd.user.services.huaci-translate = {
    description = "Huaci translate (select text -> translate -> fuzzel popup)";
    wantedBy = [ "default.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.bash}/bin/bash %h/.local/bin/huaci-translate.sh";
      Restart = "always";
      RestartSec = 3;
    };
  };
}
