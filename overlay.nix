final: prev:
(prev.lib.packagesFromDirectoryRecursive {
  inherit (final) callPackage;
  directory = ./pkgs;
})
// {
  sway = prev.sway.override {
    withGtkWrapper = true;
    enableXWayland = false;
    isNixOS = true;
  };
}
