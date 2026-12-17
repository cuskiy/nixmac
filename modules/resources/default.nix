{ lib, pkgs, ... }:
let
  # Same relative path in the repository and in ~/.config.
  xdgConfigFile = file: [
    "d %h/.config/${builtins.dirOf file} 0700 - - -"
    "L+ %h/.config/${file} - - - - ${./. + "/${file}"}"
  ];

in
{
  environment.etc = {
    "sway/config.d/nixos.conf".source = ./sway/config.d/nixos.conf;
    # Wallpaper: "夏至に溶ける空" by Rune Xiao
    # Source: https://www.pixiv.net/artworks/146300006
    # Copyright © Rune Xiao. All rights reserved.
    "wallpaper.png".source = ./wallpaper.png;
  };

  systemd.user.tmpfiles.rules =
    lib.concatMap xdgConfigFile [
      "foot/foot.ini"
      "fuzzel/fuzzel.ini"
      "git/config"
      "gtk-3.0/settings.ini"
      "gtk-4.0/settings.ini"
      "mako/config"
      "sway/config"
      "swaylock/config"
    ]
    ++ [
      "L+ %h/.tmux.conf - - - - ${./tmux/tmux.conf}"

      "L+ %h/Music/midi.sh 0755 - - - ${pkgs.midi}/bin/midi"
    ];
}
