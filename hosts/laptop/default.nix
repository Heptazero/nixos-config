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
    ../../modules/storage
    ../../modules/security
    ../../modules/desktop
    ../../modules/terminal
    ../../modules/browser
    ../../modules/translate
    ../../modules/screenshot
    ../../modules/transfer
    ../../modules/boards
  ];
}
