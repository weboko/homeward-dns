FROM debian:trixie-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends unbound dns-root-data bind9-dnsutils ca-certificates \
 && rm -rf /var/lib/apt/lists/*
COPY unbound.conf /etc/unbound/unbound.conf
RUN unbound-checkconf /etc/unbound/unbound.conf
CMD ["unbound", "-d", "-c", "/etc/unbound/unbound.conf"]
