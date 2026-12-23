.PHONY: all control
all: arch-rootfs

VM_HOME=$(HOME)/.ide/firecracker-vms
VM_KERNELS_DIR=$(VM_HOME)/kernels
VM_ROOTFS_DIR=$(VM_HOME)/rootfs
VM_ROOTFS_VERSION=v3

VM_ROOTFS_ARCH=$(VM_ROOTFS_DIR)/archlinux-$(VM_ROOTFS_VERSION).squashfs
VM_ROOTFS_BUILD_ARCH_OCI_TAG=localhost/isodevenv/rootfs/firecracker/archlinux:latest
VM_ROOTFS_BUILD_ARCH_CONTAINER=isodevenv-firecracker-rootfs-build-archlinux

rootfs-image-arch:
	rm -f $(VM_ROOTFS_ARCH)
	mkdir -p $(VM_ROOTFS_DIR)
	./bin/dump-ssh-pubkeys.sh > ./src/rootfs/ssh/authorized_keys
	podman build --no-hostname --no-hosts --dns=none -t $(VM_ROOTFS_BUILD_ARCH_OCI_TAG) -f Containerfile.arch ./src/rootfs
	podman create --replace --name $(VM_ROOTFS_BUILD_ARCH_CONTAINER) $(VM_ROOTFS_BUILD_ARCH_OCI_TAG)
	podman export $(VM_ROOTFS_BUILD_ARCH_CONTAINER) | sqfstar -comp zstd $(VM_ROOTFS_ARCH)
	podman rm -f $(VM_ROOTFS_BUILD_ARCH_CONTAINER)

KERNEL_LINE=7.x
KERNEL_VERSION=7.4
KERNEL_DOWNLOAD_URL=https://cdn.kernel.org/pub/linux/kernel/v$(KERNEL_LINE)/linux-$(KERNEL_VERSION).tar.xz
KERNEL_BUILD_DIR=.kernel-build/$(KERNEL_VERSION)
KERNEL_BUILD_MAKEFILE=$(KERNEL_BUILD_DIR)/Makefile
VM_KERNEL_CONFIG=$(KERNEL_BUILD_DIR)/.config
VM_KERNEL_VMLINUX=$(VM_KERNELS_DIR)/vmlinux-$(KERNEL_VERSION)
VM_KERNEL_BZIMAGE=$(VM_KERNELS_DIR)/bzImage-$(KERNEL_VERSION)

$(KERNEL_BUILD_MAKEFILE):
	mkdir -p $(KERNEL_BUILD_DIR)
	curl -fL ${KERNEL_DOWNLOAD_URL} | tar -xJf - -C $(KERNEL_BUILD_DIR) --strip-components=1

$(VM_KERNEL_CONFIG): $(KERNEL_BUILD_MAKEFILE)
	cp -f src/kconfig $(VM_KERNEL_CONFIG)
	make -C $(KERNEL_BUILD_DIR) -j$$(nproc) olddefconfig

$(VM_KERNEL_VMLINUX): $(KERNEL_BUILD_MAKEFILE) $(VM_KERNEL_CONFIG)
	mkdir -p $(VM_KERNELS_DIR)
	make -C $(KERNEL_BUILD_DIR) -j$$(nproc) vmlinux
	cp -f $(KERNEL_BUILD_DIR)/vmlinux $(VM_KERNEL_VMLINUX)

$(VM_KERNEL_BZIMAGE): $(KERNEL_BUILD_MAKEFILE) $(VM_KERNEL_CONFIG)
	mkdir -p $(VM_KERNELS_DIR)
	make -C $(KERNEL_BUILD_DIR) -j$$(nproc) bzImage
	cp -f $(KERNEL_BUILD_DIR)/arch/x86/boot/bzImage $(VM_KERNEL_BZIMAGE)

kernel-bzImage: $(VM_KERNEL_BZIMAGE)
kernel-vmlinux: $(VM_KERNEL_VMLINUX)

clean: control
	rm -rf .kernel-build
	podman rm -f $(VM_ROOTFS_BUILD_ARCH_CONTAINER)
	podman image rm -f $(VM_ROOTFS_BUILD_ARCH_OCI_TAG)
