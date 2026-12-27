#!/bin/bash
# Apply roles/sudoers for real and check the result. It rewrites /etc/sudoers and
# creates a user, so it only runs in CI's throwaway container, as root.
set -euo pipefail

[ "${CI:-}" = true ] && [ "$(id -u)" = 0 ] || { echo "CI container only" >&2; exit 2; }
repo=$(cd "$(dirname "$0")/.." && pwd)
allowed='/usr/bin/systemctl restart example'

groupadd -f docker
groupadd -f lxd
useradd --create-home --shell /bin/bash --groups sudo,docker,lxd tester
echo 'tester:correct horse' | chpasswd
install -m 0600 -o tester /dev/null /home/tester/pass
echo 'correct horse' > /home/tester/pass
cp /etc/sudoers /tmp/shipped
sed -i 's/^%sudo.*/%sudo   ALL=(ALL:ALL) NOPASSWD: ALL/' /etc/sudoers

as_tester() { su - tester -c "$1"; }
play() {
  as_tester "cd '$repo' && ANSIBLE_CONFIG='$repo/ansible.cfg' ansible-playbook -i localhost.ini highstate.yml \
    --tags sudoers --become-password-file ~/pass \
    -e '{\"sudoers_nopasswd_commands\": [\"$allowed\"]}' $*"
}
fail() { echo "FAIL: $1" >&2; exit 1; }

as_tester 'sudo -n true' || fail "setup: sudo should start out passwordless"

play --check --diff
as_tester 'sudo -n true' || fail "--check changed something"

play --diff
cmp /etc/sudoers /tmp/shipped || fail "/etc/sudoers differs from the one Ubuntu ships"
as_tester 'sudo -n true' 2>/dev/null && fail "sudo still needs no password"
as_tester 'sudo -S true < ~/pass' || fail "sudo refuses the right password"
as_tester 'id -nG' | grep -qwE 'docker|lxd' && fail "still in a root-equivalent group"
as_tester 'id -nG' | grep -qw sudo || fail "lost the sudo group"
# No systemd here, so the allowed command itself fails; what matters is that
# sudo runs it instead of asking for a password.
out=$(as_tester "sudo -n $allowed" 2>&1 || true)
echo "allowed command: $out"
grep -qi 'password\|authentication' <<<"$out" && fail "the listed command asks for a password"
out=$(as_tester 'sudo -n /usr/bin/systemctl restart other' 2>&1 || true)
echo "unlisted command: $out"
grep -qi 'password\|authentication' <<<"$out" || fail "an unlisted command does not ask for a password"

# This run has to answer sudo's password prompt, and should change nothing.
play | tee /tmp/second
grep -q 'changed=0 .*failed=0' /tmp/second || fail "second run is not idempotent"

# An account with no password must be refused, not locked out.
passwd --lock tester
cp /etc/sudoers /tmp/before
ANSIBLE_CONFIG="$repo/ansible.cfg" ansible-playbook -i "$repo/localhost.ini" "$repo/highstate.yml" \
  --tags sudoers -e sudoers_user=tester > /tmp/locked 2>&1 && fail "accepted an account with no password"
grep -q 'no usable password' /tmp/locked || { cat /tmp/locked; fail "failed for another reason"; }
cmp /etc/sudoers /tmp/before || fail "changed sudoers despite refusing"
echo PASS
