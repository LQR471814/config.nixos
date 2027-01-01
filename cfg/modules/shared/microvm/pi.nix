{
  config,
  pkgs,
  inputs,
  ...
}:
let
  microvm-id = "pi-agent-microvm";
  bridge = "virbr-pi";
  vm-addr = "192.168.100.100";
in
{
  imports = [ inputs.microvm.nixosModules.host ];

  microvm.stateDir = "/var/lib/microvms";
  microvm.autostart = [
    microvm-id
  ];

  # configure bridges

  networking.bridges.${bridge}.interfaces = [ ];
  networking.interfaces.${bridge} = {
    useDHCP = false;
    ipv4.addresses = [
      {
        address = "192.168.100.1";
        prefixLength = 24;
      }
    ];
  };
  virtualisation.libvirtd.allowedBridges = [ bridge ];

  # configure ssh
  programs.ssh.knownHosts.pi-microvm = {
    hostNames = [
      "microvm_pi"
      vm-addr
    ];
    publicKeyFile = ../../../../hostkey_microvm_pi.pub;
  };

  microvm.vms.${microvm-id}.config = {
    users.users.root = {
      password = "root";
      openssh.authorizedKeys.keyFiles = [
        ../../../../id_microvm_pi.pub
      ];
    };
    microvm.credentialFiles = {
      host-key = config.sops.secrets.hostkey_microvm_pi.path;
    };
    services.openssh = {
      enable = true;
      settings.PermitRootLogin = "yes";
      hostKeys = [
        {
          type = "ed25519";
          path = "/run/credentials/@system/host-key";
        }
      ];
    };

    networking.firewall.enable = false;

    systemd.network.links = {
      "10-vm-user" = {
        matchConfig.MACAddress = "02:00:00:00:00:01";
        linkConfig.Name = "vm-user";
      };
      "10-vm-br0" = {
        matchConfig.MACAddress = "02:00:00:00:00:02";
        linkConfig.Name = "vm-br0";
      };
    };
    networking.interfaces.vm-br0 = {
      ipv4.addresses = [
        {
          address = vm-addr;
          prefixLength = 24;
        }
      ];
    };

    nix.settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };
    nix.gc = {
      automatic = true;
      dates = "monthly";
      options = "--delete-older-than 30d";
    };

    microvm = {
      hypervisor = "qemu";
      vcpu = 4;
      mem = 4096;

      interfaces = [
        {
          id = "vm-user";
          type = "user";
          mac = "02:00:00:00:00:01";
        }
        {
          id = "vm-br0";
          type = "bridge";
          mac = "02:00:00:00:00:02";
          bridge = bridge;
        }
      ];

      writableStoreOverlay = "/nix/.rw-store";
      shares = [
        {
          proto = "virtiofs";
          tag = "ro-store";
          source = "/nix/store";
          mountPoint = "/nix/.ro-store";
        }
        {
          proto = "virtiofs";
          tag = "rw-store";
          source = "/var/lib/microvms/.rw-store";
          mountPoint = "/nix/.rw-store";
        }
        {
          proto = "virtiofs";
          tag = "nix-var";
          source = "/var/lib/microvms/.nix-var";
          mountPoint = "/nix/var/nix";
        }
        {
          proto = "virtiofs";
          tag = "nix-cache";
          source = "/var/lib/microvms/.nix-cache";
          mountPoint = "/root/.cache/nix";
        }
        {
          proto = "virtiofs";
          tag = "home";
          source = "/var/lib/microvms/${microvm-id}";
          mountPoint = "/home";
        }
      ];
    };

    fileSystems."/nix/var/nix".neededForBoot = true;

    environment.systemPackages = [
      pkgs.pi-coding-agent
      pkgs.nodejs
      pkgs.vim
      pkgs.git
      pkgs.curl
      pkgs.busybox
    ];

    environment.sessionVariables = {
      PI_CODING_AGENT_DIR = "/home/.pi";
    };
  };

  environment.systemPackages = [
    (pkgs.stdenv.mkDerivation {
      name = "vpi";
    })
  ];

  # INFO: serial console for debugging
  # microvm.vms.${microvm-id}.config = {
  #   boot.kernelParams = [ "console=ttyS0" ];
  #   microvm.qemu = {
  #     serialConsole = false; # Disable the default stdio backend.
  #     extraArgs = [
  #       "-serial"
  #       "unix:/run/pi-agent-microvm-console/serial.sock,server=on,wait=off"
  #     ];
  #   };
  # };
  # systemd.services."microvm@${microvm-id}".serviceConfig = {
  #   RuntimeDirectory = "pi-agent-microvm-console";
  #   RuntimeDirectoryMode = "0700";
  # };
}
