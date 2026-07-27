# Alienware 17 R4 Windows Wi-Fi Fix

This repository documents a practical recovery path for an Alienware 17 R4 laptop whose Wi-Fi adapter fails to start with Windows Device Manager error Code 10 and Kernel-PnP event 411.

## What the error means

The Windows event log entry below is a strong sign that the Wi-Fi device is present but the driver stack is failing during plug-and-play initialization:

- Device had a problem starting
- Driver package: oem4.inf
- Service: Qcamain10x64
- Upper filter: vwifibus
- Problem: 0xA
- Problem Status: 0xC0000001

That usually points to a corrupted, mismatched, or stale Wi-Fi driver, often after a Windows update or a driver update from Device Manager.

## Recovery steps

1. Open Device Manager and uninstall the Wi-Fi adapter.
   - Go to Network adapters.
   - Right-click the wireless adapter, choose Uninstall device, and select Delete the driver software for this device if shown.
   - Reboot the laptop.

2. Install the official Dell/Alienware Wi-Fi driver.
   - Download the driver for the exact Alienware 17 R4 model from Dell Support.
   - Prefer the Dell/Alienware package over the generic Microsoft driver.
   - If Windows keeps replacing it with a bad driver, hide the update or install the package manually.

3. Update BIOS and chipset firmware.
   - Install the latest BIOS and chipset drivers from Dell Support before trying the Wi-Fi driver again.

4. Remove stale driver packages that are associated with the broken Qualcomm/Atheros stack.
   - This repository includes a helper script for that purpose: scripts/fix-wifi.ps1

## Helper script

Run the helper script from an elevated PowerShell window:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\fix-wifi.ps1 -DeleteDriverPackages
```

If you already have a specific driver INF file, install it directly:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\fix-wifi.ps1 -DriverInf C:\drivers\wifi\oem.inf
```

The script will:
- remove the currently detected wireless device from Device Manager
- optionally back up and rename stale Wi-Fi driver packages in the INF folder
- optionally install a driver package from a local INF file
- reboot the machine automatically by default so Windows can rediscover the adapter (use -NoReboot to skip the restart)

## Notes

If the adapter still shows Code 10 after a clean reinstall, the underlying issue may be hardware-related or a deeper BIOS/firmware problem. In that case, a BIOS update or a hardware inspection is the next step.
