{ pkgs, ... }: {
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      swtpm.enable = true;
    };
  };

  networking.firewall.trustedInterfaces = [ "virbr0" ];

  services.samba = {
    enable = true;
    settings = {
      global = {
        "workgroup" = "WORKGROUP";
        "server string" = "nixos";
        "security" = "user";
        "map to guest" = "bad user";
      };
      shared = {
        path = "/srv/shared";
        browseable = true;
        "read only" = false;
        "guest ok" = true;
      };
    };
  };
}
