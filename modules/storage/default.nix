# Module: storage — 文件共享（samba）
{ config, pkgs, lib, ... }:
{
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
        "path" = "${config.users.users.heptazero.home}/shared";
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
}
