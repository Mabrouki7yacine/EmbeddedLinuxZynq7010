# Embedded Linux on Zynq-7010 — PetaLinux 2019.1

This repository documents my PetaLinux 2019.1 setup on a **PZ-ZYNQ7000 / Zynq-7010** development board, from Vivado hardware design to booting Linux from an SD card.

## Repository structure

```text
EmbeddedLinuxZynq7010/
├── README.md
├── BootProcess.md
├── DesignFlow.md
├── system-user.dtsi
├── Scripts/
│   ├── EthStatic.sh
│   └── turnoffled.sh
└── TestCode/
    └── main.c
```

- [BootProcess.md](BootProcess.md): Linux boot process and Zynq boot files.
- [DesignFlow.md](DesignFlow.md): PetaLinux project creation, configuration, build, and SD card deployment.
- [system-user.dtsi](system-user.dtsi): Device Tree additions for GPIO LEDs, keys, EEPROM, and USB Host.
- [TestCode/main.c](TestCode/main.c): Simple userspace C program for cross-compilation and execution on the board.
- [Scripts/EthStatic.sh](Scripts/EthStatic.sh): Assigns `10.1.1.3` to `eth0` for a direct Ethernet connection.
- [Scripts/turnoffled.sh](Scripts/turnoffled.sh): Turns off both Device Tree GPIO LEDs.

## Cross-compile `TestCode/main.c` and run it on Zynq

The cross-compilation method below follows the approach used in my [PetaLinux character-device-driver repository](https://github.com/Mabrouki7yacine/petalinux-character-device-driver): use the ARM Linux cross-compiler on Ubuntu, then transfer the executable over SSH/SCP.

### 1. Prepare the compiler (Ubuntu PC or Ubuntu 18.04 Docker container)

```bash
sudo apt update
sudo apt install -y gcc-arm-linux-gnueabihf binutils-arm-linux-gnueabihf
arm-linux-gnueabihf-gcc --version
```

If working inside the PetaLinux Docker container, you may also source PetaLinux's settings:

```bash
source /opt/pkg/petalinux/2019.1/settings.sh
```

### 2. Compile the application

From the root of this repository:

```bash
arm-linux-gnueabihf-gcc -Wall -Wextra -O2 TestCode/main.c -o TestCode/main
file TestCode/main
```

`file` should report a **32-bit ARM ELF** executable.

### 3. Transfer to the board

Connect the board and the Ubuntu PC through Ethernet. With a router, DHCP assigns the board an IP address by default. For a direct connection, use `Scripts/EthStatic.sh` from UART to set the board IP to `10.1.1.3` and configure your PC as `10.1.1.2`.

```bash
scp -O \
  -oHostKeyAlgorithms=+ssh-rsa \
  -oPubkeyAcceptedAlgorithms=+ssh-rsa \
  TestCode/main root@10.1.1.3:/home/root/
```

The `-O` flag forces the legacy SCP protocol for compatibility with older SSH servers; the host-key options are needed only if your old PetaLinux SSH server rejects modern defaults. Replace the IP if necessary.

### 4. Execute on Zynq

```bash
ssh -oHostKeyAlgorithms=+ssh-rsa root@10.1.1.3
cd /home/root
chmod +x main
./main
```

If the executable cannot start due to a runtime-library mismatch, use the **PetaLinux 2019.1 SDK/sysroot** for cross-compilation instead of your distribution's generic ARM compiler.

## Notes

- The `system-user.dtsi` content is maintained in its **own file**, not duplicated in the Markdown documentation.
- Boot files are copied to the SD card's **FAT32** partition; `rootfs.tar.gz` is extracted to its **EXT4** partition.
- Kernel-only updates usually require replacing `image.ub`, not overwriting the persistent EXT4 root filesystem.

## Ethernet and LED control

DHCP is enabled by default when the board is connected to a router. For a direct PC connection, log in through UART to assign a static IP. You can also turn off the LEDs from UART if you want. See [DesignFlow.md — Ethernet configuration](DesignFlow.md#13--ethernet-configuration) and [DesignFlow.md — Turn off the LEDs](DesignFlow.md#14--turn-off-the-leds-optional).
