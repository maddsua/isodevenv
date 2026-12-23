# Firecracker-backed Development VM

This subdirectory includes build scripts for a Firecracker VM rootfs, its kernel as well as a VM starter script.

## Architecture

Since firecracker doesn’t support SLIRP a setup step is required. The `bin/firecracker-ide.sh` script spins up a new netns according to the diagram below and launches a fresh instance of firecracker into it. The `etc/nftables` configuration serves both as a way to tell the host how to route traffic from and to a VM, and as a restrictive firewall configuration.

<img src="./docs/net-diagram.svg" alt="Network diagram">

## Building

Building a rootfs requires podman to be installed on the system. Kernel builds require packages from `build-base` metapackage as well as `libssl-dev`, `libncurses-dev` and other shit. Use `apt build-dep linux` to get 'em.
