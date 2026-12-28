#!/bin/bash
#
# Build script for Synex grub-zfs package
#

set -e

# Always run from this script directory.
cd "$(dirname "$0")"

PACKAGE_NAME="grub-zfs"
VERSION="$(dpkg-parsechangelog -S Version)"
SOURCE_TARBALL="../${PACKAGE_NAME}_${VERSION}.tar.gz"
DEB_FILE="../${PACKAGE_NAME}_${VERSION}_all.deb"

echo "========================================="
echo " Building ${PACKAGE_NAME} ${VERSION}"
echo "========================================="
echo ""

echo "[1/5] Cleaning previous builds..."

rm -rf \
    debian/.debhelper \
    debian/${PACKAGE_NAME} \
    debian/tmp \
    debian/files \
    debian/debhelper-build-stamp \
    debian/*.debhelper* \
    debian/*.substvars \
    temp

# Only remove outputs for the current version; never remove an input
# source archive such as grub-zfs_0.1.1-zed-source.tar.gz.
rm -f \
    ../${PACKAGE_NAME}_${VERSION}_*.deb \
    ../${PACKAGE_NAME}_${VERSION}_*.buildinfo \
    ../${PACKAGE_NAME}_${VERSION}_*.changes \
    ../${PACKAGE_NAME}_${VERSION}.dsc \
    ../${PACKAGE_NAME}_${VERSION}.tar.gz \
    ../${PACKAGE_NAME}_${VERSION}.tar.xz

echo "[2/5] Setting execution permissions..."

chmod 755 build.sh
chmod 755 41_snapshots-zfs
chmod 755 grub-zfs-refresh
chmod 755 grub-zfs-refresh-canonical
chmod 755 grub-zfs-zed-refresh
chmod 755 history_event-grub-zfs.sh
chmod 755 debian/rules
chmod 755 debian/postinst
chmod 755 debian/postrm

echo "[3/5] Creating source tarball..."

tar \
    --exclude-vcs \
    --exclude='./debian/.debhelper' \
    --exclude='./debian/grub-zfs' \
    --exclude='./debian/tmp' \
    --exclude='./debian/files' \
    --exclude='./debian/debhelper-build-stamp' \
    --exclude='./debian/*.substvars' \
    --exclude='./debian/*.debhelper*' \
    --exclude='./temp' \
    --exclude='*.bak' \
    --transform "s#^\.#${PACKAGE_NAME}-${VERSION}#" \
    -czf "${SOURCE_TARBALL}" \
    .

echo "Source created: ${SOURCE_TARBALL}"
ls -lh "${SOURCE_TARBALL}"

echo ""
echo "[4/5] Building Debian package..."

dpkg-buildpackage -b -us -uc

echo ""
echo "[5/5] Build completed!"
echo ""

if [ -f "${DEB_FILE}" ]; then
    echo "Package created: ${DEB_FILE}"
    echo ""
    echo "Generated files:"
    ls -lh ../${PACKAGE_NAME}_${VERSION}*
else
    echo "ERROR: Package file not found: ${DEB_FILE}"
    exit 1
fi

echo ""
echo "To install:"
echo "  sudo apt install ${DEB_FILE}"
echo ""
echo "Or:"
echo "  sudo dpkg -i ${DEB_FILE}"
echo "  sudo apt -f install"
echo ""
