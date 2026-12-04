#!/bin/bash
# Install the mounted Firebird tarball, set it up like firebird-qa's image, run the server in the foreground.
set -e
mkdir -p /tmp/inst && cd /tmp/inst && tar xzf /fb.tar.gz --strip=1 && ./install.sh -silent > /dev/null 2>&1 || true
/etc/init.d/firebird stop > /dev/null 2>&1 || pkill -f fbguard || true
sleep 1
echo "alter user sysdba password 'masterkey';" | /opt/firebird/bin/isql -q employee > /dev/null 2>&1 || \
  echo "create or alter user SYSDBA password 'masterkey'; commit;" | /opt/firebird/bin/isql -q -user sysdba /opt/firebird/security6.fdb
printf 'WireCrypt = Enabled\nRemoteServicePort = 3050\n' >> /opt/firebird/firebird.conf
echo "firebird $(/opt/firebird/bin/isql -z -q < /dev/null 2>&1 | head -1)"
exec /opt/firebird/bin/firebird
