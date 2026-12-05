# Module: browser — Zen 浏览器
{ config, pkgs, lib, ... }:
let
  # TODO: 等上 flake 后改成 input；现在先用 getFlake 锁提交
  zen = builtins.getFlake "github:0xc000022070/zen-browser-flake/cbd51410b65db69661211cdd336d7021818b7279";
in
{
  environment.systemPackages = [
    zen.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
