# A typical Design flow is as follow :

## 1- Create hardware platform on vivado design suite to get the HW description file (.hdf)

u'll find the .hdf file i used in this repo (if included).

## 2- Run source /opt/pkg/petalinux/2019.1/settings.sh to set Petalinux run env

```bash
source /opt/pkg/petalinux/2019.1/settings.sh
```

## 3- Create Petalinux project with : petalinux-create -t project --template zynq -n ProjectName

```bash
petalinux-create -t project --template zynq -n ProjectName
cd ProjectName
```

`-t` is for type, `--template` for indicating the platform template, `-n` for project name.

## 4- Import hdf into Petalinux project and configure it using the following cmd :

Put the exported `.hdf` inside a directory (for example `../hdf/`), then run:

```bash
petalinux-config --get-hw-description=../hdf/
```

a menu will pop up u change one thing only :

```text
Image Packaging Configuration
    → Root filesystem type
        → SD card
```

so changes made to rootfs persist after shutdown or reboot **when the rootfs is installed on the EXT4 SD card partition**.

## 5- Configure linux kernel : petalinux-config -c kernel

```bash
petalinux-config -c kernel
```

### Features we enabled :

**USB CDC ACM**

```text
Device Drivers
└── USB support
    └── <*> USB Modem (CDC ACM) support
```

**ESP32 USB Serial (CH341)**

```text
Device Drivers
└── USB support
    └── USB Serial Converter support
        └── <*> USB Winchiphead CH341 Single Port Serial Driver
```

**USB Webcam (UVC)**

```text
Device Drivers
└── Multimedia support
    └── Media USB Adapters
        ├── <*> USB Video Class (UVC)
        └── [*] UVC input events device support
```

### Features we disabled :

**DRM Graphics**

```text
Device Drivers
└── Graphics support
    └── < > Direct Rendering Manager
```

**Sound / ALSA**

```text
Device Drivers
└── < > Sound card support
```

## 6- Configure linux rootfs : petalinux-config -c rootfs

```bash
petalinux-config -c rootfs
```

we don't need to change anything here. The root login password for **this setup** is `root` (verify your own image configuration).

## 7- Configure device tree file

to config device tree inside the project folder modify this file :

```text
project-spec/meta-user/recipes-bsp/device-tree/files/system-user.dtsi
```

Copy the contents of [system-user.dtsi](system-user.dtsi) from this repo into that file.

The device tree file configures two GPIO LED's, 2 Keys, EEPROM and USB0.

## 8- Build the project : petalinux-build

This command builds the Linux kernel, Device Tree, root filesystem and other PetaLinux components. After compilation finishes the generated images are located in the project's `images/linux/` directory.

```bash
petalinux-build
```

## 9- Create BOOT.BIN: petalinux-package --boot --fsbl --fpga --u-boot --force

```bash
petalinux-package --boot --fsbl --fpga --u-boot --force
```

- `--boot`: packages a boot image (`BOOT.BIN` by default) using bootgen
- `--fsbl`: specifies location of fsbl image file or uses default at `images/linux/zynq_fsbl.elf`
- `--fpga`: includes bitstream file or uses default at `images/linux/system.bit`
- `--u-boot`: includes U-Boot image or uses default at `images/linux/u-boot.elf`
- `--force`: overwrites an existing output `BOOT.BIN` without prompting.

## 10- Creating an SD Boot Card:

inside your project directory :

```bash
cd ~/petalinux_projects/PZ_USB_CDC
```

Make sure your SD card's **FAT32 boot** and **EXT4 rootfs** partitions are mounted at the paths below. The mount paths are specific to my Ubuntu PC.

copy to FAT32 partition :

```bash
sudo cp images/linux/BOOT.BIN /media/yacine/boot/
sudo cp images/linux/image.ub /media/yacine/boot/
```

verify :

```bash
ls -lh /media/yacine/boot/
```

copy to ext4 partition :

```bash
sudo tar -xzpf images/linux/rootfs.tar.gz -C /media/yacine/rootfs/
```

**Note:** Extracting a full rootfs over an existing persistent rootfs can overwrite files/configuration. Back up changes before doing this.

verify :

```bash
ls -lh /media/yacine/rootfs/
```

Safely unmount the SD card:

```bash
sync
sudo umount /media/yacine/boot
sudo umount /media/yacine/rootfs
```

## 11- Test and play with linux :

plug sd card on your zynq7010 board and make sure the SoC will boot from sd card using correct strapping pin config. connect your board eth0 (PS) to your network, wait a bit and ssh or use the uart port (115200 8N1). u may use any serial terminal :

```bash
picocom -b 115200 /dev/ttyUSB0
```

(modify to match your uart port)

u'll see many log messages; wait until login, enter `root` and the password configured for this image (`root` in this setup).

## 12- Cross-compile a test C program

See [README.md — Cross-compile `TestCode/main.c`](README.md#cross-compile-testcodemainc-and-run-it-on-zynq) for the complete commands, including SCP and SSH options for PetaLinux 2019.1.

## 13- Ethernet configuration

If your board is connected to a router, **DHCP is enabled by default**. The router will assign an IP address to the Zynq board automatically. You can then connect to it using SSH.

Alternatively, for a direct Ethernet connection to your PC without a router, use a **static IP address**. First, connect to the board using the UART terminal and log in as `root`.

On the Zynq UART terminal, run:

```bash
vi /etc/udhcpc.d/90static
```
Press i and paste content included [Scripts/Static.sh](Scripts/Static.sh) and to save and exit press escape button and enter :wq finally press enter and run on the board:

```bash
chmod +x /etc/udhcpc.d/90static
```
Reboot now :

```bash
reboot
```
After Login again check if everything worked correctly u should see an output that corresponds to static config we made:

```bash
ifconfig eth0 | grep "inet "
```
Configure your PC's Ethernet interface with an IP on the same network, e.g. `10.1.1.2/24`

You can now SSH to the board at `10.1.1.3`. This `ifconfig` setting is temporary and must be applied again after reboot.

## 14- Turn off the LEDs (optional)

From the Zynq UART terminal, run:

```bash
echo 0 > /sys/class/leds/led0/brightness
echo 0 > /sys/class/leds/led1/brightness
```

Or run the included [Scripts/turnoffled.sh](Scripts/turnoffled.sh) if it is on the board:

```bash
./turnoffled.sh
```

To copy scripts to the board once Ethernet/SSH is available, run from your PC (replace the IP if using DHCP):

```bash
scp -O -oHostKeyAlgorithms=+ssh-rsa -r Scripts root@10.1.1.3:/home/root/
```

Alternatively, place the scripts in `/home/root/Scripts/` on the SD card's EXT4 partition before booting, then execute them through UART.
