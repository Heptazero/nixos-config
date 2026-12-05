# Module: browser — Zen 浏览器
# Zen 不在 nixpkgs 里，它的版本由 flake.nix 的 zen-browser input 锁定
{ pkgs, zenBrowser, ... }:
{
  environment.systemPackages = [
    zenBrowser.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
