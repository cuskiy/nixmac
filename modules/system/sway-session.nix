{ lib, pkgs, ... }:
{
  security.pam.services = {
    greetd.enableGnomeKeyring = true;
    swaylock = { };
  };

  services = {
    greetd = {
      enable = true;
      settings =
        let
          session = {
            command = "${pkgs.sway}/bin/sway";
            user = "cuskiy";
          };
        in
        {
          initial_session = session;
          default_session = session;
        };
    };
    graphical-desktop.enable = true;
    xserver.desktopManager.runXdgAutostartIfNone = true;
  };

  xdg.portal = {
    enable = true;
    wlr.enable = true;
    extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    config.sway = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.ScreenCast" = "wlr";
      "org.freedesktop.impl.portal.Screenshot" = "wlr";
      "org.freedesktop.impl.portal.Inhibit" = "none";
    };
  };

  systemd.user.services.polkit-soteria = {
    wantedBy = lib.mkForce [ "sway-session.target" ];
    wants = lib.mkForce [ ];
    after = lib.mkForce [ "sway-session.target" ];
  };

  systemd.user.targets.sway-session = {
    description = "sway compositor session";
    documentation = [ "man:systemd.special(7)" ];
    bindsTo = [ "graphical-session.target" ];
    wants = [ "graphical-session-pre.target" ];
    after = [ "graphical-session-pre.target" ];
  };
}
