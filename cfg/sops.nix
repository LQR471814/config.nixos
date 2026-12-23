{ config, ... }: {
  sops = {
    age = {
      generateKey = false;
      sshKeyPaths = [ ];
      keyFile = "/root/.config/sops/age/keys.txt";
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
