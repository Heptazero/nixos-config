# Module: ai — AI 桌面/命令行工具
{ pkgs, lib, antigravity, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
in
{
  environment.systemPackages = with pkgs; [
    codex   # OpenAI Codex：终端 CLI 编码代理（Linux 可用）

    # Google Antigravity：官方桌面 App（社区 Nix 封装，flake input 引入）
    antigravity.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  # OpenAI Codex 桌面 App：官方 Linux 包的 Nix 封装，模块由 flake input 提供
  programs.codexDesktopLinux.enable = true;

  # ai 命令：把多个 AI CLI 收进一个入口（ai codex / ai dsh）
  home-manager.users.heptazero.home.file = hmFiles.binFrom ./scripts;
}
