# Module: boards — 自建看板（8098 文件 / 8099 会话）
#
# 两个服务都在 ~/.local/bin，由 apply.sh 软链进仓库版本。
# 路径两条规矩：
#   - node 路径交给 Nix 代入（不在脚本/单元里写死 /nix/store/...）
#   - 家目录交给 systemd 的 %h（不在单元里写死 /home/<用户名>）
{ pkgs, lib, ... }:
let
  hmFiles = import ../../shared/hm-files.nix { inherit lib; };
  node = "${pkgs.nodejs-slim}/bin/node";
  board = desc: script: {
    description = desc;
    wantedBy = [ "default.target" ];
    serviceConfig = {
      Environment = [ "PATH=/run/current-system/sw/bin" ];
      ExecStart = "${node} %h/.local/bin/${script}";
      Restart = "always";
      RestartSec = 2;
    };
  };
in
{
  # node 进系统：既给服务用，也让 nix store 里的解释器不被 GC 掉
  environment.systemPackages = [ pkgs.nodejs-slim ];

  # 用户级文件：脚本进 ~/.local/bin，桌面入口进 ~/.local/share/applications
  home-manager.users.heptazero = {
    xdg.dataFile = {
      "applications/fileboard.desktop".source = ./config/.local/share/applications/fileboard.desktop;
      "applications/session-board.desktop".source = ./config/.local/share/applications/session-board.desktop;
    };
    home.file = hmFiles.binFrom ./scripts;
  };

  systemd.user.services = {
    fileboard = board "文件看板 (file browser)" "fileboard.js";
    session-board = board "会话看板 (session activity board)" "session-board.js";
  };
}
