#!/bin/bash
# SE95 Overlays Build Script for gtaxlwifi (LineageOS 24.0)
# Run on any cloud VM (Oracle Cloud Free Tier, Hetzner, etc.)
# Usage: bash <(curl -s https://raw.githubusercontent.com/ilovesquishmallows3335/SE95-gtaxlwifi/main/build-overlays.sh)

set -e

echo "=== SE95 Overlays Build for gtaxlwifi (LineageOS 24.0) ==="
echo "Target: Samsung Galaxy Tab A 10.1 2016 (SM-T580, gtaxlwifi)"
echo ""

# Check disk space
echo "=== Checking disk space ==="
df -h / | tail -1

# Install dependencies
echo "=== Installing dependencies ==="
apt-get update && apt-get install -y repo git python3 openjdk-17-jdk wget curl

# Setup source
echo "=== Setting up LineageOS 24.0 source ==="
mkdir -p ~/rom && cd ~/rom

# Initialize LineageOS 24.0 (shallow clone)
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --depth=1

# Add maintainer's local manifests
echo "=== Adding maintainer local manifests ==="
mkdir -p .repo/local_manifests
cat > .repo/local_manifests/gtaxlwifi.xml << "EOXML"
<?xml version="1.0" encoding="UTF-8"?>
<manifest>
  <project path="device/samsung/gtaxlwifi" name="alessandro-fontana/android_device_samsung_gtaxlwifi"
           remote="github" revision="lineage-24.0" />
  <project path="kernel/mainline/exynos7870-mainline" name="alessandro-fontana/linux-exynos7870"
           remote="github" revision="gtaxlwifi/7.3" clone-depth="1" />
  <project path="external/gtaxl-loader" name="alessandro-fontana/android_external_gtaxl-loader"
           remote="github" revision="lineage-24.0" />
  <project path="device/mainline/common" name="LineageOS/android_device_mainline_common"
           remote="github" revision="lineage-24.0" />
  <project path="hardware/mainline/common" name="LineageOS/android_hardware_mainline_common"
           remote="github" revision="lineage-24.0" />
  <project path="kernel/mainline/configs" name="LineageOS/android_kernel_mainline_configs"
           remote="github" revision="lineage-24.0" />
  <project path="external/minigbm-upstream" name="LineageOS/android_external_minigbm-upstream"
           remote="github" revision="lineage-24.0" />
  <project path="external/drm_hwcomposer-upstream" name="LineageOS/android_external_drm_hwcomposer-upstream"
           remote="github" revision="lineage-24.0" />
  <project path="external/mesa" name="LineageOS/android_external_mesa"
           remote="github" revision="lineage-24.0" />
  <project path="external/linux-firmware-mainline" name="LineageOS/android_external_linux-firmware-mainline"
           remote="github" revision="lineage-24.0" />
  <project path="hardware/linaro/libpm" name="LineageOS/android_hardware_linaro_libpm"
           remote="github" revision="lineage-24.0" />
  <project path="vendor/mainline" name="LineageOS/android_vendor_mainline"
           remote="github" revision="lineage-24.0" />
  <project path="external/alsa-lib" name="LineageOS/android_external_alsa-lib"
           remote="github" revision="lineage-24.0" />
  <project path="external/alsa-ucm-conf" name="LineageOS/android_external_alsa-ucm-conf"
           remote="github" revision="lineage-24.0" />
  <project path="external/tinyhal" name="LineageOS/android_external_tinyhal"
           remote="github" revision="lineage-24.0" />
  <project path="external/libdisplay-info-upstream" name="LineageOS/android_external_libdisplay-info-upstream"
           remote="github" revision="lineage-24.0" />
  <project path="prebuilts/mesa-build-dep" name="LineageOS/android_prebuilts_mesa-build-dep"
           remote="github" revision="lineage-24.0" />
  <remove-project name="platform/external/libcamera" />
  <project path="external/libcamera" name="alessandro-fontana/android_external_libcamera"
           remote="github" revision="lineage-24.0" />
</manifest>
EOXML

# Sync source (shallow)
echo "=== Syncing source (this takes 10-20 minutes) ==="
repo sync -j$(nproc) --current-branch --no-tags --no-clone-bundle --prune -c

# Copy overlay source from this repo
echo "=== Copying overlay source ==="
# The overlay source should be in the current directory (cloned repo)
if [ -d "/workspace/vendor/overlay/SE95" ]; then
    cp -r /workspace/vendor/overlay/SE95 ~/rom/vendor/overlay/
elif [ -d "$HOME/SE95-gtaxlwifi/vendor/overlay/SE95" ]; then
    cp -r $HOME/SE95-gtaxlwifi/vendor/overlay/SE95 ~/rom/vendor/overlay/
elif [ -d "$PWD/vendor/overlay/SE95" ]; then
    cp -r $PWD/vendor/overlay/SE95 ~/rom/vendor/overlay/
else
    echo "ERROR: Overlay source not found. Clone the SE95-gtaxlwifi repo first."
    exit 1
fi

