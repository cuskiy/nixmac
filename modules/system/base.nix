{ config, ... }:
{
  boot = {
    kernelParams = [
      "quiet"
      "splash"
    ];
    plymouth.enable = true;
    loader = {
      systemd-boot.enable = true;
      systemd-boot.configurationLimit = 10;
      timeout = 1;
    };
    tmp.useTmpfs = true;
    zswap.enable = true;
  };

  system = {
    etc.overlay = {
      enable = true;
      mutable = false;
    };
    nixos-init.enable = true;
    stateVersion = "27.05";
  };
  systemd.enableEmergencyMode = false;

  environment = {
    pathsToLink = [ "/share/fish" ];
    stub-ld.enable = false;
  };
  documentation.enable = false;
  i18n.defaultLocale = "C.UTF-8";
  time.timeZone = "UTC";

  security = {
    polkit.enable = true;
    soteria.enable = true;
  };

  services = {
    dbus.implementation = "broker";
    gnome = {
      gnome-keyring.enable = true;
      gcr-ssh-agent.enable = false;
    };
    gvfs.enable = true;
    pipewire = {
      enable = true;
      alsa.enable = true;
      pulse.enable = true;
    };
    udisks2.enable = true;
    userborn.enable = true;
  };
}
