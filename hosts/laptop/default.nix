# Host: laptop
{ ... }:
{
  imports = [
    ./hardware-configuration.nix
    # P2 开始逐个添加：../../modules/core, desktop, ...
  ];
}
