# Module: audio — 声音
{ config, pkgs, lib, ... }:
{
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = true;
  };

  environment.systemPackages = with pkgs; [
    playerctl   # 媒体键
    pavucontrol # 音量面板
  ];
}
