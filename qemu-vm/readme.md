# QEMU-backed Development VM

Workspace isolation using QEMU is the easiest one to deal with. After figuring out a basic configuration all that’s left to do is generate an appropriate rootfs, compile the kernel and just run that microvm. Ports can be forwarded as needed by both VM port forwarding and through the IDE (Zed, VS Code and maybe many more).

Build scripts and sources are pretty much the same as for Firecracker but are kept separate in order to avoid mental overhead of working with two significantly separate VM architectures at the same time.
