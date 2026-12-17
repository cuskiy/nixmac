{
  writeShellApplication,
  fluidsynth,
  soundfont-fluid,
}:
writeShellApplication {
  name = "midi";
  runtimeInputs = [ fluidsynth ];
  text = ''
    exec fluidsynth -a pulseaudio -i -g 2.5 ${soundfont-fluid}/share/soundfonts/FluidR3_GM2-2.sf2 "$@"
  '';
}
