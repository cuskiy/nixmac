{ pkgs, ... }:
{
  nix = {
    package = pkgs.nixVersions.latest;
    channel.enable = false;
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      extra-substituters = [
        "https://cuskiy.cachix.org"
      ];
      extra-trusted-public-keys = [
        "cuskiy.cachix.org-1:lvYOG5dv19Xqamz3UmrrsQmZtxpM5DfxJrqNJFPyf0A="
      ];
      trusted-users = [
        "root"
        "cuskiy"
      ];
    };
  };
}
