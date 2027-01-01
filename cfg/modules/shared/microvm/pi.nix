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

  networking.interfaces.${bridge} = {
    name = bridge;
    virtual = true;
    useDHCP = false;
    ipv4.addresses = [
      {
        address = "192.168.100.1";
        # the prefix will tell linux that addresses 192.168.100.0/24 are
        # directly connected to this interface, linux will automatically add a
        # route for it
        prefixLength = 24;
      }
    ];
  };
  networking.bridges.${bridge} = {
    interfaces = [ ];
  };
  virtualisation.libvirtd.allowedBridges = [ bridge ];

  programs.ssh.knownHosts.pi-microvm = {
    extraHostNames = [ vm-addr ];
    publicKeyFile = ../../../../hostkey_microvm_pi.pub;
  };

  microvm.vms.${microvm-id} = {
    config = {
      boot.kernelParams = [ "console=ttyS0" ];

      microvm.credentialFiles = {
        host-key = config.sops.secrets.hostkey_microvm_pi.path;
      };

      users.users.root = {
        password = "root";
        openssh.authorizedKeys.keyFiles = [
          ../../../../id_microvm_pi.pub
        ];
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

      environment.systemPackages = [
        pkgs.pi-coding-agent
        pkgs.nodejs
      ];

      environment.sessionVariables = {
        PI_CODING_AGENT_DIR = "/home/.pi";
      };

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
            address = "192.168.100.100";
            prefixLength = 24;
          }
        ];
      };

      microvm = {
        hypervisor = "qemu";
        vcpu = 4;
        mem = 4096;
        qemu = {
          serialConsole = false; # Disable the default stdio backend.
          extraArgs = [
            "-serial"
            "unix:/run/pi-agent-microvm-console/serial.sock,server=on,wait=off"
          ];
        };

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

        shares = [
          {
            proto = "virtiofs";
            tag = "ro-store";
            source = "/nix/store";
            mountPoint = "/nix/.ro-store";
          }
          {
            proto = "virtiofs";
            tag = "home";
            source = "/var/lib/microvms/${microvm-id}";
            mountPoint = "/home";
          }
        ];
      };
    };
  };

  systemd.services."microvm@${microvm-id}".serviceConfig = {
    RuntimeDirectory = "pi-agent-microvm-console";
    RuntimeDirectoryMode = "0700";
  };
}
