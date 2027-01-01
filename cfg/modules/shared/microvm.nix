{
  config,
  pkgs,
  inputs,
  ...
}:
let
  pi-microvm-id = "pi-agent-microvm";
  pi-bridge-name = "virbr-pi";
in
{
  imports = [ inputs.microvm.nixosModules.host ];

  microvm.stateDir = "/var/lib/microvms";
  microvm.autostart = [
    pi-microvm-id
  ];

  networking.interfaces.${pi-bridge-name} = {
    name = pi-bridge-name;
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
  networking.bridges.${pi-bridge-name} = {
    interfaces = [ ];
  };
  virtualisation.libvirtd.allowedBridges = [ pi-bridge-name ];

  programs.ssh.knownHosts.pi-microvm = {
    extraHostNames = [ "192.168.100.100" ];
    publicKeyFile = ../../../id_microvm_pi.pub;
  };

  microvm.vms.${pi-microvm-id} = {
    config = {
      boot.kernelParams = [ "console=ttyS0" ];
      users.users.root.password = "toor";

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
            bridge = pi-bridge-name;
          }
        ];

        credentialFiles.host-key = config.sops.secrets.id_microvm_pi.path;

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
            source = "/var/lib/microvms/${pi-microvm-id}";
            mountPoint = "/home";
          }
        ];
      };
    };
  };

  systemd.services."microvm@${pi-microvm-id}".serviceConfig = {
    RuntimeDirectory = "pi-agent-microvm-console";
    RuntimeDirectoryMode = "0700";
  };
}
