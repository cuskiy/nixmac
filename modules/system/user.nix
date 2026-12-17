{ pkgs, ... }:
{
  users = {
    mutableUsers = false;
    users.cuskiy = {
      uid = 1000;
      isNormalUser = true;
      shell = pkgs.fish;
      hashedPassword = "$6$jq.Qieb2rM42/ELe$QNTqLeZVVMj0znDPkQIftv66HrzJbfFN5WyMm1STVIkegNxnkgKhIyAgktp.V5q.RZaHSLHhwSWt6Bo2J8Sto.";
      extraGroups = [
        "wheel"
        "audio"
      ];
    };
  };
}
