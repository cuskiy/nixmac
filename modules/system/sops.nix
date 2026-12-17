{
  sops = {
    defaultSopsFile = ../../secrets/secrets.yaml;
    age = {
      keyFile = "/persist/var/lib/sops.key";
    };
    useSystemdActivation = true;
  };
}
