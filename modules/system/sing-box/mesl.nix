{
  config,
  pkgs,
  lib,
  ...
}:

# Provider-agnostic sing-box setup.
#
# Ownership model
# ===============
#
# OURS (nix). Everything we own is prefixed `my-`, so it can never clash with a
# tag a subscription invents.
#   - log, inbounds (TUN), experimental (Clash API + cache file)
#   - route.auto_detect_interface
#   - `my-*` outbounds / DNS servers: defaults used when the subscription does
#     not provide the corresponding field
#   - hard bypasses: DeepSeek is never proxied and never fake-ip'd
#
# SUBSCRIPTION (used when present, kept alongside ours):
#   - node outbounds (its own selector/urltest groups are dropped, we provide
#     `my-proxy` instead)
#   - local rule-sets only
#   - dns.servers (merged with ours, subscription wins on a tag clash)
#   - dns.rules / dns.final / dns.strategy
#   - route.rules / route.rule_set / route.final / route.default_domain_resolver
#
# A subscription that only ships `outbounds` still works: every omitted field
# falls back to `baseConfig`.
#
# No downloads at runtime, therefore `remote` rule-sets are dropped (together
# with every rule that references them); our local `geosite-cn` / `geoip-cn`
# rule-sets keep the CN direct routing alive.

