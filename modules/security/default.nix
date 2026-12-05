# Module: security — SSH 远程访问
{ config, pkgs, lib, ... }:
{
  services.openssh.enable = true;
  services.openssh.settings.PasswordAuthentication = true;
  networking.firewall.allowedTCPPorts = [ 22 ];
}
