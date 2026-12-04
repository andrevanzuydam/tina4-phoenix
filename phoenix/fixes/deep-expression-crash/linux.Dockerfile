FROM ubuntu:22.04
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq libicu70 libncurses5 libtommath1 >/dev/null && \
    ln -s /usr/lib/aarch64-linux-gnu/libtommath.so.1 /usr/lib/aarch64-linux-gnu/libtommath.so.0 && rm -rf /var/lib/apt/lists/*
COPY start.sh /start.sh
ENTRYPOINT ["/bin/bash", "/start.sh"]
