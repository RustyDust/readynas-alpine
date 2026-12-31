if [ -n "${SSH_CONNECTION:-}" ] && [ -n "${PS1:-}" ] && [ "$(id -u)" -eq 0 ]; then
  /usr/local/sbin/nas-login-status
fi
