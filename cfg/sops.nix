{ config, ... }: {
  sops = {
    age = {
      generateKey = false;
      sshKeyPaths = [ ];
      keyFile = "/var/lib/sops-nix/private-key";
    };
    gnupg.sshKeyPaths = [ ];

    secrets = {
      wireguard = {
        mode = "0400";
        sopsFile = ../secrets/wireguard.conf;
        format = "binary";
      };
      xray = {
        owner = config.systemd.services.xray.serviceConfig.User;
        mode = "0400";
        sopsFile = ../secrets/xray.json;
        format = "binary";
      };
    };
  };
}
