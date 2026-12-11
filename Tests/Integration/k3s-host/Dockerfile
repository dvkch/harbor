FROM alpine:3.22

# root logs in without a password, this host is only reachable from the runner
RUN apk add --no-cache bash openssh \
    && ssh-keygen -A \
    && passwd -d root \
    && printf 'PermitRootLogin yes\nPermitEmptyPasswords yes\n' >> /etc/ssh/sshd_config

# the release binary, as installed by get.k3s.io
ARG TARGETARCH
RUN case "$TARGETARCH" in amd64) suffix="" ;; *) suffix="-$TARGETARCH" ;; esac \
    && wget -q -O /usr/local/bin/k3s "https://github.com/k3s-io/k3s/releases/download/v1.37.3%2Bk3s1/k3s$suffix" \
    && chmod +x /usr/local/bin/k3s

VOLUME /var/lib/rancher/k3s
# healthy once the demo deployments are up and their metrics are available for `harbor stats`
HEALTHCHECK --interval=2s --retries=150 CMD k3s kubectl top pod -n demo | grep -q demo-db

ENTRYPOINT ["sh", "-c", "/usr/sbin/sshd && exec k3s server --disable traefik,servicelb,local-storage \"$@\"", "--"]
