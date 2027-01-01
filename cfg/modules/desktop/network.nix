{ pkgs, ... }:
let
  inherit (pkgs) nushell;
in
{
  # networking (manual configuration)
  services.openssh.enable = true;

  networking = {
    nameservers = [
      "1.1.1.1"
      "1.0.0.1"
      "8.8.8.8"
    ];

    interfaces.enp5s0 = {
      wakeOnLan.enable = true;
      ipv4.addresses = [
        {
          address = "192.168.1.13";
          prefixLength = 24;
        }
      ];
    };

    defaultGateway = {
      address = "192.168.1.254";
      interface = "enp5s0";
    };

    firewall = {
      enable = true;
      allowedUDPPorts = [ 9 ];
      allowedTCPPorts = [
        3478
        8080
        8188
        8189
      ];
    };
  };

  services.autosuspend = {
    enable = true;
    checks = {
      SSH = {
        class = "ActiveConnection";
        enabled = true;
        ports = 22;
      };
      LlamaCpp = {
        class = "ActiveConnection";
        enabled = true;
        ports = 8080;
      };
      SystemLoad = {
        class = "Load";
        enabled = true;
        threshold = "0.8";
      };
      NvidiaGPU = {
        class = "ExternalCommand";
        enabled = true;
        command = "${pkgs.writeShellScript "gpu-busy" ''
          usage=$(/run/current-system/sw/bin/nvidia-smi \
            --query-gpu=utilization.gpu --format=csv,noheader,nounits) || exit 1

          printf '%s\n' "$usage" | ${pkgs.gawk}/bin/awk '
            $1 ~ /^[0-9]+$/ && $1 > 10 { busy = 1 }
            END { exit !busy }
          '
        ''}";
      };
      Live = {
        class = "ExternalCommand";
        enabled = true;
        command = "${pkgs.lib.getExe' nushell "nu"} ${./live.nu}";
      };
    };
  };
}
