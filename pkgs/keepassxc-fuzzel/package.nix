{
  writeShellApplication,
  fuzzel,
  keepassxc,
  wtype,
  libnotify,
  coreutils,
  jq,
  sway-unwrapped,
}:

writeShellApplication {
  name = "keepassxc-fuzzel";
  runtimeInputs = [
    fuzzel
    keepassxc
    wtype
    libnotify
    coreutils
    jq
    sway-unwrapped
  ];
  text = builtins.readFile ./keepassxc-fuzzel.sh;
}
