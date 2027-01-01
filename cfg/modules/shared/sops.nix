{ inputs, ... }: {
  imports = [ inputs.sops-nix.nixosModules.sops ];
  sops = {
    age = {
      generateKey = false;
      sshKeyPaths = [ ];
      keyFile = "/root/.config/sops/age/keys.txt";
    };
    gnupg.sshKeyPaths = [ ];

    secrets = {
      hostkey_microvm_pi = {
        owner = "microvm";
        mode = "0400";
        sopsFile = ../../../secrets/hostkey_microvm_pi;
        format = "binary";
      };
    };
  };
}
