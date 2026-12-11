FROM docker:29-dind

# root logs in without a password, these hosts are only reachable from the runner
RUN apk add --no-cache bash openssh \
    && ssh-keygen -A \
    && passwd -d root \
    && printf 'PermitRootLogin yes\nPermitEmptyPasswords yes\n' >> /etc/ssh/sshd_config

ENV DOCKER_TLS_CERTDIR=""
HEALTHCHECK --interval=1s --retries=120 CMD docker info > /dev/null

ENTRYPOINT ["sh", "-c", "/usr/sbin/sshd && exec dockerd-entrypoint.sh"]
