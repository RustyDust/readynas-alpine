# RNX-Alpine

> **Note**
> Currently this only works for x86 based ReadyNAS systems!

Creates an ISO image for an automated installer that replaces ReadyNAS OS with
[Alpine Linux](https://alpinelinux.org) while at the same time

- leaving the data intact
- preserve all SMB/NFS/FTP shares
- migrating user accounts over to alpine

> **Warning**
> This is work in progress! Expect errors and problems! Notably your ReadyNAS
> may refuse to boot after running the code. So be prepared to have to do some
> restore work.

> **Destructive reset and data-safety notice**
> Every successful install formats the detected OS root array, including an
> Alpine-to-Alpine run. Before formatting, the installer briefly enables writes
> only on the data array backup select service settings and boot-recovery
> files then returns it to read-only. A failed preflight/backup aborts before
> root formatting. Keep an independent backup of irreplaceable data.

## Prerequisites

- x86 based ReadyNAS running ReadyNAS OS 6.x
- USB drive with at least 2GB of storage space
- working internet connection
- _curious and adventurous mindset highly recommended_

If booting from the USB stick during the following steps does not work, try a different (read 'older') one. Try to avoid using USB3 sticks to begin with as they will likely fail.

## Quick Start / Usage

If you want to jump right into the fry just grab the Apline 3.18 ISO image from [Releases](https://github.com/RustyDust/readynas-alpine/releases)

Follow the procedure to boot your ReadyNAS from that stick as
outlined in [NETGEAR Support: How do I use the USB Recovery Tool on my ReadyNAS OS 6 storage system?](USBRecovery.md).

If all goes well the ReadyNAS will boot from the USB stick, the converter will do its thing and when
it's done it will finish the conversion with a reboot. You then have an converted ReadyNAS that

- runs the latest stable [Alpine Linux](https://alpinelinux.org)
- can be accessed via `ssh` using `root` as the username and `password` as password
- has all the old data located in `/data`
- has the user's home data from the ReadyNAS located in `/home`
- has all the previously installed apps in `/apps` (but disabled!)
- runs all the sharing services previously enabled on the ReadyNAS (samba, nfs, ftp, rsync)

### Things to note:

1) **Installed apps are disabled**

   As noted above, apps previously installed on the ReadyNAS are transferred to the converted system
   but they are **disabled**. The reason for this is that Alpine doesn't use [systemd](https://systemd.io)
   but relies on [OpenRC](https://wiki.gentoo.org/wiki/OpenRC) instead.
   To convert between these systems automatically is nearly impossible so it's left as an eductational
   task for the user.

1) **Passwords aren't preserved/transferred**

   Because of the differences in user and group manangement it is not easy to transfer password between
   different Linux distributions, even when doing an in-place switch. Thus, the current approach is:
   - ignore all system accounts from the ReadyNAS
   - for all the "normal accounts"
     - if they exist in Alpine Linux change all the file-/directory
       ownerships to the ids used by the corresponsing Alpine users/groups

     - if they don't exist create new users/groups with ids as closely matching to the originals
       as possible. Where this doesn't work change the file/directory ownership to the ids of the
       newly created users/groups

     - all passwords for newly created users are reset to `password`. Feel free to come up with a
       better solution, I'd be grateful.

   Either way, s ince the passwords aren't transferred _**users must login once using ssh to set an
   individual password**_.

1) **No web interface (yet?)**

   The converted system will only provide the raw services like SMB, ssh, FTP and the like but no
   web based interface to manage those. Might come later as a Golang tool or whatever. I don't know yet.
   Basically the converted system is just a Linux box with the needed services enabled but no
   other amenities.

## Building

If you want to use the converter you will need to roll your own ISO, no precompiled current releases exist.

### Build requirements

- working [Alpine Linux (Stable)](https://alpinelinux.org/downloads/) system (bare metal or virtual) with
  - at least 2 virtual CPUs (the more the better)
  - at least 2 GB of RAM (the more the better)
  - at least 4 GB hard disk space (the more ... you got it by now, I guess)
  - SSD preferred but not required (it's your time after all)
  - working internet connection

- this will grant the `abuild` group passwordless unrestricted sudo on that build host, so ideally virtual

  ```
  qemu-img create -f qcow2 alpine.qcow2 16G
  qemu-system-x86_64 -m 512 -nic user,hostfwd=tcp::2222-:22 -boot once=d -cdrom alpine-standard-3.25.1-x86_64.iso -drive file=alpine.qcow2 -enable-kvm
  vncviewer 127.0.0.1:5900
  setup-alpine
  # install a basic environment including some form of ssh for later ease of copying off iso etc
  ssh root@localhost -p 2222
  ```

- `git` installed on the Alpine Linux host

### Preparing for the build

#### As user `root`

1) Login to your Alpine box as user `root`
1) clone this repo:

   `git clone https://github.com/RustyDust/readynas-alpine`

1) run the script to create the build user (optional if you already have one):

   `root_user/create_build_user.sh`

1) switch to the build user:

   `su - build`

#### As the build user

1) check out the repo again (yeah, I know ...)

   `git clone https://github.com/RustyDust/readynas-alpine`

1) make necessary/intended changes to
   - `template/genapkovl.template`
   - `template/preseed.template`

   **Note:** For debugging have a look at the code sections marked with `!!! HINT !!!`

1) When done, run the script to generate the ISO

   ```bash
   cd build_user
   ./make_iso.sh
   ```

1. Sit back and wait for approx 15 minutes

### Writing the USB

It should be possible to write the generated ISO directly to the USB block device using `dd` or `cp`
such as `cp alpine-rnos*.iso /dev/sdN` then boot into this on your ReadyNAS.
However, if this doesnt work the alternative is below;

1) Generate a ReadyNAS USB recovery device in Windows as per the recovery [here](USBRecovery.md)

1) Extract the contents of the `alpine-rnos*.iso` ISO onto the new USB recovery FAT partition

1) Within this USB drive, copy the content of `boot/syslinux` to the root level of this drive

1) Again within this USB, update the `SYSLINUX.cfg` in the root level of this drive to point to the Alpine
   kernel, initrd etc (details can be seen in `boot/` but it will need the older `append initrd=` approach)

## Submitting patches

All enhancements and improvements to this tool are very welcome!
So if you feel you can improve the general working, provide more functionality or fix some
bugs (hopefully not) feel free to submit a PR.

**Please note**

- base your PRs on the `develop` branch, **not "main"**
- sign your commits (`git commit -s`)
- provide some information about what your modifications do
