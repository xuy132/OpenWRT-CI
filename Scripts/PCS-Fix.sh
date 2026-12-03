#!/bin/bash
# PCS-Fix.sh
# IPQ9574 + RTL8261BE USXGMII 时序增强（专为 SBE1V1K H/W 4.0）
# 适配 VIKINGYFY/immortalwrt owrt 分支

set +e   # 找不到文件时不要中断整个编译

echo "========================================"
echo " Applying PCS / USXGMII fixes for SBE1V1K H/W 4.0 "
echo "========================================"

# 1. 寻找 PCS 驱动源文件并增加等待时间
PCS_FILE=$(find ./target/linux/qualcommbe ./target/linux ./build_dir -name "pcs-qcom-ipq9574.c" 2>/dev/null | head -n 1)

if [ -n "$PCS_FILE" ]; then
    echo "Found PCS driver: $PCS_FILE"

    # 大幅增加等待时间，解决 "10GBASE-R link not up before USXG_EN"
    sed -i \
        -e 's/fsleep(1000)/fsleep(50000)/g' \
        -e 's/fsleep(20000)/fsleep(80000)/g' \
        -e 's/usleep_range(1000, 2000)/usleep_range(50000, 60000)/g' \
        -e 's/usleep_range(500, 1000)/usleep_range(20000, 30000)/g' \
        -e 's/1000, 100000)/5000, 300000)/g' \
        -e 's/1000, 200000)/5000, 300000)/g' \
        "$PCS_FILE"

    echo "Timing adjustments applied to $PCS_FILE"
else
    echo "WARNING: pcs-qcom-ipq9574.c not found in tree"
fi

# 2. 强制选中必要的包
echo "CONFIG_PACKAGE_kmod-phy-realtek=y" >> .config
echo "CONFIG_PACKAGE_kmod-pcs-qcom-ipq9574=y" >> .config
echo "CONFIG_PACKAGE_ethtool=y" >> .config
echo "CONFIG_PACKAGE_ethtool-full=y" >> .config

# 3. 标记 DTS（方便确认补丁是否生效）
DTS_FILE=$(find ./target/linux/qualcommbe -name "*sbe1v1k*.dts" 2>/dev/null | head -n 1)
if [ -n "$DTS_FILE" ]; then
    if ! grep -q "SBE1V1K PCS fix" "$DTS_FILE"; then
        sed -i '1i /* SBE1V1K PCS / USXGMII timing fix applied by OpenWRT-CI */' "$DTS_FILE"
        echo "DTS marked: $DTS_FILE"
    fi
fi

echo "========================================"
echo " PCS-Fix.sh finished "
echo "========================================"
