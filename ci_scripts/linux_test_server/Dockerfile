# The Linux SSH server the tests run against.
FROM debian:stable-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends openssh-server gzip \
    && rm -rf /var/lib/apt/lists/* /etc/ssh/ssh_host_* \
    && useradd --create-home --shell /bin/sh --password '*' test \
    && mkdir -p /run/sshd /sandboxes \
    && chown test:test /sandboxes \
    && install -d -o test -g test -m 700 /home/test/.ssh
COPY sshd_config /etc/ssh/sshd_config.d/test.conf
COPY ssh_host_ed25519_key /etc/ssh/
COPY --chown=test:test authorized_keys /home/test/.ssh/
RUN chmod 600 /etc/ssh/ssh_host_ed25519_key /home/test/.ssh/authorized_keys
EXPOSE 2248
CMD ["/usr/sbin/sshd", "-D", "-e"]
