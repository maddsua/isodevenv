#!/bin/bash

set -Eeuo pipefail

vm_home="$HOME/.ide/firecracker-vms"
vm_kernels_dir="$vm_home/kernels"
vm_rootfs_dir="$vm_home/rootfs"

# TODO: Find kernels and rootfs automatically
vm_kernel="$vm_kernels_dir/vmlinux-7.4"
vm_rootfs="$vm_rootfs_dir/archlinux-v3.squashfs"

vm_workdir="$1"

if [ -z $vm_workdir ]; then
	echo "ERROR: VM not supplied"
	exit 1
elif [[ $vm_workdir == "." ]]; then
	vm_workdir=$(pwd)
elif [[ $vm_workdir == ./* ]] || [[ $vm_workdir == /* ]]; then
	vm_workdir=$(realpath "$vm_workdir")
else
	vm_workdir="$vm_home/machines/$vm_workdir"
fi

if [ ! -d $vm_workdir ]; then
	echo "ERROR: VM directory doesn't exist ($vm_workdir)"
	exit 1
fi

# TODO: Sync with config / pull from it
vm_ns_id="${2:-0}"
vm_name="vm$vm_ns_id"
vm_ns_name="$vm_name-ns"

vm_ns_path="/run/netns/$vm_ns_name"
if [ -e $vm_ns_path ]; then
	ip netns del $vm_ns_name
fi

vm_netns_prefix="10.22.$vm_ns_id"

ip netns add $vm_ns_name

ip netns exec $vm_ns_name sysctl -w net.ipv4.ip_forward=0
ip netns exec $vm_ns_name sysctl -w net.ipv6.conf.all.disable_ipv6=1
ip netns exec $vm_ns_name sysctl -w net.ipv6.conf.default.disable_ipv6=1

vm_veth_name="vmeth$vm_ns_id"
vm_veth_ns_name="vmeth$vm_ns_id-ns"

if [ -d "/sys/class/net/$vm_veth_name" ]; then
	ip link del $vm_veth_name
fi

ip link add $vm_veth_name type veth peer name $vm_veth_ns_name

# Make sure the host doesn't have loose rp_filter enabled.
# An automated tool should restort to setting PREROUTING rules instead of bailing.
if [ "$(sysctl -n net.ipv4.conf.all.rp_filter)" == "2" ]; then
	echo "ERROR: Host overrides rp_filter with LAX. IP spoofing prevention is ineffective."
	exit 1
fi

sysctl -w net.ipv4.conf.$vm_veth_name.rp_filter=1
sysctl -w net.ipv6.conf.$vm_veth_name.disable_ipv6=1

ip link set $vm_veth_ns_name netns $vm_ns_name

ip netns exec $vm_ns_name ip link add br0 type bridge

ip netns exec $vm_ns_name ip tuntap add mode tap tap0
ip netns exec $vm_ns_name ip link set tap0 master br0

ip netns exec $vm_ns_name ip link set $vm_veth_ns_name master br0

ip netns exec $vm_ns_name ip link set br0 up
ip netns exec $vm_ns_name ip link set $vm_veth_ns_name up
ip netns exec $vm_ns_name ip link set tap0 up

ip addr add $vm_netns_prefix.1/30 dev $vm_veth_name
ip link set $vm_veth_name up

sysctl -w net.ipv4.ip_forward=1

vm_jail_root="$vm_workdir/.vmm"
if [ -d $vm_jail_root ]; then
	rm -r $vm_jail_root
fi

vm_root="$vm_jail_root/firecracker/$vm_name/root/vm"
mkdir -p $vm_root

cat /etc/isodevenv/vmconfig.default.json | sed -E "s/ip=[^ ]+/ip=$vm_netns_prefix.2::$vm_netns_prefix.1:255.255.255.252::eth0:off/" > "$vm_root/config.json"

# TODO: Use a seprate user for vmm and or map UID properly

vm_scratch_disk="$vm_workdir/scratch.ext4"
if [ ! -f $vm_scratch_disk ]; then
	fallocate -l 15G $vm_scratch_disk
	mkfs.ext4 $vm_scratch_disk
	chown 1000:1000 $vm_scratch_disk
fi

ln "$vm_scratch_disk" "$vm_root/scratch.ext4"

ln "$vm_kernel" "$vm_root/vmlinux"
ln "$vm_rootfs" "$vm_root/rootfs.squashfs"

# Set hard memory limit to half to: max=((RAM / 2) + 256M)
vm_cgroup_mem=8590196736

# Set hard CPU limit to 6 cores
vm_cgroup_cpus=6
vm_cgroup_cpu_period=100000 # should be around 100ms

exec /usr/bin/jailer \
	--id $vm_name \
	--exec-file /usr/bin/firecracker \
	--uid 1000 \
	--gid 1000 \
	--chroot-base-dir $vm_jail_root \
	--netns $vm_ns_path \
	--cgroup-version 2 \
	--cgroup memory.max=$vm_cgroup_mem \
	--cgroup cpu.max="$((vm_cgroup_cpus * vm_cgroup_cpu_period)) $vm_cgroup_cpu_period" \
	-- \
	--no-api \
	--config-file /vm/config.json
