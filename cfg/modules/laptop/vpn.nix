{ config, pkgs, ... }@inputs:
let
  ip = pkgs.lib.getExe' pkgs.iproute2 "ip";
in
{
  users = {
    users = {
      tun2socks = {
        isSystemUser = true;
        group = "tun2socks";
      };
      xray = {
        isSystemUser = true;
        group = "xray";
      };
    };
    groups = {
      tun2socks = { };
      xray = { };
    };
  };

  systemd.services = {
    xray = {
      description = "Xray VPN.";
      wantedBy = [ ];
      requires = [ "xray-tun.service" ];
      after = [ "xray-tun.service" ];
      wants = [ "tun2socks-xray.service" ];
      restartIfChanged = false;

      unitConfig.StartLimitIntervalSec = 0;

      serviceConfig = {
        User = "xray";
        Group = "xray";
        Type = "exec";
        ExecStart = "${pkgs.lib.getExe' pkgs.xray "xray"} run -c ${config.sops.secrets."xray.json".path}";
        Restart = "on-failure";
        RestartSec = "5s";
      };
    };

    # Keep tun0 and its routes intact across Xray restarts.
    xray-tun = {
      description = "TUN interface for Xray.";

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = [
          "${ip} tuntap add dev tun0 mode tun user tun2socks"
          "${ip} addr add 192.18.0.1/32 dev tun0"
          "${ip} link set dev tun0 up"
        ];
        ExecStop = "${ip} tuntap del dev tun0 mode tun";
      };
    };

    tun2socks-xray = {
      description = "Redirects all traffic from a TUN interface to xray.";

      after = [ "xray.service" ];
      bindsTo = [ "xray.service" ];

      unitConfig.RefuseManualStart = true;

      serviceConfig = {
        User = "tun2socks";
        Group = "tun2socks";
        Type = "exec";
        ExecStart = "${pkgs.lib.getExe' pkgs.tun2socks "tun2socks"} --device tun0 --proxy socks5://127.0.0.1:10808";
      };
    };
  };

  networking.networkmanager.dispatcherScripts = [
    {
      type = "basic";
      source = "${import ../../support/vpn/vpn-hook.nix inputs}/bin/vpn-hook";
    }
  ];

  environment.etc."nushell/vpn.nu".source = import ../../support/vpn/vpn-lib.nix inputs;
}
