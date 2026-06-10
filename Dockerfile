FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
    && apt-get install -y --no-install-recommends sispmctl usbutils \
    && rm -rf /var/lib/apt/lists/*

COPY scripts/eg-pms2 /usr/local/bin/eg-pms2

ENTRYPOINT ["/usr/local/bin/eg-pms2"]
