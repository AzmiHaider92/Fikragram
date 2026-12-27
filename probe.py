import re,urllib.request as u
A='Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1'
def get(x): return u.urlopen(u.Request(x,headers={'User-Agent':A,'Referer':'https://com.azmihaider.fikragram/'}),timeout=30).read().decode('utf8','replace')
h=get('https://www.youtube.com/embed/8f07dBhXIzc?playsinline=1&controls=0&enablejsapi=1&origin=https://com.azmihaider.fikragram')
p=re.search(r'/s/player/[^"\\]+?base\.js',h.replace('\\/','/'))[0]; t=get('https://www.youtube.com'+p); print('AB',p,len(t))
print('AB FLAGS',re.findall(r'"([a-z0-9_]*(?:preload|gapless|prefetch|prebuffer|queue_)[a-z0-9_]*)":("?[\w.]+"?)',h))
for k,b,a in [('preloadVideoById',250,700),('preloadVideoByPlayerVars',200,900),('supportsGaplessShorts',200,500)]:
    ms=[m.start() for m in re.finditer(k,t)]; print('AB KEY',k,len(ms)); last=-9999
    for m in ms[:8]:
        if m-last<500: continue
        last=m; print('AB   ..',t[max(0,m-b):m+a].replace('\n',' '))
# the function names assigned to the preload commands, then their bodies
for name in set(re.findall(r'"preloadVideoBy(?:Id|PlayerVars)",\s*this\.([\w$]+)',t)):
    for m in list(re.finditer(r'[;}]\s*'+re.escape(name)+r'\([\w,$={} ]*\)\{',t))[:3]: print('AB BODY',name,t[m.start():m.start()+1100].replace('\n',' '))
