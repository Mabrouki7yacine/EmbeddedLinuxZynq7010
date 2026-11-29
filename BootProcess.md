# Linux Boot Process

```text
[Power On] -> [Processor Boot ROM] -> [FSBL] -> [U-Boot] -> [Linux Kernel] -> [OS / RootFS]
```

**Processor Boot ROM:** aka the on-chip boot ROM. It reads the hardware boot-mode strapping pins and loads the FSBL from the selected boot device into on-chip memory (OCM) to start it.

**FSBL:** First Stage BootLoader. Its main role is initializing the DDR RAM, configuring required PS hardware, optionally programming the PL bitstream, and loading U-Boot properly.

**U-Boot:** loads the Linux kernel and device tree from storage and hands control over to the Linux kernel.

**Linux Kernel:** manages hardware resources safely and efficiently. It initializes memory management (MMU and virtual memory), reads the device tree to discover hardware, initializes device drivers, and starts scheduling and userspace initialization.

**RootFS:** the complete directory structure that contains software apps, libraries and config files. Those are userspace programs that run on top of the kernel. Details:

- **System Initialization (`init`):** run init process and read config files to determine which programs will run automatically.
- **Network & Services:** configure IP address, bring up network interfaces and launch system daemons (like `sshd` for remote login).
- **Launch Apps.**

**Device Tree:** is a Linux hardware-description mechanism. The compiled device tree is loaded into memory by U-Boot and parsed by the Linux kernel during initialization to discover devices and match their drivers. It is **data, not executable code**.

**Zynq Linux system:** contains PS and PL components. The boot chain runs on the PS (Boot ROM, FSBL, U-Boot, Linux kernel, rootfs), while the PL is configured using the `.bit` bitstream. The PS software can then communicate with logic in the PL.

- **`.bit`** = FPGA/PL hardware configuration
- **`.dtb`** = compiled device tree blob
- **`BOOT.BIN`** = bootable Zynq image; typically FSBL + optional bitstream + U-Boot
- **`image.ub`** = FIT image; in this PetaLinux setup, bundles Linux kernel + device tree (and may contain an initramfs in other configurations)
