#!/usr/bin/env bash
set -euo pipefail
cd ~/yaap/kernel/oneplus/sm8650-devicetrees/qcom

python3 - << 'PYEOF'
import re, pathlib

files = ["pineapple-pmic-overlay.dtsi","pm8550vs.dtsi","pm8550ve.dtsi",
         "pm8550b.dtsi","pm8550.dtsi","pm8010.dtsi","pmr735d.dtsi"]

for f in files:
    p = pathlib.Path(f)
    c = p.read_text()
    def bump(m):
        v = int(m.group(1))
        if 20000 <= v < 120000:
            return "temperature = <120000>;"
        return m.group(0)
    c2 = re.sub(r"temperature = <(\d+)>;", bump, c)
    if c2 != c:
        p.write_text(c2)
        print("patched", f)
PYEOF
