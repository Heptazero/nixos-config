# Module: network — 网络 + 代理
{ config, pkgs, lib, ... }:
{
  networking.networkmanager.enable = true;
  networking.timeServers = [
    "time.windows.com"
    "0.nixos.pool.ntp.org"
    "1.nixos.pool.ntp.org"
  ];

  # 代理服务
  services.mihomo = {
    enable = true;
    configFile = "/etc/nixos/proxy.yaml";
  };

  environment.variables = {
    http_proxy = "http://127.0.0.1:7890";
    https_proxy = "http://127.0.0.1:7890";
    all_proxy = "socks5://127.0.0.1:7891";
  };
}
