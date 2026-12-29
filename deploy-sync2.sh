#!/bin/bash
set -x
exec > /tmp/sync-deploy2.log 2>&1
DOMAIN=sync.4k51.com
BASE=/www/wwwroot/diehao-sync
# 1 open registration
cd $BASE
cat > .env <<'EOF'
ALLOW_REGISTER=true
INVITE_CODE=
EOF
docker compose up -d || docker-compose up -d
sleep 3
curl -s http://127.0.0.1:8787/health; echo
# 2 admin service
mkdir -p $BASE/admin
if [ ! -f $BASE/admin-password.txt ]; then
  head -c 18 /dev/urandom | base64 | tr -d '/+=' | head -c 16 > $BASE/admin-password.txt
  chmod 600 $BASE/admin-password.txt
fi
cat > $BASE/admin/admin.py <<'PYEOF'
import sqlite3,os,glob,hashlib,html,urllib.parse
from http.server import BaseHTTPRequestHandler,HTTPServer
BASE='/www/wwwroot/diehao-sync'
PW=open(BASE+'/admin-password.txt').read().strip()
TOKEN=hashlib.sha256(('admin:'+PW).encode()).hexdigest()
def dbpath():
    for p in [BASE+'/data/sync.db']+glob.glob(BASE+'/data/*.db')+glob.glob(BASE+'/data/**/*.db',recursive=True):
        if os.path.exists(p): return p
    return None
def tables(c):
    return [r[0] for r in c.execute("select name from sqlite_master where type='table'")]
def cols(c,t):
    return [r[1] for r in c.execute(f'PRAGMA table_info("{t}")')]
def esc(x): return html.escape(str(x if x is not None else ''))
class H(BaseHTTPRequestHandler):
    def log_message(self,*a): pass
    def authed(self):
        return TOKEN in (self.headers.get('Cookie') or '')
    def send_html(self,body,code=200,extra=None):
        b=body.encode(); self.send_response(code)
        self.send_header('Content-Type','text/html;charset=utf-8')
        if extra:
            for k,v in extra.items(): self.send_header(k,v)
        self.end_headers(); self.wfile.write(b)
    def do_GET(self):
        if not self.authed():
            return self.send_html('<meta charset=utf-8><title>同步管理后台</title><body style="font-family:sans-serif;max-width:360px;margin:80px auto"><h2>多账号管家同步后台</h2><form method=post action=/admin/login><input type=password name=pw placeholder=管理员密码 style="width:100%;padding:10px"><button style="width:100%;padding:10px;margin-top:10px">登录</button></form></body>')
        p=dbpath()
        if not p: return self.send_html('未找到数据库')
        c=sqlite3.connect('file:'+p+'?mode=ro',uri=True); c.row_factory=sqlite3.Row
        ts=tables(c)
        ut=None
        for t in ts:
            cs=cols(c,t)
            if any(x in cs for x in ('username','user_name','name','account')) and t not in ('sqlite_sequence',):
                ut=t; break
        if not ut:
            return self.send_html('<meta charset=utf-8>未识别用户表，表：'+esc(ts))
        ucs=cols(c,ut)
        namecol=next(x for x in ('username','user_name','name','account') if x in ucs)
        idcol='id' if 'id' in ucs else ucs[0]
        timecol=next((x for x in ucs if 'creat' in x or 'regist' in x),None)
        users=list(c.execute(f'select * from "{ut}"'))
        today=0
        rows=''
        for u in users:
            uid=u[idcol]
            dev='-'; snap='-'; last='-'
            for t in ts:
                if t==ut: continue
                cs=cols(c,t)
                if 'user_id' in cs:
                    n=c.execute(f'select count(*) from "{t}" where user_id=?',(uid,)).fetchone()[0]
                    if 'device' in t: dev=n
                    blobcols=[x for x in cs if any(k in x for k in ('data','payload','snapshot','content','blob'))]
                    if blobcols and ('snap' in t or 'blob' in t or 'data' in t):
                        s=c.execute(f'select coalesce(sum(length("{blobcols[0]}")),0) from "{t}" where user_id=?',(uid,)).fetchone()[0]
                        snap=f'{s/1024:.1f} KB'
                    upd=[x for x in cs if 'updat' in x or 'sync' in x or 'seen' in x]
                    if upd:
                        v=c.execute(f'select max("{upd[0]}") from "{t}" where user_id=?',(uid,)).fetchone()[0]
                        if v: last=v
            reg=u[timecol] if timecol else '-'
            import datetime
            if reg and str(reg)[:10]==datetime.date.today().isoformat(): today+=1
            rows+=f'<tr><td>{esc(u[namecol])}</td><td>{esc(reg)}</td><td>{esc(dev)}</td><td>{esc(snap)}</td><td>{esc(last)}</td><td><form method=post action=/admin/delete onsubmit="return confirm(\'确定删除该用户？\')"><input type=hidden name=uid value="{esc(uid)}"><button>删除</button></form></td></tr>'
        body=f'''<meta charset=utf-8><title>同步管理后台</title><body style="font-family:sans-serif;max-width:900px;margin:40px auto;padding:0 16px">
<h2>多账号管家同步后台</h2><p>总用户 {len(users)} · 今日注册 {today}</p>
<p style="color:#888">用户数据为端到端加密，后台只能查看元信息，无法查看账号/Cookie 内容。</p>
<table border=1 cellspacing=0 cellpadding=8 style="border-collapse:collapse;width:100%"><tr><th>用户名<th>注册时间<th>设备数<th>快照大小<th>最后同步<th>操作</tr>{rows}</table></body>'''
        self.send_html(body)
    def do_POST(self):
        n=int(self.headers.get('Content-Length') or 0)
        data=urllib.parse.parse_qs(self.rfile.read(n).decode())
        if self.path.startswith('/admin/login'):
            if data.get('pw',[''])[0]==PW:
                return self.send_html('<meta http-equiv=refresh content="0;url=/admin">',extra={'Set-Cookie':f'admin_token={TOKEN}; Path=/admin; HttpOnly; Secure'})
            return self.send_html('密码错误 <a href=/admin>返回</a>',403)
        if not self.authed(): return self.send_html('未登录',403)
        if self.path.startswith('/admin/delete'):
            uid=data.get('uid',[''])[0]; p=dbpath()
            c=sqlite3.connect(p); ts=tables(c)
            for t in ts:
                cs=cols(c,t)
                if 'user_id' in cs:
                    try: c.execute(f'delete from "{t}" where user_id=?',(uid,))
                    except Exception: pass
            for t in ts:
                cs=cols(c,t)
                if any(x in cs for x in ('username','user_name','name','account')) and 'id' in cs:
                    c.execute(f'delete from "{t}" where id=?',(uid,)); break
            c.commit(); c.close()
            return self.send_html('<meta http-equiv=refresh content="0;url=/admin">已删除')
