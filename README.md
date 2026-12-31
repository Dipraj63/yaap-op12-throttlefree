# YAAP 17 — OnePlus 12 (waffle) — GApps + Throttle-Free recipe

- waffle.xml        local manifest (Dipraj63 forks + upstream deps)
- apply_patches.sh  thermal patch v1 (CPU/GPU zones, IPA, thermal HAL)
- patch_v2.sh       thermal patch v2 (skin-msm, xo-therm, PMIC 95C trips)

Thermal commits in Dipraj63 forks:
  kernel_oneplus_sm8650-devicetrees : 70c9c44, 6f52a0e
  device_oneplus_sm8650-common      : 10d59a5
GApps: TARGET_BUILD_GAPPS := true (device_oneplus_waffle/device.mk)

Build:  source build/envsetup.sh && lunch yaap_waffle-userdebug && export TARGET_BUILD_GAPPS=true && m yaap -j64
Verify: trips >= 120000 ; scaling_max_freq == cpuinfo_max_freq on policy0/2/5/7 ; pm list packages | findstr com.google
