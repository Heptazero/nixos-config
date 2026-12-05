# Module: ai — AI 桌面/命令行工具
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    chatgpt   # OpenAI 桌面 App（ChatGPT + Codex 合一）
    # codex   # 终端 CLI 编码代理（要的话取消注释）
  ];
}
