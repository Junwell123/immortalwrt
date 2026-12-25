#!/bin/bash
set -e

# ---------- 0. 给 ImageBuilder 的 opkg 追加 --force-overwrite ----------
# 解决 openvpn-openssl 与 luci-app-openvpn-server 同时携带 /etc/config/openvpn 的冲突
grep -q -- '--force-overwrite' Makefile || \
  sed -i 's|--lists-dir $(LISTS_DIR)|--lists-dir $(LISTS_DIR) --force-overwrite|' Makefile
grep -n -A5 '^OPKG:=' Makefile    # 肉眼确认补丁已生效

# ---------- 1. iStore 应用商店：官方 4 个 all 架构 ipk，离线预置 ----------
ISTORE_REPO="https://istore.istoreos.com/repo/all/store"
mkdir -p packages
for f in luci-app-store_0.2.1-r1_all.ipk \
         luci-lib-taskd_1.0.26_all.ipk \
         luci-lib-xterm_4.18.0_all.ipk \
         taskd_1.0.3-2_all.ipk; do
  [ -f "packages/$f" ] || wget -q -O "packages/$f" "$ISTORE_REPO/$f"
done
# repositories.conf 默认含 "src imagebuilder file:packages"，会自动索引

# ---------- 2. 软件包清单（34 个直装包，依赖闭包已全量核验） ----------
PACKAGES=""
PACKAGES="$PACKAGES luci-i18n-base-zh-cn luci-i18n-firewall-zh-cn luci-i18n-package-manager-zh-cn"
# Clash（自带简体中文，官方源无独立中文语言包）
PACKAGES="$PACKAGES luci-app-openclash"
# OpenVPN 客户端 + 服务端 + 证书工具（两者共存，靠 --force-overwrite）
PACKAGES="$PACKAGES luci-app-openvpn openvpn-openssl luci-i18n-openvpn-zh-cn"
PACKAGES="$PACKAGES luci-app-openvpn-server openvpn-easy-rsa luci-i18n-openvpn-server-zh-cn"
# WireGuard
PACKAGES="$PACKAGES luci-proto-wireguard wireguard-tools rpcd-mod-wireguard"
# ZeroTier
PACKAGES="$PACKAGES luci-app-zerotier luci-i18n-zerotier-zh-cn"
# Tailscale（官方源无 LuCI，命令行管理）
PACKAGES="$PACKAGES tailscale"
# Docker
PACKAGES="$PACKAGES luci-app-dockerman luci-i18n-dockerman-zh-cn"
# Samba
PACKAGES="$PACKAGES luci-app-samba4 luci-i18n-samba4-zh-cn"
# Statistics
PACKAGES="$PACKAGES luci-app-statistics luci-i18n-statistics-zh-cn collectd-mod-disk collectd-mod-thermal collectd-mod-ping"
# DDNS（ddns-go 版）
PACKAGES="$PACKAGES luci-app-ddns-go luci-i18n-ddns-go-zh-cn"
# SmartDNS
PACKAGES="$PACKAGES luci-app-smartdns luci-i18n-smartdns-zh-cn"
# iStore 应用商店（luci-compat 必须显式加入，control 里未声明）
PACKAGES="$PACKAGES luci-app-store luci-lib-taskd luci-lib-xterm taskd luci-compat"

make image PROFILE="generic" PACKAGES="$PACKAGES" ROOTFS_PARTSIZE="4096"
