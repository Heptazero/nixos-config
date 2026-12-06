{
  description = "heptazero 的 NixOS 配置";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/a4bf06618f0b5ee50f14ed8f0da77d34ecc19160";

    home-manager = {
      url = "github:nix-community/home-manager/release-25.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Zen 浏览器：原来写在 browser 模块里用 builtins.getFlake，现在改成 input
    zen-browser.url = "github:0xc000022070/zen-browser-flake/cbd51410b65db69661211cdd336d7021818b7279";

    # Codex 桌面 App：官方 Linux .deb 的 Nix 封装（含 nixosModule）
    # 注意：它要求新 nixpkgs（用了顶层 libX11，25.11 里只有 xorg.libX11），
    # 所以不跟随我们的 nixpkgs，让它自带 unstable —— 只影响这一个 app 的闭包
    codex-desktop-linux.url = "github:ilysenko/codex-desktop-linux";

    # Google Antigravity 桌面 App：官方安装包的社区封装
    antigravity = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, zen-browser, codex-desktop-linux, antigravity, ... }:
  {
    nixosConfigurations.laptop = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";

      specialArgs = { zenBrowser = zen-browser; inherit antigravity; };

      modules = [
        ./hosts/laptop

        codex-desktop-linux.nixosModules.default

        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          # 旧 apply.sh 留下的同名软链先备份成 .hm-backup，再换成 store 链接
          home-manager.backupFileExtension = "hm-backup";
          home-manager.users.heptazero.home.stateVersion = "24.11";
        }
      ];
    };
  };
}
