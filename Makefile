config:
	sudo nixos apply -y ".#$$(cat /etc/hostname)"
	# nixos switch restarts pipewire, which requires this to be restarted as well
	systemctl --user restart wayland-pipewire-idle-inhibit.service

lint:
	statix check

rm-old:
	sudo nix-env -p /nix/var/nix/profiles/system --delete-generations old
	sudo nix-collect-garbage --delete-older-than 64d
	sudo nix-collect-garbage -d
	sudo /run/current-system/bin/switch-to-configuration boot

pi-console:
	sudo socat STDIO,raw,echo=0,escape=0x1d UNIX-CONNECT:/run/pi-agent-microvm-console/serial.sock

