{ pkgs, ... }@inputs:
with pkgs;
let
  nmcli = lib.getExe' networkmanager "nmcli";
  script = writeTextFile {
    name = "vpn-hook.nu";
    text = ''
      #!${lib.getExe' nushell "nu"}

      use ${import ./vpn-lib.nix inputs} *

      def main [args: string] {
        # 'type' is either XRAY_TYPE or WIREGUARD_TYPE
        let config = config

        if not $config.autoconnect {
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

        {intf: $intf, action: $action, conn: $conn} | save -f "/home/lqr471814/.vpn-hook-params.json"

        match $action {
          "connectivity-change" => {
            match $conn {
              "HJHOME" => {
                try { $config | down }
              }
              "" => {
                try { $config | down }
              }
              _ => {
                try { $config | down | complete }
                $config | up
              }
            }
          }
          "down" => {
            try { $config | down }
          }
        }
      }
    '';
    checkPhase = ''
      ${lib.getExe' nushell "nu"} -c "nu-check --debug '$target'"
    '';
  };
in
writeShellApplication {
  name = "vpn-hook";
  runtimeInputs = [ nushell ];
  text = ''
    exec nu ${script} "[\"$1\",\"$2\"]"
  '';
}
