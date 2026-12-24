{ pkgs, config, ... }:
let
  wg-quick = pkgs.lib.getExe' pkgs.wireguard-tools "wg-quick";
in
pkgs.writeTextFile {
  name = "vpn.nu";
  text = ''
    const XRAY_TYPE = "xray"
    const XRAY_CONFIG = "${config.sops.secrets.xray.path}"
    const WIREGUARD_TYPE = "wireguard"
    const WIREGUARD_CONFIG = "${config.sops.secrets."wg0.conf".path}"
    const VPN_CONFIG: path = "/home/lqr471814/vpn-config.nuon"
    const DEFAULT_RO_PERSIST: path = "/home/lqr471814/default-ro.nuon"

    export def "xray up" [] {
      systemctl start xray

      # add tun interface
      ip tuntap add mode tun dev tun0
      ip addr add 192.18.0.1/32 dev tun0
      ip link set dev tun0 up

      let xray_uid = ^id -u xray
      let default = ip ro show default
        | parse "default via {ro} dev {dev} {_} metric {metric}"
        | first

      $default | to nuon | save -f $DEFAULT_RO_PERSIST

      # the default route of table 100 is the original default route
      ip ro add default via $default.ro dev $default.dev onlink table 100

      # we make processes owned by the user 'xray' prefer table 100's default route
      ip rule add priority 1000 uidrange $"($xray_uid)-($xray_uid)" lookup 100

      ip ro del default
      ip ro add default via 192.18.0.1 dev tun0 metric 1
      ip ro add default via $default.ro dev $default.dev metric 10
    }

    export def "xray down" [] {
      let default = open $DEFAULT_RO_PERSIST
      let xray_uid = (^id -u xray | str trim)
      let xray_range = $"($xray_uid)-($xray_uid)"

      ip ro replace default via $default.ro dev $default.dev metric $default.metric table main

      ip link del dev tun0

      ip rule del priority 1000 uidrange $xray_range lookup 100
      ip route del default via $default.ro dev $default.dev table 100

      systemctl stop xray
    }

    export def "wireguard up" [] {
      ${wg-quick} up $WIREGUARD_CONFIG
    }

    export def "wireguard down" [] {
      ${wg-quick} down $WIREGUARD_CONFIG
    }

    export def "config" []: nothing -> record<autoconnect: bool, type: string> {
      if ($VPN_CONFIG | path exists) {
        open "/home/lqr471814/vpn-config.nuon"
      } else {
        let default = { autoconnect: true, type: "wireguard" }
        $default | to nuon | save "/home/lqr471814/vpn-config.nuon"
        $default
      }
    }

    export def "up" []: oneof<record<autoconnect: bool, type: string>, nothing> -> nothing {
      let config = $in | default { config }
      if $config.type == $XRAY_TYPE {
        xray up
      } else if $config.type == $WIREGUARD_TYPE {
        wireguard up
      }
    }

    export def "down" []: oneof<record<autoconnect: bool, type: string>, nothing> -> nothing {
      let config = $in | default { config }
      if $config.type == $XRAY_TYPE {
        xray down
      } else if $config.type == $WIREGUARD_TYPE {
        wireguard down
      }
    }
  '';
  checkPhase = ''
    ${pkgs.lib.getExe' pkgs.nushell "nu"} -c "nu-check --debug '$target'"
  '';
}
