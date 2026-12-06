# Module: passwords — 密码管理器（Bitwarden）
#
# 密码库不在本机：Bitwarden 云端存的是端到端加密的密文，
# 本机只装客户端。这样做的好处是「换浏览器、换设备都不用重录」，
# 也不再依赖某个浏览器自带的密码存储。
#
# 注意：浏览器插件没法用 Nix 声明（要从扩展商店装），装好客户端后再手动加。
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    bitwarden-desktop   # 独立界面，不依赖任何浏览器；插件和它共用同一个库
  ];
}
