self: super:
let
  # this wrapper fixes GUI issues when running UIs as sudo
  fixSudoGui = (
    pkg: flags:
    super.stdenv.mkDerivation {
      name = pkg.name + "-sudo-gui";

      buildInputs = [
        pkg
        super.xhost
      ];

      dontUnpack = true;

      installPhase = ''
        mkdir -p $out/bin
        for file in ${pkg}/bin/*; do
          if [ -f "$file" ]; then
            printf "${super.lib.getExe' super.xhost "xhost"} +SI:localuser:root\n${super.lib.getExe' super.lxqt.lxqt-sudo "lxqt-sudo"} '$file' ${flags}" | tee "$out/bin/$(basename "$file")"
            chmod +x "$out/bin/$(basename "$file")"
          fi
        done
      '';
    }
  );

  # zig-wayland 0.4.0 emits server postError methods for error enums that
  # are newer than the requested protocol version, without emitting the type.
  # Make the two wl_shm error enums visible at v1 so river-bedload builds.
  riverBedloadWaylandScanner = super.wayland-scanner.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      xml="$out/share/wayland/wayland.xml"
      sed -i \
        -e '/<interface name="wl_shm_pool"/,/<\/interface>/ s/<enum name="error" since="3">/<enum name="error">/' \
        -e '/<interface name="wl_shm"/,/<\/interface>/ s/<enum name="error" since="3">/<enum name="error">/' \
        "$xml"
    '';
  });
in
{
  sandbar = super.stdenv.mkDerivation {
    name = "sandbar";
    version = "0.1";

    src = self.fetchFromGitHub {
      owner = "kolunmi";
      repo = "sandbar";
      rev = "51887cee0a2cea8cf0aba2d81442b75403485e1c";
      hash = "sha256-lUiDdmcu/CYe8hEWoUX+bM1cDy/590TvRgfLO6Ry6Vk=";
    };

    strictDeps = true;

    nativeBuildInputs = with self; [ pkg-config ];

    buildInputs = with self; [
      wayland-scanner
      wayland-protocols
      wayland
      pixman
      fcft
    ];

    makeFlags = [ "PREFIX=$(out)" ];
  };

  arduino-ide = fixSudoGui super.arduino-ide "--no-sandbox";
  wireshark = fixSudoGui super.wireshark "";
  gparted = fixSudoGui super.gparted "";
  gnome-disks = fixSudoGui super.gnome-disks "";
  river-bedload = super.river-bedload.overrideAttrs (_: {
    buildInputs = builtins.map (
      package:
      if super.lib.getName package == "wayland-scanner" then
        riverBedloadWaylandScanner
      else
        package
    ) super.river-bedload.buildInputs;
  });
  # virt-manager = fixSudoGui super.virt-manager "";
}
