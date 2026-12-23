#!/bin/bash

set -Eeuo pipefail

vms_home="$HOME/.ide/qemu-vms"

# TODO: Find kernels and rootfs automatically
vm_kernel="$vms_home/kernels/bzImage-7.4"
vm_rootfs_disk="$vms_home/rootfs/archlinux-v3.squashfs"
vm_scratchfs_disk=""
vm_scratchfs_size="15G"

vm_ram_size="4G"
vm_cpus="6"
vm_arch="microvm,pic=off,pit=off,rtc=off"

vm_static_ip="10.0.2.10"
vm_gateway_ip="10.0.2.2"
vm_hostfwd_addr="127.0.0.1"
vm_hostfwd_ssh="10022"

bail() {
    >&2 echo "Use --help for more details"
    exit 1
}

help() {
	echo "Usage of QEMU IDE VM Launch Script:"
	script_name=$(basename "$0")
	echo "Example: $script_name my-org"
	echo "Options: \n"
	echo "-k --kernel : Path to a kernel to boot"
	echo "-f --rootfs : Path to a rootfs to use"
	echo "--ram : Sets VM RAM size. Defaults: 4G"
	echo "--cpus : Sets VM CPU core count. Defaults: 6"
	echo "--no-scratch : Disables scratch disk for readonly rootfs. Makes a VM effectively readonly"
	echo "--scratch-size : Sets size of a scratch disk used with a readonly rootfs"
	echo "--reset-scratch : Triggers scratch disk reset on each VM boot"
	echo "-s --ssh-port : Sets host port responsible for SSH forwarding. Default: 10022"
	echo "-p --forward-port : Additional ports to forward as is (same port number on both host and guest)"
	echo "\nThe rest of arguments is passed to QEMU as is."
	exit 0
}

cli_pargs=()
cli_flag_no_scratch=0
cli_flag_reset_scratch=0
cli_forward_ports=()
cli_qemu_args=()

while [[ $# -gt 0 ]]; do
  case $1 in
    -k|--kernel)
      vm_kernel="$2"
      shift 2
      ;;
    -f|--rootfs)
      vm_rootfs_disk="$2"
      shift 2
      ;;
    --ram)
      vm_ram_size="$2"
      shift 2
      ;;
    --cpus)
      vm_cpus="$2"
      shift 2
      ;;
    --no-scratch)
      cli_flag_no_scratch=1
      shift
      ;;
    --scratch-size)
      cli_flag_no_scratch=0
      vm_scratchfs_size="$2"
      shift 2
      ;;
    --reset-scratch)
      cli_flag_no_scratch=0
      cli_flag_reset_scratch=1
      shift
      ;;
    -s|--ssh-port)
      vm_hostfwd_ssh="$2"
      shift 2
      ;;
    -p|--forward-port)
      cli_forward_ports+=("$2")
      shift 2
      ;;
    -h|--help)
      help
      ;;
    -*|--*)
      cli_qemu_args+=("$1")
      shift
      ;;
    *)
      cli_pargs+=("$1")
      shift
      ;;
  esac
done

if (( ${#cli_pargs[@]} < 1 )); then
    >&2 echo "Illegal number of parameters"
    bail
fi

vm_name="${cli_pargs[0]}"
if [[ ! -n $vm_name ]]; then
    >&2 echo "VM name must be provided"
    bail
fi

vm_workdir="$vms_home/machines/$vm_name"
if [[ ! -d $vm_workdir ]]; then
	mkdir -p "$vm_workdir"
fi

if [[ ! -f $vm_kernel ]]; then
    >&2 echo "Error: Kernel location '$vm_kernel' doesn't exist!"
    bail
fi

if [[ ! -f $vm_rootfs_disk ]]; then
    >&2 echo "Error: Kernel RootFS '$vm_rootfs_disk' doesn't exist!"
    bail
fi

kernel_ip="ip=$vm_static_ip::$vm_gateway_ip:255.255.255.0::eth0:off"
vm_cmdline="console=ttyS0 reboot=k panic=1 pci=off loglevel=3 $kernel_ip"
vm_drives=(-device virtio-blk-device,drive=vda)

if [[ $vm_rootfs_disk = *.squashfs ]]; then

    >&2 echo "Notice: Rootfs is readonly"
    vm_cmdline+=" root=/dev/vda ro rootfstype=squashfs"
    vm_drives+=(-drive id=vda,file=$vm_rootfs_disk,format=raw,if=none,readonly=on)

    if (( ! $cli_flag_no_scratch )) ; then

        vm_scratchfs_disk="$vm_workdir/scratch.ext4"

        if (( $cli_flag_reset_scratch )) && [[ -f $vm_scratchfs_disk ]]; then
            rm $vm_scratchfs_disk
        fi

        if [[ ! -f $vm_scratchfs_disk ]]; then
            >&2 echo "Notice: Scratch disk is being created..."
            fallocate -l $vm_scratchfs_size $vm_scratchfs_disk
            /usr/sbin/mkfs.ext4 -E "root_owner=0:0" $vm_scratchfs_disk
        fi

    else
        >&2 echo "Notice: No scratch disk added. VM is read-only."
    fi

    if [[ -n $vm_scratchfs_disk ]]; then
        >&2 echo "Notice: Use OverlayInit"
        vm_cmdline+=" init=/usr/libexec/overlay-init"
        vm_drives+=(-device virtio-blk-device,drive=vdb)
        vm_drives+=(-drive id=vdb,file=$vm_scratchfs_disk,format=raw,if=none)
    fi

else
    vm_cmdline+=" root=/dev/vda rw"
    vm_drives+=(-drive id=vda,file=$vm_rootfs_disk,format=raw,if=none)
fi

vm_hostfwd="hostfwd=tcp:$vm_hostfwd_addr:$vm_hostfwd_ssh-$vm_static_ip:22"

for port in "${cli_forward_ports[@]}"; do
    vm_hostfwd+=",hostfwd=tcp:$vm_hostfwd_addr:$port-$vm_static_ip:$port"
done

exec qemu-system-x86_64 \
	-name "$vm_name" \
    -M "$vm_arch" \
    -enable-kvm \
    -cpu host \
    -m "$vm_ram_size" \
    -smp "$vm_cpus" \
    -nographic \
    -no-reboot \
    -kernel "$vm_kernel" \
    -append "$vm_cmdline" \
    ${vm_drives[@]} \
    -device virtio-net-device,netdev=vmnic \
    -netdev user,id=vmnic,$vm_hostfwd \
    ${cli_qemu_args[@]}
