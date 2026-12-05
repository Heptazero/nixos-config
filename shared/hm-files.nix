# shared/hm-files.nix — 把模块 scripts/ 目录树映射成 home.file 属性集
#
# 规则：modules/<x>/scripts/<相对路径>  →  ~/.local/bin/<相对路径>
# 所有落地的脚本都标 executable，不用逐个写。
{ lib }:
let
  walk = root: rel:
    let
      dir = if rel == "" then root else "${root}/${rel}";
      prefix = if rel == "" then "" else "${rel}/";
      entries = builtins.readDir dir;
    in
    lib.concatMapAttrs
      (entry: type:
        if type == "directory" then
          walk root (if rel == "" then entry else "${rel}/${entry}")
        else if type == "regular" then {
          ".local/bin/${prefix}${entry}" = {
            source = "${dir}/${entry}";
            executable = true;
          };
        } else { })
      entries;
in
{
  binFrom = dir: walk (toString dir) "";
}
