#!/bin/bash
# PCS-Fix.sh - IPQ9574 + RTL8261BE USXGMII 时序增强（H/W 4.0 专用）
# 适配 VIKINGYFY/immortalwrt owrt 分支

set -e

echo "====== Applying PCS / USXGMII fixes for SBE1V1K H/W 4.0 ======"

# 1. 强制增加 PCS 驱动里的等待时间（防止 10GBASE-R link not up before USXG_EN）
PCS_FILE=$(find build_dir -name "pcs-qcom-ipq9574.c" | head -1)
if [ -n "$PCS_FILE" ]; then
    echo "Found PCS driver: $PCS_FILE"
    # 把原有短延时加长
    sed -i 's/fsleep(1000)/fsleep(5000)/g' "$PCS_FILE" || true
    sed -i 's/usleep_range(1000, 2000)/usleep_range(8000, 12000)/g' "$PCS_FILE" || true
    sed -i 's/usleep_range(500, 1000)/usleep_range(5000, 8000)/g' "$PCS_FILE" || true
    echo "PCS timing increased"
else
    echo "WARNING: pcs-qcom-ipq9574.c not found"
fi

# 2. 确保 realtek PHY 和相关模块被强制选中
echo "CONFIG_PACKAGE_kmod-phy-realtek=y" >> .config
echo "CONFIG_PACKAGE_kmod-pcs-qcom-ipq9574=y" >> .config
echo "CONFIG_PACKAGE_ethtool-full=y" >> .config
echo "CONFIG_PACKAGE_ethtool=y" >> .config

# 3. 在 DTS 里给 WAN 口加一个标记（方便后续脚本识别）
DTS=$(find target/linux -name "*sbe1v1k*.dts" | head -1)
if [ -n "$DTS" ]; then
    if ! grep -q "sbe1v1k-pcs-fix" "$DTS"; then
        echo "/* sbe1v1k-pcs-fix applied */" >> "$DTS"
    fi
fi

echo "====== PCS-Fix finished ======"
