{ pkgs, ... }: {
  # laptop
  networking.hostName = "lqr471814-laptop";

  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };

}
