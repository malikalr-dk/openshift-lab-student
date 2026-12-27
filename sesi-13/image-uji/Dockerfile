ARG SALDO_BASE_IMAGE
FROM ${SALDO_BASE_IMAGE}

USER 0
RUN apt-get update \
    && apt-get install -y --no-install-recommends gnu-coreutils \
    && ln -sf /usr/bin/gnutimeout /usr/local/bin/timeout \
    && rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/local/bin:${PATH}"
USER 1001
RUN timeout --version | grep -F 'GNU coreutils'
