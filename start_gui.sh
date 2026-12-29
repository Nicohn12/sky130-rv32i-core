#!/bin/bash
pkill -f websockify 2>/dev/null || true
pkill -f Xtigervnc 2>/dev/null || true
pkill -f xfwm4 2>/dev/null || true
rm -f /tmp/.X1-lock /tmp/.X11-unix/X1

Xtigervnc :1 -geometry 1280x800 -depth 24 -rfbport 5901 -localhost -SecurityTypes None >/tmp/xtigervnc.log 2>&1 &
sleep 1
websockify --web=/usr/share/novnc/ 6080 localhost:5901 >/tmp/websockify.log 2>&1 &

mkdir -p /tmp/xfce_home/.config /tmp/xfce_home/.cache
USER_LINE="designer:x:$(id -u):$(id -g):designer:/tmp/xfce_home:/bin/bash"

if [ -w /etc/passwd ]; then
  grep -q ":$(id -u):" /etc/passwd || echo "$USER_LINE" >> /etc/passwd
  DISPLAY=:1 HOME=/tmp/xfce_home dbus-run-session -- xfwm4 --compositor=off >/tmp/xfwm4.log 2>&1 &
else
  NSS_LIB=$(find /usr/lib /lib -name "libnss_wrapper.so*" 2>/dev/null | head -n 1)
  if [ -n "$NSS_LIB" ]; then
    echo "$USER_LINE" > /tmp/passwd
    echo "designer:x:$(id -g):" > /tmp/group
    LD_PRELOAD="$NSS_LIB" NSS_WRAPPER_PASSWD=/tmp/passwd NSS_WRAPPER_GROUP=/tmp/group \
      DISPLAY=:1 HOME=/tmp/xfce_home dbus-run-session -- xfwm4 --compositor=off >/tmp/xfwm4.log 2>&1 &
  fi
fi

echo "Listo. Abrí solo el puerto 6080 (noVNC Desktop) -> vnc.html -> Connect."
echo "DISPLAY=:1 ya está configurado: podés abrir klayout, gtkwave u openroad -gui directo desde la terminal."
