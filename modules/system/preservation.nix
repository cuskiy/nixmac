let
  privateDirs = map (directory: {
    inherit directory;
    mode = "0700";
  });
in
{
  preservation = {
    enable = true;
    preserveAt."/persist" = {
      directories = [
        "/var/lib/iwd"
        "/var/lib/nixos"
        "/var/lib/sing-box"
        "/var/lib/mihomo"
      ];
      files = [
        {
          file = "/etc/machine-id";
        }
      ];
      users.cuskiy.directories =
        privateDirs [
          ".ssh"
          ".gnupg"
          ".config/sops"
          ".local/share/direnv"
          ".local/share/keyrings"
        ]
        ++ [
          "Documents"
          "Downloads"
          "Music"
          "Projects"
          "Pictures"
          "Learn"
          "Others"
          ".config/mozilla"
        ];
    };
  };

  systemd.suppressedSystemUnits = [
    "systemd-machine-id-commit.service"
  ];
}
