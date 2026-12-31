{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    curl
    home-manager
    bc
    gnumake
    git
    busybox
    wireguard-tools
    lm_sensors
    s-tui
    linuxKernel.packages.linux_zen.cpupower
    screen
    iotop
    arp-scan
    iftop
    usbutils
    hwdata
    ethtool
    wakeonlan
    tcpdump
    virtio-win
    iw
    docker-compose
  ];

  programs.neovim = {
    enable = true;
    defaultEditor = true;
  };
}
