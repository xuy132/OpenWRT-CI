#!/bin/bash
# SPDX-License-Identifier: MIT
# 针对 Askey SBE1V1K (H/W 4.0) 的 ipq9574 PCS / USXGMII 修复
# 解决 "10GBASE-R link not up before USXG_EN" 导致 WAN 口只能协商到 100M 的问题

set -e

echo "========================================"
echo "Applying IPQ9574 PCS / USXGMII fixes for SBE1V1K"
echo "========================================"

# 查找 PCS 驱动源文件（不同内核版本路径可能略有差异）
PCS_FILE=$(find ./target/linux/qualcommbe/ -name "pcs-qcom-ipq9574.c" 2>/dev/null | head -n1)

if [ -z "$PCS_FILE" ]; then
    # 备用路径（有些分支会放在 files 或 patches 对应位置）
    PCS_FILE=$(find ./ -path "*/pcs-qcom-ipq9574.c" 2>/dev/null | head -n1)
fi

if [ -z "$PCS_FILE" ]; then
    echo "Warning: pcs-qcom-ipq9574.c not found, skip source-level fix"
else
    echo "Found PCS driver: $PCS_FILE"

    # 1. 增加 USXGMII 配置后的等待时间（官方补丁思路：给 10GBASE-R receiver 更多时间上锁）
    # 原逻辑多为 fsleep(1000) 或较短延时，这里统一拉长到 50ms～100ms 级别
    sed -i \
        -e 's/fsleep(1000);/fsleep(50000);  \/* SBE1V1K: longer wait for 10GBASE-R lock *\//' \
        -e 's/fsleep(20000);/fsleep(80000);  \/* SBE1V1K: longer wait for 10GBASE-R lock *\//' \
        -e 's/usleep_range(1000, 2000)/usleep_range(50000, 60000)/' \
        "$PCS_FILE" || true

    # 2. 在启用 USXG_EN 前增加更宽松的 poll timeout（匹配官方 "best-effort wait"）
    # 如果已经有 poll，就拉长超时；没有的话也不强制改（避免破坏结构）
    sed -i \
        -e 's/1000, 100000)/5000, 300000)  \/* SBE1V1K: longer poll for KR link *\//' \
        -e 's/1000, 200000)/5000, 300000)/' \
        "$PCS_FILE" || true

    echo "PCS source timing adjustments applied"
fi

# 3. 额外在设备树或板级文件中增加注释标记（方便后续排查）
DTS_FILE=$(find ./target/linux/qualcommbe/ -name "*sbe1v1k*.dts" 2>/dev/null | head -n1)
if [ -n "$DTS_FILE" ]; then
    if ! grep -q "SBE1V1K PCS fix applied" "$DTS_FILE"; then
        sed -i '1i /* SBE1V1K PCS / USXGMII timing fix applied by OpenWRT-CI */' "$DTS_FILE"
        echo "DTS marked: $DTS_FILE"
    fi
fi

# 4. 确保编译时强制包含关键工具
echo "CONFIG_PACKAGE_ethtool=y" >> ./.config
echo "CONFIG_PACKAGE_ethtool-full=y" >> ./.config 2>/dev/null || true

echo "PCS-Fix.sh finished"
echo "========================================"
