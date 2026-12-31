{ pkgs, ... }:
{
  virtualisation = {
    docker.enable = false;
    podman = {
      enable = true;
      dockerCompat = true;
      dockerSocket.enable = true;
    };
  };

  # Delegate=yes must be set for `user.scope` because podman process runs
  # underneath it and must delegate cgroup for kind
  systemd.services."user.scope".serviceConfig.Delegate = true;

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  environment.systemPackages = [
    pkgs.gvisor
  ];
}
