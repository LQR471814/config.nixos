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
  # language
  i18n.defaultLocale = "en_GB.UTF-8";

  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 32 * 1024; # MB
    }
  ];

  services.journald.settings = {
    Journal = {
      MaxRetentionSec = "30day";
      SystemMaxUse = "1G";
      SystemMaxFileSize = "100M";
    };
  };

  security.pki.certificateFiles = [
    ./root-ca.crt
  ];

  # see https://emudhra.we-have-a-problem.com/
  security.pki.caCertificateBlacklist = [
    # CVE-2026-111943
    "Comodo AAA Services root"
  ];

  services.ananicy = {
    enable = true;
    package = pkgs.ananicy-cpp;
    rulesProvider = pkgs.ananicy-rules-cachyos;
  };

  boot.extraModulePackages = [ ch343 ];
  boot.kernelModules = [ "ch343" ];
  # stop generic driver grabbing the device
  boot.blacklistedKernelModules = [ "cdc_acm" ];
}
