{
  pkgs,
  lib,
  config,
  ...
}:
let
  kernel = config.boot.kernelPackages.kernel;
  # Build ch343 against a given kernel. callPackage makes `.override`
  # work, so boot.extraModulePackages can rebind `kernel`.
  ch343 = pkgs.stdenv.mkDerivation {
    pname = "ch343";
    version = "unstable";

    src = pkgs.fetchFromGitHub {
      owner = "WCHSoftGroup";
      repo = "ch343ser_linux";
      rev = "main";
      hash = "sha256-o/7PT0u619hGIi6wOc3AupDoclLzRfOg8FRaMsRo+58=";
    };

    sourceRoot = "source/driver";

    nativeBuildInputs = kernel.moduleBuildDependencies;

    # Build out-of-tree against the kernel's build dir. The project
    # Makefile's `all` target shells out to the kernel kbuild, so
    # invoke kbuild directly to keep makeFlags clean.
    buildPhase = ''
      make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build \
        M=$(pwd) \
        CONFIG_MODULE_SIG=n \
        modules
    '';

    installPhase = ''
      install -D ch343.ko \
        "$out/lib/modules/${kernel.modDirVersion}/kernel/drivers/usb/serial/ch343.ko"
      # NixOS aggregateModules concatenates a per-module .ko.cer when the
      # kernel has CONFIG_MODULE_SIG. This module is unsigned, so emit an
      # empty cert to satisfy that merge step.
      touch "$out/lib/modules/${kernel.modDirVersion}/kernel/drivers/usb/serial/ch343.ko.cer"
    '';

    meta = {
      description = "WCH CH342/CH343/CH344/CH9101/CH9102/CH9103 USB serial kernel module";
      license = lib.licenses.gpl2Only;
      platforms = lib.platforms.linux;
    };
  };
in
{
  # power management
  services.tlp = {
    enable = true;
    settings = {
      TLP_ENABLE = 1;
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      START_CHARGE_THRESH_BAT0 = 0;
      STOP_CHARGE_THRESH_BAT0 = 50;
    };
  };

  # virt
  boot.kernelModules = [
    "kvm"
    "kvm_intel"
    "ch343"
  ];

  boot.extraModulePackages = [ ch343 ];
  # stop generic driver grabbing the device
  boot.blacklistedKernelModules = [ "cdc_acm" ];
}
