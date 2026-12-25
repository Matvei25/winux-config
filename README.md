# WinuX 🫠

Live-дистрибутив, у которого **вместо DE — Wine**: X + `wine explorer /desktop=shell` и никаких KDE/Plasma/GNOME.

Идея: Матвей придумал, Юсикс собрал. База — Debian trixie, 394 пакета, ISO 628 МБ.

## Что происходит при загрузке

1. `live-config` создаёт юзера `wine`, настраивает автологин в tty1
2. `.bash_profile` на tty1 → `startx`
3. `.xinitrc` → `wine64 explorer /desktop=shell,1024x768 explorer.exe`
4. Wine рисует свой «рабочий стол»: панель задач, кнопка Start, окно Desktop, папки из `~/.wine/drive_c/users/wine/Desktop`

## Что внутри

- ядро `linux-image-amd64` (6.12), `live-boot` + `live-config`
- X: `xserver-xorg-core`, `xserver-xorg-video-vesa/fbdev`, `xserver-xorg-input-libinput`, `xinit`, `xauth`
- Wine: `wine64` (10.0), `fonts-dejavu-core`, `fonts-liberation`
- весь GNU-userland Debian (bash, coreutils, grep, sed, tar, apt, dpkg) — это GNU/Linux, просто без DE

## Запуск

    qemu-system-x86_64 -enable-kvm -m 3072 -smp 2 \
        -cdrom /var/tmp/winux-build/live-image-amd64.hybrid.iso

или `dd` на флешку (iso-hybrid: BIOS syslinux + EFI grub).

Юзер: `wine`, пароль: `live` (live-config 11 зашивает свой пароль, `user-password=` игнорирует).
Отладка: Ctrl+Alt+F2 → shell от `wine` → `DISPLAY=:0 wine64 <программа.exe>`.

## Сборка

    pkexec bash build.sh     # нужен root
    # рабочая папка /var/tmp/winux-build, лог build.log

## Грабли (подробно — в скилле debian-live-build-iso)

- `user-setup` обязателен в package-list: без него live-config вообще не создаёт юзера
- `user-password=` в live-config 11 (trixie) не работает — пароль всегда `live`
- `wine64` в Debian лежит в `/usr/lib/wine/wine64`, не в PATH; симлинк **только с именем `wine64`**
  (под именем `wine` бинарь ищет 32-битный loader и падает `could not exec the wine loader`)
- не прерывать первый запуск wine (создание `~/.wine`), иначе префикс битый:
  `wine: could not load kernel32.dll, status c0000135` → `rm -rf ~/.wine`
- зеркало: mirror.yandex.ru (deb.debian.org ползёт 60 КБ/с)

## Файлы

    build.sh                          # rsync -> lb clean -> lb config -> sanity -> lb build
    config/bootstrap                  # trixie, mirror.yandex.ru
    config/binary                     # iso-hybrid, syslinux+grub-efi, username=wine
    config/common                     # apt, no-recommends
    config/package-lists/winux.list.chroot
    config/hooks/normal/winux.chroot  # симлинк wine64, .xinitrc, .bash_profile, autologin tty1, MOTD
