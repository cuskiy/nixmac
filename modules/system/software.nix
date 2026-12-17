{ pkgs, ... }:
let
  configuredVim = pkgs.vim.customize {
    vimrcConfig = {
      packages.vim.start = [
        pkgs.vimPlugins.vim-lsp
        pkgs.vimPlugins.asyncomplete-vim
        pkgs.vimPlugins.asyncomplete-lsp-vim
      ];
      customRC = builtins.readFile ../resources/vim/vimrc;
    };
  };
in
{
  imports = [ ./sing-box ];
  users.users.cuskiy.packages = [
    # custom scripts
    pkgs.cliphist-fuzzel
    pkgs.keepassxc-fuzzel
    pkgs.screenshot-helper
    pkgs.swaybar-refresh
    pkgs.swaybar-status

    # themes
    pkgs.adw-gtk3
    pkgs.adwaita-icon-theme
    pkgs.bibata-cursors
    pkgs.papirus-icon-theme

    pkgs.inkscape
    pkgs.amberol
    pkgs.librewolf
    pkgs.foot
    pkgs.fuzzel
    pkgs.grim
    pkgs.cliphist
    pkgs.sway
    pkgs.swaybg
    pkgs.mako
    pkgs.keepassxc
    pkgs.pinentry-qt
    pkgs.slurp
    pkgs.swayidle
    pkgs.swaylock
    pkgs.brightnessctl
    configuredVim

    pkgs.direnv
    pkgs.git
    pkgs.gnupg
    pkgs.just
    pkgs.libnotify
    pkgs.librsvg
    pkgs.nh
    pkgs.nil
    pkgs.nix-direnv
    pkgs.openssh
    pkgs.playerctl
    pkgs.rsync
    pkgs.tmux
    pkgs.wl-clipboard
  ];
}
