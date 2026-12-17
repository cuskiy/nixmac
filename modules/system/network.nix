{
  networking = {
    firewall.enable = false;
    nftables = {
      enable = true;
      ruleset = ''
        table inet filter {
          chain rpfilter {
            type filter hook prerouting priority raw; policy accept;
            iifname "lo" accept
            meta nfproto ipv6 ip6 saddr :: accept
            fib saddr . iif oif missing drop
          }

          chain input {
            type filter hook input priority filter; policy drop;
            ct state vmap { invalid : drop, established : accept, related : accept }

            iifname "lo" accept

            icmp type { echo-request, destination-unreachable, time-exceeded } accept
            icmpv6 type != { nd-redirect, 139 } accept

            meta nfproto ipv4 udp sport 67 udp dport 68 accept
            ip6 daddr fe80::/64 udp dport 546 accept
          }

          chain forward {
            type filter hook forward priority filter; policy drop;
          }

          chain output {
            type filter hook output priority filter; policy accept;
            oifname "lo" accept
            ct state invalid drop
          }
        }
      '';
    };
    hostName = "mac";
    nameservers = [
      "223.5.5.5"
      "1.1.1.1"
    ];
    useDHCP = false;
    wireless.iwd.enable = true;
  };
  systemd.network = {
    config.networkConfig.ManageForeignRoutingPolicyRules = false;
    enable = true;
    networks = {
      "10-wlan0" = {
        name = "wlan0";
        DHCP = "yes";
        dhcpV4Config.RouteMetric = 2048;
        ipv6AcceptRAConfig.RouteMetric = 2048;
      };
    };
  };
}