let
  subscriptionFile = "/home/cuskiy/Others/sing-box/config.json";

  # Optional: the provider's clash config. If present we reuse its dedicated
  # DNS servers (`dns.nameserver`) and its `hosts` overrides, because those are
  # what yield the working node IPs (the sing-box subscription lacks them).
  clashFile = "/home/cuskiy/Others/mesl-clash.yaml";

  geositeDir = "${pkgs.sing-geosite}/share/sing-box/rule-set";
  geoipDir = "${pkgs.sing-geoip}/share/sing-box/rule-set";

  baseConfig = pkgs.writeText "sing-box-base.json" (
    lib.generators.toJSON { } {
      log = {
        level = "warn";
        timestamp = true;
      };

      # FakeIP handles every non-CN domain, so no remote DNS is needed: the
      # proxy resolves the real hostname on its own side.
      dns = {
        servers = [
          {
            type = "udp";
            tag = "my-dns-direct";
            server = "223.5.5.5";
          }
          {
            type = "fakeip";
            tag = "my-dns-fakeip";
            inet4_range = "198.18.0.0/15";
            inet6_range = "fc00::/18";
          }
        ];
        rules = [
          # AAAA/HTTPS/SVCB are useless here (ipv4_only + fakeip) and would
          # otherwise fall through to a slow remote resolver: answer instantly.
          {
            action = "predefined";
            query_type = [
              "AAAA"
              "HTTPS"
              "SVCB"
            ];
            rcode = "NOERROR";
          }
          {
            rule_set = "geosite-cn";
            action = "route";
            server = "my-dns-direct";
          }
          {
            query_type = [ "A" ];
            action = "route";
            server = "my-dns-fakeip";
          }
        ];
        final = "my-dns-direct";
        strategy = "ipv4_only";
        optimistic = true;
      };

      inbounds = [
        {
          type = "tun";
          tag = "tun-in";
          address = [
            "172.19.0.1/30"
          ];
          auto_route = true;
          auto_redirect = true;
          strict_route = true;
        }
      ];

      # my-auto / my-proxy are filled with the subscription nodes by the
      # pre-start script.
      outbounds = [
        {
          type = "direct";
          tag = "my-direct";
        }
        {
          type = "urltest";
          tag = "my-auto";
          outbounds = [
            "my-direct"
          ];
          url = "http://www.gstatic.com/generate_204";
          interval = "10m";
          tolerance = 50;
        }
        {
          type = "selector";
          tag = "my-proxy";
          outbounds = [
            "my-auto"
            "my-direct"
          ];
          default = "my-auto";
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
            outbound = "my-direct";
          }
          {
            clash_mode = "global";
            action = "route";
            outbound = "my-proxy";
          }
          {
            ip_is_private = true;
            action = "route";
            outbound = "my-direct";
          }
          {
            rule_set = "geosite-cn";
            action = "route";
            outbound = "my-direct";
          }
          {
            rule_set = "geoip-cn";
            action = "route";
            outbound = "my-direct";
          }
          # UDP does not survive the proxy tunnel, so QUIC would just stall the
          # client until its timeout. Reject it and make the client fall back
          # to TCP immediately. CN traffic already went direct above.
          {
            network = [ "udp" ];
            port = [ 443 ];
            action = "reject";
          }
        ];

        rule_set = [
          {
            type = "local";
            tag = "geoip-cn";
            format = "binary";
            path = "${geoipDir}/geoip-cn.srs";
          }
          {
            type = "local";
            tag = "geosite-cn";
            format = "binary";
            path = "${geositeDir}/geosite-geolocation-cn.srs";
          }
        ];

        final = "my-proxy";
        auto_detect_interface = true;
        default_domain_resolver = "my-dns-direct";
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
          store_fakeip = true;
        };
      };
    }
  );

  preStart = pkgs.writeShellScript "sing-box-pre-start" ''
    set -euo pipefail

    # --- optional: dedicated DNS + hosts from the provider clash config ----
    HOSTS='{}'
    DNSURLS='[]'
    CLASH="$CREDENTIALS_DIRECTORY/clash"
    if [ -r "$CLASH" ]; then
      HOSTS=$(${pkgs.gawk}/bin/awk '
        /^hosts:/ { h = 1; next }
        h && /^[^ \t]/ { h = 0 }
        h {
          line = $0
          sub(/^[ \t]+/, "", line)
          sub(/[ \t]*#.*/, "", line)
          n = index(line, ":")
          if (n > 0) {
            k = substr(line, 1, n - 1)
            v = substr(line, n + 1)
            gsub(/^[ \t]+|[ \t]+$/, "", k)
            gsub(/^[ \t]+|[ \t]+$/, "", v)
            if (k != "" && v != "")
              printf "%s\"%s\":\"%s\"", (c++ ? "," : "{"), k, v
          }
        }
        END { printf (c > 0 ? "}" : "{}") }
      ' "$CLASH")
      DNSURLS=$(${pkgs.gawk}/bin/awk '
        /^[ \t]*nameserver:/ {
          line = $0
          while (match(line, /https:\/\/[^ ,\]]+/)) {
            u = substr(line, RSTART, RLENGTH)
            gsub(/[\047"]/, "", u)
            print u
            line = substr(line, RSTART + RLENGTH)
          }
          exit
        }
      ' "$CLASH" | ${pkgs.jq}/bin/jq -R -s 'split("\n") | map(select(length > 0))')
    fi

    ${pkgs.jq}/bin/jq -n \
      --slurpfile base ${baseConfig} \
      --slurpfile sub "$CREDENTIALS_DIRECTORY/sub" \
      --argjson hosts "$HOSTS" \
      --argjson dnsurls "$DNSURLS" '
      def basecfg: $base[0];
      def subcfg: $sub[0];

      def node_types: ["shadowsocks", "vmess", "vless", "trojan", "hysteria",
                        "hysteria2", "tuic", "shadowtls", "anytls", "naive"];

      # Turn a DoH URL (from the provider clash config) into a sing-box DNS server.
      def parse_doh($u):
        ($u | capture("^https://(?<host>[^:/]+)(:(?<port>[0-9]+))?(?<path>/.*)?$")) as $m
        | { type: "https",
            tag: ("my-dns-dedicated-" + ($m.host | gsub("\\."; "-"))),
            server: $m.host,
            path: ($m.path // "/"),
            domain_resolver: "my-dns-direct" }
          + (if $m.port then { server_port: ($m.port | tonumber) } else {} end);

      # --- outbounds ---------------------------------------------------------
      # Keep our my-direct/my-auto/my-proxy, add the subscription nodes, drop
      # the subscription groups (selector/urltest): my-auto + my-proxy replace
      # them. my-auto picks the lowest latency node; my-proxy lets you override.
      ((subcfg.outbounds // [])
       | map(select(.tag))
       | map(select(.type != "selector" and .type != "urltest"))) as $sub_plain
      | ($sub_plain
         | map(select(.type as $t | node_types | index($t) != null))
         | map(.tag)) as $sub_nodes
      | ([ $sub_nodes[] ] | if length == 0 then ["my-direct"] else . end) as $auto_members
      | (basecfg.outbounds
         | map(if .tag == "my-auto" then .outbounds = $auto_members
               elif .tag == "my-proxy" then
                 .outbounds = (["my-auto"] + $sub_nodes + ["my-direct"])
                 | .default = "my-auto"
               else . end)) as $base_outbounds
      | ($base_outbounds
         + ($sub_plain | map(select(.tag != "my-direct" and .tag != "my-proxy"))))
        as $outbounds
      | ($outbounds | map(.tag)) as $out_tags

      # --- dedicated DNS (from the provider clash config, if present) --------
      # Gives the node domains a resolver that returns the real (fast) ingress.
      | ($dnsurls | map(parse_doh(.))) as $dedicated_servers
      | ($dedicated_servers | map(.tag)) as $dedicated_tags

      # --- dns servers -------------------------------------------------------
      # Ours and the subscription ones are both kept, subscription wins on a
      # tag clash. sing-box allows a single fakeip server, so ours is dropped
      # when the subscription ships one.
      | ((subcfg.dns.servers // []) | map(select(.tag))) as $sub_servers
      | (($sub_servers | map(select(.type == "fakeip"))) | length > 0) as $sub_has_fakeip
      | (basecfg.dns.servers
         | map(select(($sub_has_fakeip and .type == "fakeip") | not))
         | map(select(.tag as $t | ($sub_servers | map(.tag) | index($t)) == null)))
        as $my_servers
      | (($my_servers + $sub_servers + $dedicated_servers)
         # a subscription DNS server may detour through one of its own groups,
         # which we dropped -> point it at our proxy selector instead
         | map(if ((.detour // null) != null)
                  and (.detour as $d | $out_tags | index($d) == null)
               then .detour = "my-proxy" else . end)) as $dns_servers
      | ($dns_servers | map(.tag)) as $dns_tags

      # --- resolver for node server domains ----------------------------------
      # Node addresses are resolved before the tunnel exists, so they need a
      # DNS server without a `detour`. Prefer the dedicated resolver when the
      # clash config provided one, else the subscription choice, else ours.
      | (def direct_tag($d):
           ($d | if type == "object" then .server else . end) as $tag
           | if ([ $dns_servers[]
                   | select(.tag == $tag and (.detour // "") == "") ] | length) > 0
             then $tag else "my-dns-direct" end;
         if ($dedicated_tags | length) > 0 then $dedicated_tags[0]
         else direct_tag(subcfg.route.default_domain_resolver // null) end) as $node_resolver

      # --- rule-sets: ours + subscription local ones, `remote` dropped -------
      | ((subcfg.route.rule_set // []) | map(select(.type != "remote"))) as $sub_local_rs
      | ((basecfg.route.rule_set
          | map(select(.tag as $t
              | ($sub_local_rs | map(.tag) | index($t)) == null)))
         + $sub_local_rs) as $rule_sets
      | ($rule_sets | map(.tag)) as $kept_tags

      # A rule is kept only if every rule-set and outbound it names exists.
      | def refs_ok:
          ((.rule_set // []) | (if type == "array" then . else [.] end))
          | all(. as $r | $kept_tags | index($r) != null);
        def outbound_ok:
          (((.outbound // null) == null)
           or (.outbound as $o | $out_tags | index($o) != null))
          and ((.rules // []) | all(outbound_ok));
        def rule_ok: refs_ok and outbound_ok;
        # --- dns rules -------------------------------------------------------
        # Our DeepSeek bypass and the AAAA/HTTPS/SVCB shortcut first, then the
        # subscription rules; if none survives, our own base rules.
        ((subcfg.dns.rules // []) | map(select(refs_ok))) as $sub_dns_rules
      | ([{ domain_suffix: [ "deepseek.com" ], action: "route", server: $node_resolver },
          { action: "predefined", query_type: ["AAAA", "HTTPS", "SVCB"], rcode: "NOERROR" }]
         + (if ($sub_dns_rules | length) > 0 then $sub_dns_rules
            else basecfg.dns.rules
                 | map(select((.server // null) as $s
                     | $s == null or ($dns_tags | index($s) != null)))
            end)) as $dns_rules

      # --- dns final --------------------------------------------------------
      # sing-box defaults `final` to the first server; our servers come first,
      # so an unset subscription final is pinned to its first server.
      | (if (subcfg.dns.final // null) != null
            and ([ $dns_tags[] | select(. == subcfg.dns.final) ] | length) > 0
         then subcfg.dns.final
         elif ($sub_servers | length) > 0 then $sub_servers[0].tag
         else basecfg.dns.final end) as $dns_final

      # --- route rules -------------------------------------------------------
      # DeepSeek bypass right after `sniff` (the hostname is only known then),
      # then subscription rules, then our base rules as a CN-direct safety net.
      | def insert_after_sniff($ours):
          (reduce .[] as $x ({pre: [], post: [], seen: false};
             if .seen then .post += [$x]
             elif ($x.action == "sniff") then .seen = true | .pre += [$x]
             else .pre += [$x] end)) as $sp
          | $sp.pre + $ours + $sp.post;
        ((subcfg.route.rules // []) | map(select(rule_ok))) as $sub_route_rules
      | ((if ($sub_route_rules | length) > 0
          then $sub_route_rules + basecfg.route.rules
          else basecfg.route.rules end)
         | insert_after_sniff(
             [{ domain_suffix: [ "deepseek.com" ], action: "route", outbound: "my-direct" }]))
        as $route_rules

      # --- node tuning + domain_resolver -------------------------------------
      # Node server domains go through the `hosts` overrides from the clash
      # config when present (that is what points them at the fast ingress IP),
      # and always get an explicit resolver so they resolve before the tunnel.
      | ($outbounds | map(
          (if ((.server // null) | type) == "string" and ($hosts[.server] // null) != null
           then .server = $hosts[.server] else . end)
          | if (.type as $t | node_types | index($t) != null)
               and ((.server? // null) | type == "string")
               and (.server | test("^[0-9.]+$") | not)
               and (.server | test("^[0-9a-fA-F:]+$") | not)
               and ((.domain_resolver // null) == null)
            then . + { domain_resolver: $node_resolver } else . end
          | del(.min_idle_session))) as $outbounds_fixed

      # --- assemble ----------------------------------------------------------
      | basecfg
      | .dns.servers = $dns_servers
      | .dns.rules = $dns_rules
      | .dns.final = $dns_final
      | (if (subcfg.dns.strategy // null) != null
         then .dns.strategy = subcfg.dns.strategy else . end)
      | .outbounds = $outbounds_fixed
      | .route.rule_set = $rule_sets
      | .route.rules = $route_rules
      | (if (subcfg.route.final // null) != null
            and ([ $out_tags[] | select(. == subcfg.route.final) ] | length) > 0
         then .route.final = subcfg.route.final else . end)
      | (if (subcfg.route.default_domain_resolver // null) != null
         then .route.default_domain_resolver = subcfg.route.default_domain_resolver
         else . end)
    ' > "$RUNTIME_DIRECTORY/config.json.tmp"
    mv "$RUNTIME_DIRECTORY/config.json.tmp" "$RUNTIME_DIRECTORY/config.json"
  '';
in
{
  services.sing-box.enable = true;

  systemd.services.sing-box = {
    unitConfig.RequiresMountsFor = subscriptionFile;
    serviceConfig = {
      LoadCredential = [
        "sub:${subscriptionFile}"
        "clash:${clashFile}"
      ];
      ConfigurationDirectory = lib.mkForce null;
      ExecStart = lib.mkForce [
        ""
        "${config.services.sing-box.package}/bin/sing-box -D \${STATE_DIRECTORY} -C \${RUNTIME_DIRECTORY} run"
      ];
      ExecStartPre = [ "${preStart}" ];
    };
  };
}
