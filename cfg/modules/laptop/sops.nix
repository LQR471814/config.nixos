{ config, ... }:
{
  # wg-quick requires that the wireguard configuration end with a ".conf"
  # and be a valid interface name
  sops.secrets."wg0.conf" = {
    mode = "0400";
    sopsFile = ../../../secrets/wg0.conf;
    format = "binary";
  };
  # xray also requires that xray configuration end with a ".json"
  sops.secrets."xray.json" = {
    owner = config.systemd.services.xray.serviceConfig.User;
    mode = "0400";
    sopsFile = ../../../secrets/xray.json;
    format = "binary";
  };
}
