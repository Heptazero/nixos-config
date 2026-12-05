# Module: input-method — 中文输入法
{ config, pkgs, lib, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
in
{
  home-manager.users.heptazero.home.file = hmFiles.binFrom ./scripts;

  i18n.inputMethod = {
    type = "fcitx5";
    enable = true;
    fcitx5.addons = with pkgs; [
      kdePackages.fcitx5-configtool
      fcitx5-rime
    ];
  };

  environment.variables = {
    GTK_IM_MODULE = "fcitx";
    QT_IM_MODULE = "fcitx";
    XMODIFIERS = "@im=fcitx";
  };

  # 输入法改错学习：读 fcitx5 的按键日志，输出到 ~/.local/share/rime-corrector
  systemd.user.services.rime-corrector = {
    description = "Rime corrector - learn typo corrections from fcitx5 key trace";
    wantedBy = [ "default.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "app-org.fcitx.Fcitx5@autostart.service" ];
    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.nodejs-slim}/bin/node %h/.local/bin/rime-corrector.js";
      Restart = "always";
      RestartSec = 3;
    };
  };
}
