#!/bin/bash
# Starts the rootless Docker daemon in an Agent Substrate actor and waits until
# it answers:
#   eval "$(start-rootless-docker)"
# What it did goes to stderr; stdout is the DOCKER_HOST to export. Run it again
# after a resume: the processes are gone, the daemon's data is not.
#
# The data has to sit on a volume, which the home directory is. The daemon
# mounts an overlay for each container, and cannot do that on a root filesystem
# that is an overlay already.
set -u
state=${ROOTLESS_DOCKER_STATE:-$HOME/.rootless-docker}
run=/tmp/rootless-docker
export DOCKER_HOST=unix://$run/docker.sock
# dockerd and rootlesskit keep their sockets there.
export XDG_RUNTIME_DIR=$run
say() { echo "rootless docker: $*" >&2; }

# rootlesskit maps a range of ids, which takes SETUID (bit 7) and SETGID
# (bit 6) in the bounding set. An actor has neither unless its template adds them.
bounding=$(( 0x$(awk '/^CapBnd:/{print $2}' /proc/self/status) ))
missing=""
(( bounding & 1 << 7 )) || missing="SETUID"
(( bounding & 1 << 6 )) || missing="${missing:+$missing and }SETGID"
if [ -n "$missing" ]; then
  say "not started: this actor lacks the capability $missing"
  exit 1
fi

if docker info > /dev/null 2>&1; then
  say "already up"
  echo "export DOCKER_HOST=$DOCKER_HOST"
  exit 0
fi

# Nothing from an earlier start may be left: sockets, pid files, a daemon that
# no longer answers.
pkill -9 -u "$(id -u)" -x 'rootlesskit|dockerd|containerd|slirp4netns' 2> /dev/null && sleep 1
rm -rf $run
mkdir -p "$state" $run && chmod 700 $run

# The egress gateway's CA, copied to where rootlesskit's own /run does not hide
# it, so that the daemon's pulls verify.
ca=${SSL_CERT_FILE:-}
[ -n "$ca" ] && [ -f "$ca" ] && cp "$ca" $run/egress-ca.pem && export SSL_CERT_FILE=$run/egress-ca.pem

# Inside rootlesskit's namespaces: runc wants every version 1 cgroup controller
# mounted, and gVisor mounts none. Then the daemon, with no bridge: gVisor has
# neither nft nor the iptables matches a bridge needs.
# shellcheck disable=SC2016  # expanded by the child shell, not here
child='
  rm -f /run/docker /run/containerd /run/xtables.lock
  for controller in $(cut -d: -f2 /proc/self/cgroup); do
    mkdir -p $RUN/cgroup/$controller && mount -t cgroup -o $controller cgroup $RUN/cgroup/$controller
  done
  PATH=$DAEMON_PATH exec dockerd --host=$DOCKER_HOST --data-root=$STATE/data \
    --exec-root=$RUN/docker --pidfile=$RUN/docker.pid \
    --bridge=none --iptables=false --ip6tables=false'

started=$(date +%s)
# The id map helpers are on PATH for rootlesskit alone. slirp4netns with the
# options dockerd-rootless.sh gives it.
# shellcheck disable=SC2097,SC2098  # DAEMON_PATH is meant to hold the PATH from before
RUN=$run STATE=$state DAEMON_PATH=$PATH PATH=/usr/local/libexec/rootless-idmap:$PATH \
  setsid rootlesskit --state-dir=$run/rootlesskit \
    --net=slirp4netns --mtu=65520 --slirp4netns-sandbox=auto --slirp4netns-seccomp=auto \
    --disable-host-loopback --port-driver=builtin \
    --copy-up=/etc --copy-up=/run --propagation=rslave \
    sh -c "$child" > "$state/dockerd.log" 2>&1 < /dev/null &
daemon=$!

for _ in $(seq 1 60); do
  if docker info > /dev/null 2>&1; then
    say "up after $(( $(date +%s) - started ))s"
    echo "export DOCKER_HOST=$DOCKER_HOST"
    exit 0
  fi
  kill -0 $daemon 2> /dev/null || break
  sleep 1
done
say "did not start; $state/dockerd.log ends:"
grep -v '^\[rootlesskit:' "$state/dockerd.log" | tail -n 5 | cut -c1-400 >&2
exit 1
