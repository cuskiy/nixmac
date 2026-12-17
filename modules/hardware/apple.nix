{
  boot.kernelParams = [ "appledrm.show_notch=1" ];

  hardware.asahi = {
    enable = true;
    setupAsahiSound = true;
    peripheralFirmwareDirectory = ./firmware;
  };
}
