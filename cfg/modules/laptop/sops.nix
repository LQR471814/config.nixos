{ inputs, config, ... }: {
  imports = [ inputs.sops-nix.nixosModules.sops ];
  sops = {
    age = {
      generateKey = false;
      sshKeyPaths = [ ];
      keyFile = "/root/.config/sops/age/keys.txt";
    };
    gnupg.sshKeyPaths = [ ];

    secrets = {
      # wg-quick requires that the wireguard configuration end with a ".conf"
      # and be a valid interface name
      "wg0.conf" = {
        mode = "0400";
        sopsFile = ../../../secrets/wg0.conf;
        format = "binary";
      };
      # xray also requires that xray configuration end with a ".json"
      "xray.json" = {
        owner = config.systemd.services.xray.serviceConfig.User;
        mode = "0400";
        sopsFile = ../../../secrets/xray.json;
        format = "binary";
      };
      hostkey_microvm_pi = {
        owner = "microvm";
        mode = "0400";
        sopsFile = ../../../secrets/hostkey_microvm_pi;
        format = "binary";
      };
    };
  };
}
