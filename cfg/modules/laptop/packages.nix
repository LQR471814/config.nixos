{ pkgs, ... }:
{
  nixpkgs.overlays = [ (import ../../support/overlays.nix) ];

  environment.systemPackages = with pkgs; [
    sandbar
    wlr-randr
    wl-clipboard
    tofi
    upower
    brightnessctl
    papirus-icon-theme
    grim
    slurp
    lswt
    egl-wayland
    qt5.qtwayland
    libdrm
    xrdb
    at-spi2-core
    accerciser
    arduino-ide
    xhost
    lxqt.lxqt-sudo
    wayland-utils
    gparted
    saleae-logic-2
    alacritty
    wireshark
    qemu
    virt-viewer
    android-tools
  ];
}
