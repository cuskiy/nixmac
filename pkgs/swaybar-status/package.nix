{
  writeShellApplication,
  bluez,
  coreutils,
  gawk,
  gnused,
  iwd,
  wireplumber,
}:

writeShellApplication {
  name = "swaybar-status";
  runtimeInputs = [
    bluez
    coreutils
    gawk
    gnused
    iwd
    wireplumber
  ];
  text = builtins.readFile ./swaybar-status.sh;
}
