# Host: laptop
{ ... }:
{
  networking.hostName = "nixos-study";

  imports = [
    ./hardware-configuration.nix
    ../../modules/core
    ../../modules/desktop
    # 迁移期：其余能力还留在 legacy，逐个拆走后逐步移除
    ../../legacy/configuration.nix
  ];
}
