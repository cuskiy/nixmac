{
  writeShellApplication,
  coreutils,
  grim,
  slurp,
  wayfreeze,
  jq,
  wl-clipboard,
  sway-unwrapped,
  libnotify,
}:

writeShellApplication {
  name = "screenshot-helper";
  runtimeInputs = [
    coreutils
    grim
    slurp
    wayfreeze
    jq
    wl-clipboard
    sway-unwrapped
    libnotify
  ];
  text = builtins.readFile ./screenshot-helper.sh;
}
