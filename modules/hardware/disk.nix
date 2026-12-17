{ lib, ... }:
let
  encrypted = "/dev/mapper/encrypted";
  dataOptions = [
    "noatime"
    "compress-force=zstd:3"
    "discard=async"
  ];
in
{
  hardware.enableRedistributableFirmware = lib.mkDefault true;

  boot = {
    kernelModules = [ ];
    extraModulePackages = [ ];
    initrd = {
      availableKernelModules = [ "usb_storage" ];
      kernelModules = [ ];
      luks.devices.encrypted = {
        device = "/dev/disk/by-uuid/3fb6bfa3-bfdf-4485-bde4-936b631be6a9";
        allowDiscards = true;
      };
    };
  };

  fileSystems = {
    "/" = {
      device = "none";
      fsType = "tmpfs";
      options = [
        "defaults"
        "mode=755"
        "nodev"
        "nosuid"
        "size=2G"
      ];
    };

    "/nix" = {
      device = encrypted;
      fsType = "btrfs";
      options = [ "subvol=nix" ] ++ dataOptions;
    };

    "/persist" = {
      device = encrypted;
      fsType = "btrfs";
      options = [ "subvol=persist" ] ++ dataOptions;
      neededForBoot = true;
    };

    # Compression mount options are shared across Btrfs subvolumes. NixOS
    # uses `btrfs filesystem mkswapfile` to create a NOCOW swapfile here.
    "/swap" = {
      device = encrypted;
      fsType = "btrfs";
      options = [
        "subvol=swap"
        "noatime"
      ];
      neededForBoot = true;
    };

    "/boot" = {
      device = "/dev/disk/by-uuid/3FE6-1719";
      fsType = "vfat";
      options = [
        "fmask=0077"
        "dmask=0077"
      ];
    };
  };

  swapDevices = [
    {
      device = "/swap/swapfile";
      size = 16 * 1024;
    }
  ];

  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";

  services.fstrim = {
    enable = true;
    interval = "weekly";
  };
}
