{ pkgs, ... }:
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = [
        pkgs.fcitx5-mellow-themes
        pkgs.qt6Packages.fcitx5-chinese-addons
      ];
      settings = {
        addons = {
          classicui.globalSection = {
            Theme = "mellow-graphite";
            DarkTheme = "mellow-graphite-dark";
            UseDarkTheme = "True";
          };
          pinyin.globalSection = {
            FirstRun = "False";
            FuzzyPinyin = "True";
            CloudPinyin = "False";
          };
        };
        inputMethod = {
          "Groups/0" = {
            Name = "Default";
            "Default Layout" = "us";
            DefaultIM = "keyboard-us";
          };
          "Groups/0/Items/0".Name = "keyboard-us";
          "Groups/0/Items/1".Name = "pinyin";
        };
        globalOptions = {
          "Hotkey/TriggerKeys"."0" = "Control+space";
          "Hotkey/AltTriggerKeys"."0" = "VoidSymbol";
          "Hotkey/EnumerateGroupForwardKeys"."0" = "VoidSymbol";
        };
      };
      ignoreUserConfig = true;
    };
  };
}
