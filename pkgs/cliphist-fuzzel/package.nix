{
  writeShellApplication,
  cliphist,
  coreutils,
  fuzzel,
  libnotify,
  wl-clipboard,
}:

writeShellApplication {
  name = "cliphist-fuzzel";
  runtimeInputs = [
    cliphist
    coreutils
    fuzzel
    libnotify
    wl-clipboard
  ];
  text = builtins.readFile ./cliphist-fuzzel.sh;
}
