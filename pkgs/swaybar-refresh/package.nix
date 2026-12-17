{ writeShellApplication, coreutils }:

writeShellApplication {
  name = "swaybar-refresh";
  runtimeInputs = [ coreutils ];
  text = builtins.readFile ./swaybar-refresh.sh;
}