HTTPServer(('127.0.0.1',8788),H).serve_forever()
PYEOF
cat > /etc/systemd/system/sync-admin.service <<EOF
[Unit]
Description=sync admin
After=network.target
[Service]
ExecStart=/usr/bin/python3 $BASE/admin/admin.py
Restart=always
[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload; systemctl enable --now sync-admin; sleep 1; curl -s -o /dev/null -w "admin:%{http_code}\n" http://127.0.0.1:8788/admin
# 3 nginx site (http first for acme)
mkdir -p /www/wwwroot/$DOMAIN /www/server/panel/vhost/rewrite
touch /www/server/panel/vhost/rewrite/$DOMAIN.conf
cat > /www/server/panel/vhost/nginx/$DOMAIN.conf <<EOF
server {
    listen 80;
    server_name $DOMAIN;
    root /www/wwwroot/$DOMAIN;
    location /.well-known/acme-challenge/ { root /www/wwwroot/$DOMAIN; }
    location /admin {
        proxy_pass http://127.0.0.1:8788;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
    location / {
        proxy_pass http://127.0.0.1:8787;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 3600s;
    }
    access_log /www/wwwlogs/$DOMAIN.log;
    error_log /www/wwwlogs/$DOMAIN.error.log;
}
EOF
/www/server/nginx/sbin/nginx -t && /www/server/nginx/sbin/nginx -s reload
sleep 1; curl -s http://$DOMAIN/health; echo
# 4 SSL via acme.sh
if [ ! -x ~/.acme.sh/acme.sh ]; then curl -s https://get.acme.sh | sh -s email=admin@$DOMAIN; fi
~/.acme.sh/acme.sh --set-default-ca --server letsencrypt
~/.acme.sh/acme.sh --issue -d $DOMAIN -w /www/wwwroot/$DOMAIN --keylength ec-256
mkdir -p /www/server/panel/vhost/cert/$DOMAIN
~/.acme.sh/acme.sh --install-cert -d $DOMAIN --ecc \
  --fullchain-file /www/server/panel/vhost/cert/$DOMAIN/fullchain.pem \
  --key-file /www/server/panel/vhost/cert/$DOMAIN/privkey.pem \
  --reloadcmd "/www/server/nginx/sbin/nginx -s reload"
if [ -f /www/server/panel/vhost/cert/$DOMAIN/fullchain.pem ]; then
cat > /www/server/panel/vhost/nginx/$DOMAIN.conf <<EOF
server {
    listen 80;
    server_name $DOMAIN;
    location /.well-known/acme-challenge/ { root /www/wwwroot/$DOMAIN; }
    location / { return 301 https://\$host\$request_uri; }
}
server {
    listen 443 ssl;
    http2 on;
    server_name $DOMAIN;
    root /www/wwwroot/$DOMAIN;
    ssl_certificate /www/server/panel/vhost/cert/$DOMAIN/fullchain.pem;
    ssl_certificate_key /www/server/panel/vhost/cert/$DOMAIN/privkey.pem;
    ssl_protocols TLSv1.2 TLSv1.3;
    location /admin {
        proxy_pass http://127.0.0.1:8788;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
    location / {
        proxy_pass http://127.0.0.1:8787;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 3600s;
    }
    access_log /www/wwwlogs/$DOMAIN.log;
    error_log /www/wwwlogs/$DOMAIN.error.log;
}
EOF
/www/server/nginx/sbin/nginx -t && /www/server/nginx/sbin/nginx -s reload
fi
rm -f /www/wwwroot/tegongju.com/sync-status.txt
echo "===RESULT==="
curl -s http://127.0.0.1:8787/health; echo
curl -sk https://$DOMAIN/health; echo
curl -sk -o /dev/null -w "admin_https:%{http_code}\n" https://$DOMAIN/admin
echo "ADMIN_PW:$(cat $BASE/admin-password.txt)"
echo "===DONE==="
cp /tmp/sync-deploy2.log /www/wwwroot/$DOMAIN/deploy-status.txt 2>/dev/null