# Build overlays
echo "=== Building 7 SE95 overlays ==="
cd ~/rom
source build/envsetup.sh
lunch lineage_gtaxlwifi-userdebug
mka SE95FrameworkOverlay SE95SystemUIOverlay SE95SettingsOverlay \
    SE95ContactsOverlay SE95DialerOverlay SE95DocumentsUIOverlay \
    SE95CalculatorOverlay -j$(nproc)

# Package artifacts
echo "=== Packaging artifacts ==="
OUT="out/target/product/gtaxlwifi/product/overlay"
mkdir -p ~/artifacts/system/product/overlay
mkdir -p ~/artifacts/system/fonts
mkdir -p ~/artifacts/system/media/wallpapers

cp -r "$OUT/SE95"* ~/artifacts/system/product/overlay/

# Copy assets if available
if [ -d "/workspace/assets/fonts" ]; then
    mkdir -p ~/artifacts/system/fonts
    cp /workspace/assets/fonts/* ~/artifacts/system/fonts/ 2>/dev/null
fi
if [ -f "/workspace/assets/media/bootanimation.zip" ]; then
    mkdir -p ~/artifacts/system/media
    cp /workspace/assets/media/bootanimation.zip ~/artifacts/system/media/ 2>/dev/null
fi
if [ -d "/workspace/assets/media/wallpapers" ]; then
    mkdir -p ~/artifacts/system/media/wallpapers
    cp -r /workspace/assets/media/wallpapers/* ~/artifacts/system/media/wallpapers/ 2>/dev/null
fi

# Create module files
cat > ~/artifacts/module.prop << 'EOMP'
id=se95-theme
name=Samsung Experience 9.5 Theme
version=1.0
versionCode=1
author=lovesquishmallows3335
description=SE 9.5 theme for LineageOS 24 (gtaxlwifi) - full theming
minMagisk=25000
EOMP

cat > ~/artifacts/customize.sh << 'EOFS'
#!/system/bin/sh
SKIPMOUNT=false
PROPFILE=false
POSTFSDATA=true
LATESTARTSERVICE=false
ui_print "Installing Samsung Experience 9.5 Theme..."
ui_print "Target: LineageOS 24 / Android 17 (gtaxlwifi)"
EOFS

mkdir -p ~/artifacts/META-INF/com/google/android
cat > ~/artifacts/META-INF/com/google/android/updater-script << 'EOUS'
# SE 9.5 Theme for LineageOS 24 - gtaxlwifi
ui_print("**************************************************");
ui_print("  Samsung Experience 9.5 Theme");
ui_print("  LineageOS 24 / Android 17");
ui_print("  gtaxlwifi (SM-T580/585)");
ui_print("**************************************************");
ui_print(" ");
ifelse(getprop("ro.product.device") == "gtaxlwifi" || getprop("ro.build.product") == "gtaxlwifi", ui_print("✓ Device: gtaxlwifi"), abort("✗ This package is for gtaxlwifi only."));
ui_print(" ");
ui_print("Mounting partitions...");
run_program("/sbin/mount", "-o", "rw", "/dev/block/mapper/system", "/system_root");
run_program("/sbin/mount", "-o", "rw", "/dev/block/mapper/product", "/product");
run_program("/sbin/mount", "-o", "rw", "/dev/block/mapper/vendor", "/vendor");
ui_print(" ");
ui_print("Installing SE 9.5 overlays...");
package_extract_dir("system/product/overlay", "/product/overlay");
set_metadata_recursive("/product/overlay", "uid", 0, "gid", 0, "dmode", 0755, "fmode", 0644, "selabel", "u:object_r:system_file:s0");
ui_print("Installing fonts, bootanimation, wallpapers...");
package_extract_dir("system/fonts", "/system_root/fonts");
set_metadata_recursive("/system_root/fonts", "uid", 0, "gid", 0, "dmode", 0755, "fmode", 0644, "selabel", "u:object_r:system_file:s0");
package_extract_file("system/media/bootanimation.zip", "/system_root/media/bootanimation.zip");
set_metadata("/system_root/media/bootanimation.zip", "uid", 0, "gid", 0, "mode", 0644, "selabel", "u:object_r:system_file:s0");
package_extract_dir("system/media/wallpapers", "/system_root/media/wallpapers");
set_metadata_recursive("/system_root/media/wallpapers", "uid", 0, "gid", 0, "dmode", 0755, "fmode", 0644, "selabel", "u:object_r:system_file:s0");
ui_print(" ");
ui_print("Finalizing...");
run_program("/sbin/sync");
run_program("/sbin/umount", "/system_root");
run_program("/sbin/umount", "/product");
run_program("/sbin/umount", "/vendor");
ui_print(" ");
ui_print("**************************************************");
ui_print("  Samsung Experience 9.5 installed!");
ui_print("  Reboot to enjoy TouchWiz on Android 17");
ui_print("**************************************************");
EOUS

echo ""
echo "=== BUILD COMPLETE! ==="
echo "Artifacts ready in: ~/artifacts"
echo ""
echo "Next steps:"
echo "  1. Download ~/artifacts folder to your PC"
echo "  2. On Windows: Compress-Archive -Path * -DestinationPath SE95-LineageOS24-gtaxlwifi.zip"
echo "  3. Flash via LineageOS Recovery: adb sideload SE95-LineageOS24-gtaxlwifi.zip"
echo ""
echo "Done!"