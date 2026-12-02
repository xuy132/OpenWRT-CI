#!/bin/bash
# SPDX-License-Identifier: MIT
# SBE1V1K (H/W 4.0) PCS / USXGMII 修复

set +e   # 不要因为找不到文件就中断整个编译

echo "========================================"
echo "Applying IPQ9574 PCS / USXGMII fixes for SBE1V1K"
echo "========================================"

# 尽可能找到驱动源文件
PCS_FILE=$(find ./target/linux/qualcommbe ./target/linux -name "pcs-qcom-ipq9574.c" 2>/dev/null | head -n1)

if [ -z "$PCS_FILE" ]; then
    echo "Warning: pcs-qcom-ipq9574.c not found in tree (will rely on existing patches)"
else
    echo "Found PCS driver: $PCS_FILE"
    # 拉长等待时间
    sed -i \
        -e 's/fsleep(1000);/fsleep(50000);/' \
        -e 's/fsleep(20000);/fsleep(80000);/' \
        -e 's/usleep_range(1000, 2000)/usleep_range(50000, 60000)/' \
        -e 's/1000, 100000)/5000, 300000)/' \
        -e 's/1000, 200000)/5000, 300000)/' \
        "$PCS_FILE"
    echo "Timing adjustments applied to $PCS_FILE"
fi

# 标记 DTS
DTS_FILE=$(find ./target/linux/qualcommbe -name "*sbe1v1k*.dts" 2>/dev/null | head -n1)
if [ -n "$DTS_FILE" ]; then
    if ! grep -q "SBE1V1K PCS fix" "$DTS_FILE"; then
        sed -i '1i /* SBE1V1K PCS / USXGMII timing fix applied by OpenWRT-CI */' "$DTS_FILE"
        echo "DTS marked: $DTS_FILE"
    fi
fi

# 强制工具
echo "CONFIG_PACKAGE_ethtool=y" >> ./.config
echo "CONFIG_PACKAGE_ethtool-full=y" >> ./.config

echo "PCS-Fix.sh finished"
echo "========================================"
