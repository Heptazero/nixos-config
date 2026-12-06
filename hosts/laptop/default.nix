# Host: laptop
{ ... }:
{
  networking.hostName = "nixos-study";

  imports = [
    ./hardware-configuration.nix

    # 底座
    ../../modules/core

    # 能力
    ../../modules/network
    ../../modules/audio
    ../../modules/input-method
    # ../../modules/storage   # samba 共享：指向不存在的 ~/shared，且对局域网开放端口，暂不启用
    ../../modules/security
    ../../modules/desktop
    ../../modules/terminal
    ../../modules/browser
    ../../modules/passwords
    ../../modules/translate
    ../../modules/screenshot
    ../../modules/transfer
    ../../modules/boards
    ../../modules/ai
  ];
}
