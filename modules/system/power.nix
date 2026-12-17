{
  services = {
    upower.enable = true;
    logind.settings.Login = {
      HandlePowerKey = "sleep";
      HandleLidSwitch = "lock";
    };
    auto-cpufreq = {
      enable = true;
      settings = {
        battery = {
          governor = "powersave";
          turbo = "never";
        };

        charger = {
          governor = "performance";
          turbo = "auto";
        };
      };
    };
  };
}
