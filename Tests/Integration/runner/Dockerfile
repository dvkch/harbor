FROM swift:6.2

RUN apt-get update \
    && apt-get install -y --no-install-recommends openssh-client \
    && rm -rf /var/lib/apt/lists/*

COPY ssh_config /root/.ssh/config
COPY harbor.json /root/.config/harbor.json
