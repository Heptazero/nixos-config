# Module: screenshot — 截图
# 脚本和 Print 键在 P5 归位
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    grim  # 截图
    slurp # 框选区域
  ];
}
