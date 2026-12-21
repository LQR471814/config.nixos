pkgs:
with pkgs;
let
  nmcli = lib.getExe' networkmanager "nmcli";
  wg-quick = lib.getExe' wireguard-tools "wg-quick";
  script = writeTextFile {
    name = "wifi-hook.nu";
    text = ''
      #!${lib.getExe' nushell "nu"}

      def main [args: string] {
        let DISABLED = "/home/lqr471814/wg-autoconnect-off" | path exists
        if $DISABLED {
          return
        }

        let args = $args | from json
        let intf = $args.0
        let action = $args.1
        let conn = ${nmcli} -t -f ACTIVE,SSID dev wifi list --rescan no
          | lines
          | split column ":"
          | rename active ssid
          | where active == yes
          | get 0?.ssid

        const CONFIG = "/home/lqr471814/Applications/Wireguard/wireguard.conf"

        def "vpn up" [] {
          ${wg-quick} up $CONFIG
        }

        def "vpn down" [] {
          ${wg-quick} down $CONFIG
        }

        {intf: $intf, action: $action, conn: $conn} | save -f "/home/lqr471814/.vpn-hook-params.json"

        match $action {
          "connectivity-change" => {
            match $conn {
              "HJHOME" => { vpn down }
              "" => { vpn down }
              _ => {
                vpn down | complete
                vpn up
              }
            }
          }
          "down" => {
            vpn down
          }
        }
      }
    '';
  };
in
writeShellApplication {
  name = "wifi-hook";
  runtimeInputs = [ nushell ];
  text = ''
    exec nu ${script} "[\"$1\",\"$2\"]"
  '';
}
