{
  pkgs,
  lib,
  unstablePkgs,
  ...
}:
let
  inherit (pkgs)
    busybox
    systemd
    ;
in
{
  # Fingerprint reader and KeePassXC Quick Unlock
  services.fprintd.enable = true;
  security.polkit.enable = true;

  programs.hyprlock = {
    enable = true;
    package = unstablePkgs.hyprlock;
  };

  environment.etc."xdg/hypr/hyprlock.conf".text = ''
    general {
      ignore_empty_input = true
    }

    auth {
      pam:enabled = true
      pam:module = hyprlock
      fingerprint:enabled = true
      fingerprint:ready_message = Scan fingerprint or enter password
    }

    background {
      color = rgb(171717)
    }

    input-field {
      placeholder_text = Scan fingerprint or enter password
      fail_text = $PAMFAIL$FPRINTFAIL
    }
  '';

  # polkitd needs KeePassXC's action in the system profile
  environment.systemPackages = [ pkgs.keepassxc ];

  # Use a GTK agent: hyprpolkitagent fails to negotiate River's xdg-shell version.
  systemd.user.services.polkit-mate-agent = {
    description = "MATE PolicyKit authentication agent";
    partOf = [ "graphical-session.target" ];
    wantedBy = [ "graphical-session.target" ];
    environment.GDK_BACKEND = "wayland";
    serviceConfig = {
      ExecStart = "${pkgs.mate-polkit}/libexec/polkit-mate-authentication-agent-1";
      Restart = "on-failure";
    };
  };

  security.pam.services = {
    login.fprintAuth = true;
    sudo.fprintAuth = true;
    greetd.fprintAuth = true;
    polkit-1.fprintAuth = true;
    # Hyprlock talks to fprintd directly, in parallel with password PAM.
    hyprlock.fprintAuth = false;
  };

  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", DRIVERS=="usb", ATTRS{idVendor}=="06cb", ATTRS{idProduct}=="00f9", ATTR{power/persist}="1", RUN="${lib.getExe' busybox "chmod"} 444 %S%p/../power/persist"
  '';

  # see: https://wiki.archlinux.org/title/Fprint#Sleeping_while_fprintd_is_still_running_breaks_fprintd
  systemd.services.kill-printd = {
    description = "Kill fprintd before sleep";
    before = [ "sleep.target" ];
    wantedBy = [ "sleep.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe' systemd "systemctl"} stop fprintd";
    };
  };
}
