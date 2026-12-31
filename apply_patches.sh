#!/usr/bin/env bash
set -euo pipefail
if [ ! -f "build/envsetup.sh" ]; then
  echo "ERROR: Run from root of your YAAP tree (~/yaap)"; exit 1
fi
DT="kernel/oneplus/sm8650-devicetrees"
COMMON="device/oneplus/sm8650-common"

echo "==> Patching waffle_overlay_common.dtsi (IPA CPU throttle) ..."
python3 - "$DT/oplus/waffle_overlay_common.dtsi" << 'PYEOF'
import sys
path = sys.argv[1]
c = open(path).read()
c = c.replace('ipa_switch_on: ipa-switch-on {\n\t\t\t\ttemperature = <33000>;',
              'ipa_switch_on: ipa-switch-on {\n\t\t\t\ttemperature = <120000>;')
c = c.replace('ipa_control_temp: ipa-control-temp {\n\t\t\t\ttemperature = <56000>;',
              'ipa_control_temp: ipa-control-temp {\n\t\t\t\ttemperature = <120000>;')
c = c.replace('ipa_hot: ipa-hot {\n\t\t\t\ttemperature = <115000>;',
              'ipa_hot: ipa-hot {\n\t\t\t\ttemperature = <125000>;')
c = c.replace('use-power-budget = <1>;', 'use-power-budget = <0>;')
c = c.replace('use-thermalcontrol-limit = <1>;', 'use-thermalcontrol-limit = <0>;')
c = c.replace('cdev_min_power = <230 200 350 90 0 0>;', 'cdev_min_power = <0 0 0 0 0 0>;')
c = c.replace('sustainable_power = <9999>;', 'sustainable_power = <99999>;')
open(path, 'w').write(c)
PYEOF

echo "==> Patching pineapple-thermal.dtsi (GPU/CPU trips) ..."
python3 - "$DT/qcom/pineapple-thermal.dtsi" << 'PYEOF'
import sys, re
path = sys.argv[1]
c = open(path).read()
def bump(m):
    return 'temperature = <120000>;' if int(m.group(1)) < 120000 else m.group(0)
c = re.sub(r'temperature = <(\d+)>;', bump, c)
open(path, 'w').write(c)
PYEOF

echo "==> Patching common.mk (remove thermal HAL service) ..."
python3 - "$COMMON/common.mk" << 'PYEOF'
import sys
path = sys.argv[1]
c = open(path).read()
lines = [l for l in c.split('\n')
         if not any(x in l for x in ('android.hardware.thermal-service.qti',
                                     'android.hardware.thermal-V1-ndk',
                                     'android.hardware.thermal@2.0',
                                     'soong_config_set,qti_thermal,netlink'))]
open(path, 'w').write('\n'.join(lines))
PYEOF

echo "=== VERIFY ==="
echo "- IPA control temp:"; grep -A1 'ipa_control_temp: ipa-control-temp' "$DT/oplus/waffle_overlay_common.dtsi" | grep temperature
echo "- IPA limits:"; grep 'use-power-budget\|use-thermalcontrol-limit\|cdev_min_power\|sustainable_power' "$DT/oplus/waffle_overlay_common.dtsi"
echo "- Thermal trip temps:"; grep -oE 'temperature = <[0-9]+>' "$DT/qcom/pineapple-thermal.dtsi" | sort | uniq -c
echo "- Thermal HAL (should be empty):"; grep 'thermal-service.qti\|qti_thermal,netlink' "$COMMON/common.mk" || echo "  REMOVED OK"
