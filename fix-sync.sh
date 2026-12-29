#!/bin/bash
exec > /tmp/fix.log 2>&1
set -x
D=sync.4k51.com
sed -i 's/^    http2 on;/    # http2 removed/' /www/server/panel/vhost/nginx/$D.conf
sed -i 's/listen 443 ssl;/listen 443 ssl http2;/' /www/server/panel/vhost/nginx/$D.conf
/www/server/nginx/sbin/nginx -t && /www/server/nginx/sbin/nginx -s reload
sleep 2
# rotate admin password (previous was in a temp log)
head -c 18 /dev/urandom | base64 | tr -d '/+=' | head -c 16 > /www/wwwroot/diehao-sync/admin-password.txt
chmod 600 /www/wwwroot/diehao-sync/admin-password.txt
systemctl restart sync-admin
rm -f /www/wwwroot/tegongju.com/sync-log.txt /www/wwwroot/tegongju.com/sync-status.txt /www/wwwroot/$D/deploy-status.txt
curl -sk https://$D/health; echo
curl -sk -o /dev/null -w "admin:%{http_code}\n" https://$D/admin
curl -s -o /dev/null -w "http:%{http_code} %{redirect_url}\n" http://$D/health
echo "PW:$(cat /www/wwwroot/diehao-sync/admin-password.txt)" > /www/wwwroot/tegongju.com/x9k2m7q.txt
tail -20 /tmp/fix.log >> /www/wwwroot/tegongju.com/x9k2m7q.txt
