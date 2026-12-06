#!/usr/bin/env bash
set -uo pipefail
export LC_ALL=C
pass=0
fail=0
check() {
    local label=$1
    shift
    if "$@"; then printf '[OK] %s\n' "$label"; ((pass+=1))
    else printf '[FAIL] %s\n' "$label"; ((fail+=1)); fi
}
echo '[1] SSH'
effective=$(sudo sshd -T) || exit 1
for setting in 'permitrootlogin no' 'passwordauthentication no' 'port 2222' 'maxauthtries 3'; do
    check "$setting" grep -Fxq "$setting" <<< "$effective"
done
echo '[2] UFW'
rules=$(sudo ufw status verbose) || exit 1
check 'UFW active' grep -Fxq 'Status: active' <<< "$rules"
check 'Default deny incoming' grep -Fq 'Default: deny (incoming)' <<< "$rules"
echo '[3] Users'
awk -F: '$3>=1000 && $3<65534 {print $1, $3}' /etc/passwd
# WEB
echo '[4] Nginx'
check 'Nginx active' systemctl is-active --quiet nginx
check 'Nginx configuration' sudo nginx -t
check 'Certificate lifetime' openssl x509 -in /etc/ssl/certs/devops.crt -noout -checkend "${MIN_CERT_SECONDS:-2592000}"
safe_permissions() {
    local writable
    writable=$(find /var/www/devops-site -perm -o+w -print -quit) &&
        [[ -z "$writable" && $(sudo stat -c %a /etc/ssl/private/devops.key) == 600 ]]
}
check 'Site and private key permissions' safe_permissions
# END
printf 'PASS=%d FAIL=%d\n' "$pass" "$fail"
((fail == 0))
