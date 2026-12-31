{
  description = "pixma-ts3300 dev shell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      forAllSystems = nixpkgs.lib.genAttrs [
        "x86_64-linux"
        "aarch64-linux"
      ];
    in
    {
      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            packages = [
              pkgs.nmap
              pkgs.net-snmp
              pkgs.cups
              pkgs.curl
              pkgs.openssl
              pkgs.tcpdump
              pkgs.python3
              pkgs.gcc
              pkgs.iproute2
              pkgs.util-linux
            ];
            CNIJ_SRC = "${pkgs.cnijfilter2.src}";
            LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath [ pkgs.stdenv.cc.cc.lib ];
          };
        }
      );
    };
}
