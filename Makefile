config:
	sudo cp -r * /etc/nixos
	cd /etc/nixos && ( \
		(test -f ./DESKTOP && \
			sudo nixos apply -y ".#lqr471814-desktop") || \
		(sudo nixos apply -y ".#lqr471814-laptop") \
	)
	# nixos switch restarts pipewire, which requires this to be restarted as well
	systemctl --user restart wayland-pipewire-idle-inhibit.service

lint:
	statix check

rm-old:
	sudo nix-env -p /nix/var/nix/profiles/system --delete-generations old
	sudo nix-collect-garbage --delete-older-than 64d
	sudo nix-collect-garbage -d
	sudo /run/current-system/bin/switch-to-configuration boot
