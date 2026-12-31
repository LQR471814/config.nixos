_: {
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
    ../../support/root-ca.crt
  ];

  # see https://emudhra.we-have-a-problem.com/
  security.pki.caCertificateBlacklist = [
    # CVE-2026-111943
    "Comodo AAA Services root"
  ];

}
