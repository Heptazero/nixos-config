# Module: ai — AI 桌面/命令行工具
{ pkgs, lib, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
in
{
  environment.systemPackages = with pkgs; [
    codex   # OpenAI Codex：终端 CLI 编码代理（Linux 可用）
    # chatgpt  # 注意：stable 25.11 里这个包只支持 macOS（meta.platforms = darwin），Linux 上装不了
  ];

  # ai 命令：把多个 AI CLI 收进一个入口（ai codex / ai dsh）
  home-manager.users.heptazero.home.file = hmFiles.binFrom ./scripts;
}
