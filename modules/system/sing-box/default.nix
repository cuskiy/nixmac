{
  config,
  pkgs,
  lib,
  ...
}:

let
  subscriptionFile = "/home/cuskiy/Others/sing-box/config.json";
  baseConfig = pkgs.writeText "sing-box-base.json" (
    lib.generators.toJSON { } {
      log = {
        level = "warn";
        timestamp = true;
      };

      dns = {
        servers = [
          {
            type = "udp";
            tag = "dns-direct";
            server = "223.5.5.5";
          }
          {
            type = "https";
            tag = "dns-remote";
            server = "dns.google";
            domain_resolver = "dns-direct";
            detour = "proxy";
          }
        ];

        rules = [
          {
            clash_mode = "direct";
            action = "route";
            server = "dns-direct";
          }
          {
            clash_mode = "global";
            action = "route";
            server = "dns-remote";
          }
          {
            domain_suffix = [ "app.openscale.so" ];
            action = "route";
            server = "dns-remote";
          }
          {
            rule_set = "geosite-cn";
            action = "route";
            server = "dns-direct";
          }
        ];

        final = "dns-remote";
      };

      inbounds = [
        {
          type = "tun";
          tag = "tun-in";
          address = [
            "172.19.0.1/30"
            "fdfe:dcba:9876::1/126"
          ];
          auto_route = true;
          auto_redirect = true;
          strict_route = true;
        }
      ];

      outbounds = [
        {
          type = "selector";
          tag = "proxy";
          outbounds = [
            "select"
            "direct"
          ];
          default = "select";
        }
      ];

      route = {
        rules = [
          { action = "sniff"; }
          {
            protocol = "dns";
            action = "hijack-dns";
          }
          {
            clash_mode = "direct";
            action = "route";
            outbound = "direct";
          }
          {
            clash_mode = "global";
            action = "route";
            outbound = "proxy";
          }
          {
            ip_is_private = true;
            action = "route";
            outbound = "direct";
          }
          {
            domain_suffix = [ "app.openscale.so" ];
            action = "route";
            outbound = "proxy";
          }
          {
            rule_set = "geosite-cn";
            action = "route";
            outbound = "direct";
          }
          {
            rule_set = "geoip-cn";
            action = "route";
            outbound = "direct";
          }
        ];

        rule_set = [
          {
            type = "local";
            tag = "geoip-cn";
            format = "binary";
            path = "${pkgs.sing-geoip}/share/sing-box/rule-set/geoip-cn.srs";
          }
          {
            type = "local";
            tag = "geosite-cn";
            format = "binary";
            path = "${pkgs.sing-geosite}/share/sing-box/rule-set/geosite-geolocation-cn.srs";
          }
        ];

        final = "proxy";
        auto_detect_interface = true;
        default_domain_resolver = "dns-direct";
      };

      experimental = {
        clash_api = {
          external_controller = "127.0.0.1:9090";
          external_ui = "${pkgs.metacubexd}";
          default_mode = "Rule";
          access_control_allow_origin = [ "http://127.0.0.1:9090" ];
        };

        cache_file = {
          enabled = true;
          path = "/var/lib/sing-box/cache.db";
          store_dns = true;
        };
      };
    }
  );

  preStart = pkgs.writeShellScript "sing-box-pre-start" ''
    set -euo pipefail
    ${pkgs.jq}/bin/jq -n \
      --slurpfile base ${baseConfig} \
      --slurpfile sub "$CREDENTIALS_DIRECTORY/sub" '
        [ $sub[0].outbounds[]
          | select(.type as $t
              | ["shadowsocks", "vmess", "vless", "trojan", "hysteria",
                 "hysteria2", "tuic", "shadowtls", "anytls", "naive"]
              | index($t) != null)
          | select(.tag)
        ] as $nodes_raw
        | ($nodes_raw | map(del(.domain_resolver))) as $nodes
        | [ $nodes[].server | strings | select(length > 0) ] as $servers
        | $base[0]
        # An empty domain list would make the bootstrap rule match every query.
        | if $servers == [] then . else
            .dns.rules = [{ domain: $servers, action: "route", server: "dns-direct" }] + .dns.rules
          end
        | .outbounds += [
            {
              type: "selector",
              tag: "select",
              outbounds: ($nodes | map(.tag) | if length == 0 then ["direct"] else . end),
              default: ($nodes[0].tag // "direct")
            },
            { type: "direct", tag: "direct" }
          ] + $nodes
      ' > "$RUNTIME_DIRECTORY/config.json.tmp"
    mv "$RUNTIME_DIRECTORY/config.json.tmp" "$RUNTIME_DIRECTORY/config.json"
  '';
in
{
  services.sing-box.enable = true;

  systemd.services.sing-box = {
    unitConfig.RequiresMountsFor = subscriptionFile;
    serviceConfig = {
      LoadCredential = "sub:${subscriptionFile}";
      ConfigurationDirectory = lib.mkForce null;
      ExecStart = lib.mkForce [
        ""
        "${config.services.sing-box.package}/bin/sing-box -D \${STATE_DIRECTORY} -C \${RUNTIME_DIRECTORY} run"
      ];
      ExecStartPre = [ "${preStart}" ];
    };
  };
}
