# 这台 Mac 的 Nix 接入方案

记录于 2026-12-08。仓库检查基于 `main` 的 `c4d5474`。这是接入方案，目前尚未安装 Nix 或启用 nix-darwin。

## 现有环境

- Apple Silicon（`arm64`），macOS 26.5.1。
- 现有账号为 `heptazero`，家目录为 `/Users/heptazero`。登录 shell 是 Homebrew 的 `/opt/homebrew/bin/fish`，已有 `~/.config/fish/config.fish` 和 `~/.local/bin`。
- 检查时未发现 Nix、nix-darwin 或 Home Manager 的可执行文件，也未发现 `/nix`。已在这台 Mac 上用样例跑通仓库里的 `mdview` 和 `mdpage`。这次试跑使用了 macOS 自带工具，Home Manager 安装结果待验证。

## 接入范围

| 配置 | 做法 |
| --- | --- |
| Mac 入口 | 新增 `hosts/mac/default.nix`，由 `darwinConfigurations.mac` 调用。目标平台为 `aarch64-darwin`，接入现有用户和家目录。首次安装 Nix 时配置其所需的存储和守护进程。 |
| 共享 Home Manager 配置 | 把 fish 配置和提示符、Alacritty 和 bat 配置，以及两端都能运行的脚本定义抽到一份 `home/` 模块，由 Linux 和 Mac 共同 import。终端配色继续从 `shared/palette.nix` 生成。 |
| Mac 上的程序 | 第一阶段保留 Homebrew fish 作为登录 shell。导入共享配置前，检查现有 fish 初始化逻辑并保留本机需要的设置，为原配置文件留备份。bat 和 Alacritty 可以由 Nix 提供。仓库锁定的 Nixpkgs 有 Darwin 版 `Alacritty.app` 打包定义。 |
| 脚本 | 先纳入 `mdview` 和 `mdpage`。逐个检查其他脚本的依赖和目标文件，例如 `logs` 调用 `journalctl`，`where` 查询 niri，`manual` 依赖 Linux 桌面脚本 `pop`。 |
| Linux 专用配置 | Linux 专用的 Home Manager 声明归入 `home/` 下的 Linux 模块。niri、Waybar、systemd 和现有系统服务由 NixOS 侧接入。Mac 侧现有 Homebrew 和 GUI 应用照常维护，本次接入范围内无 Homebrew cask。 |

[现有终端模块](../modules/terminal/default.nix) · [脚本安装规则](../shared/hm-files.nix) · [锁定版本的 Alacritty 打包定义](https://github.com/NixOS/nixpkgs/blob/a4bf06618f0b5ee50f14ed8f0da77d34ecc19160/pkgs/by-name/al/alacritty/package.nix) · [Home Manager 的 nix-darwin 集成](https://nix-community.github.io/home-manager/nix-flakes/nix-darwin.html)

## 实施与验收

1. **记录 laptop 基线。** 在原 NixOS 环境，用改动前的提交和锁文件构建 `nixosConfigurations.laptop.config.system.build.toplevel`，保存 `--print-out-paths` 输出。基线取自同一台 NixOS 上的实际构建。
2. **抽出 Home Manager 声明。** 保留 Linux 已生效的包列表、状态版本、文件目标、权限及生成文本。抽取完成后重复构建，比较完整 store 路径。若有差异，先比较 Home Manager 的 `activationPackage.drvPath` 和顶层 `drvPath`，再定位变化的生成文件或依赖。
3. **收口颜色。** 扫描 palette 以外的受版本控制文件，检查 CSS、KDL、脚本和文档，也检查语法允许不带井号的颜色。当前已发现两个看板脚本和 niri 注释含十六进制颜色。它们参与 laptop 的部署输入，收口时需要核对生成内容、文件名和执行位，并重跑路径比较。
4. **接入 Mac flake 输出。** 添加与锁定的 Nixpkgs 和 Home Manager 兼容的 nix-darwin 输入，检查 `flake.lock` 差异，确认现有 Linux 输入的锁定版本及依赖关联保持原样。用 `nix eval --raw .#darwinConfigurations.mac.system.drvPath` 显式求值 Mac 输出，再重复 laptop 构建验收。
5. **在 Apple Silicon Mac 上验证。** 安装 Nix 后，先用 `nix build --no-link .#darwinConfigurations.mac.system` 验证原生构建。首次按仓库锁定的 nix-darwin 入口激活，之后通过 `sudo darwin-rebuild switch --flake .#mac` 应用。激活后新开终端检查 fish、PATH、bat、脚本和备份文件，再从 Finder 启动 Alacritty 检查配置、配色及 Nerd Font 字形。原生构建可放在 Apple Silicon runner 上，真实账号的文件冲突、登录环境和 GUI 表现需要在目标 Mac 上确认。

### laptop 的硬性门槛

在同一台 NixOS 上，用两个检出目录分别构建。将示例中的路径替换为改动前和改动后的检出目录，确保待验收的新文件已纳入 Git。

```sh
set -eu
before=/path/to/nixos-config-before
after=/path/to/nixos-config-after
target=nixosConfigurations.laptop.config.system.build.toplevel

before_out=$(nix build --no-link --no-write-lock-file --print-out-paths "$before#$target")
after_out=$(nix build --no-link --no-write-lock-file --print-out-paths "$after#$target")

printf 'before %s\nafter  %s\n' "$before_out" "$after_out"
test -n "$before_out"
test "$before_out" = "$after_out"
```

最后一条命令成功才满足 store 路径完全一致的要求。

[Nix 构建命令](https://nix.dev/manual/nix/2.27/command-ref/new-cli/nix3-build.html) · [nix-darwin 安装与激活](https://github.com/nix-darwin/nix-darwin#getting-started)
