{ pkgs, ... }:
let
  subscriptionFile = "/home/cuskiy/Others/mesl-clash.yaml";

  preStart = pkgs.writeShellScript "mihomo-pre-start" ''
    ' "$CREDENTIALS_DIRECTORY/sub" > "$RUNTIME_DIRECTORY/config.yaml"
  '';
in
{
  systemd.services.mihomo = {
    description = "mihomo (clash-meta) proxy service";
    documentation = [ "https://wiki.metacubex.one/" ];
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    unitConfig.RequiresMountsFor = subscriptionFile;

    serviceConfig = {
      LoadCredential = "sub:${subscriptionFile}";
      RuntimeDirectory = "mihomo";
      StateDirectory = "mihomo";
      ExecStartPre = [ "${preStart}" ];
      ExecStart = "${pkgs.clash-meta}/bin/clash-meta -d /var/lib/mihomo -f /run/mihomo/config.yaml";
      AmbientCapabilities = [
        "CAP_NET_ADMIN"
        "CAP_NET_RAW"
      ];
      CapabilityBoundingSet = [
        "CAP_NET_ADMIN"
        "CAP_NET_RAW"
      ];
      Restart = "on-failure";
      RestartSec = 3;
    };
  };
}
