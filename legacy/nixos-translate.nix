{ pkgs, ... }:

{
  # ===== 翻译工具（独立模块，不影响 configuration.nix 的其他内容）=====
  environment.systemPackages = with pkgs; [
    crow-translate    # 划词 / 快捷键翻译 GUI
    translate-shell   # 命令行 trans
  ];
}
