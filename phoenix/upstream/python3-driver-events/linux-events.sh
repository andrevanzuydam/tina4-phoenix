#!/bin/sh
# Inside a python:3.12-slim container: event tests on embedded Firebird 5, fixed then unfixed.
apt-get update -qq >/dev/null
for pkg in libtommath1 libtomcrypt1 libncurses6 libicu76 libicu72; do apt-get install -y -qq $pkg >/dev/null 2>&1 || echo "no $pkg"; done
mkdir /work && cd /src && tar cf - --exclude='.venv*' --exclude=.git . | (cd /work && tar xf -)
cd /work && pip install -q --root-user-action=ignore -e . pytest packaging 'firebird-embedded~=5.0' >/dev/null 2>&1
echo "== $(uname -m) fixed"
python -m pytest tests/test_events.py -q -p no:cacheprovider 2>&1 | tail -3
cp /fbapi-orig.py src/firebird/driver/fbapi.py
echo "== $(uname -m) unfixed (new buffer test kept)"
python -m pytest tests/test_events.py -q -p no:cacheprovider 2>&1 | tail -3
