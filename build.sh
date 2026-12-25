#!/bin/bash
# WinuX — минимальный live-ISO: ядро + X + Wine (вместо DE)
# Запускать от root: pkexec bash build.sh
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)"
WORK="${WORK:-/var/tmp/winux-build}"
LOG="${LOG:-$SRC/build.log}"

if [ "$(id -u)" -ne 0 ]; then
    echo "нужен root: pkexec bash $0" >&2
    exit 1
fi

mkdir -p "$WORK"
FSTYPE="$(stat -f -c %T "$WORK" 2>/dev/null || echo unknown)"
case "$FSTYPE" in
    ntfs|fuseblk|fuse|fuse.*|vfat|msdos|exfat|iso9660|cifs|smb*|nfs*|9p*)
        echo "ОШИБКА: $WORK на ФС '$FSTYPE' — live-build там не соберётся." >&2
        exit 1
        ;;
esac
echo "рабочий каталог: $WORK (ФС: $FSTYPE)" | tee "$LOG"

echo "== [1/4] хостовые зависимости ==" | tee -a "$LOG"
DEPS=""
for p in live-build debootstrap xorriso squashfs-tools rsync mtools dosfstools syslinux syslinux-common isolinux grub-efi-amd64-bin grub-pc-bin; do
    dpkg -s "$p" >/dev/null 2>&1 || DEPS="$DEPS $p"
done
if [ -n "$DEPS" ]; then
    echo "ставлю:$DEPS" | tee -a "$LOG"
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends $DEPS >>"$LOG" 2>&1
else
    echo "все есть" | tee -a "$LOG"
fi

echo "== [2/4] rsync config -> WORK ==" | tee -a "$LOG"
rsync -a --delete "$SRC/config/" "$WORK/config/"

cd "$WORK"
echo "== [3/4] lb clean + lb config ==" | tee -a "$LOG"
lb clean >>"$LOG" 2>&1 || true
lb config >>"$LOG" 2>&1

# sanity: ключевые настройки пережили lb config
grep -q 'LB_DISTRIBUTION="trixie"' config/bootstrap || { echo "потерян trixie" | tee -a "$LOG"; exit 1; }
grep -q 'username=wine' config/binary || { echo "потерян username" | tee -a "$LOG"; exit 1; }
grep -q 'wine64' config/package-lists/winux.list.chroot || { echo "потерян wine64" | tee -a "$LOG"; exit 1; }
grep -q 'wine64 explorer /desktop=shell' config/hooks/normal/winux.chroot || { echo "потерян хук" | tee -a "$LOG"; exit 1; }
echo "config OK" | tee -a "$LOG"

echo "== [4/4] lb build ==" | tee -a "$LOG"
lb build 2>&1 | tee -a "$LOG"

echo "готово. ISO:" | tee -a "$LOG"
ls -lh "$WORK"/*.iso 2>/dev/null | tee -a "$LOG" || { echo "ISO не найдена — смотри $LOG" | tee -a "$LOG"; exit 1; }
