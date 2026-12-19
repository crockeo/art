{
  inputs = {
    flake-utils.url = "github:numtide/flake-utils";
    nixpkgs.url = "nixpkgs/nixos-26.05";
    zig-flake = {
      url = "github:silversquirl/zig-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zls = {
      url = "github:zigtools/zls";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        zig-flake.follows = "zig-flake";
      };
    };
  };

  outputs = { self, flake-utils, nixpkgs, zig-flake, zls }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
        {
          devShells.default = pkgs.mkShellNoCC {
            packages = [
              pkgs.apple-sdk
              zig-flake.packages.${system}.zig_0_17_1
              zls.packages.${system}.zls
            ];
            shellHook = ''
              unset NIX_CFLAGS_COMPILE NIX_LDFLAGS
              export DEVELOPER_DIR=${pkgs.apple-sdk}
              export SDKROOT=${pkgs.apple-sdk.sdkroot}
            '';
          };
        });
}
