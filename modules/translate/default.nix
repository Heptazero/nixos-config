# Module: translate — 浏览器 + 划词/命令行翻译
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    microsoft-edge    # Edge 浏览器（unfree）
    crow-translate    # 划词 / 快捷键翻译 GUI
    translate-shell   # 命令行 trans
  ];
}
