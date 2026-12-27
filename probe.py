import re,json,urllib.request as u
A='Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1'
def get(x,ck=''): return u.urlopen(u.Request(x,headers={'User-Agent':A,'Accept-Language':'en','Referer':'https://com.azmihaider.fikragram/','Cookie':ck}),timeout=30).read().decode('utf8','replace')
t=get('https://www.youtube.com/s/_/ytembeds/_/js/k=ytembeds.base.en_US.8shC5uQdh8w.2021.O/ck=ytembeds.base.qt4fzGrUa_0.L.W.O/am=AAAAAAABAMAB/d=1/exm=base,root/excm=base,root/ed=1/br=1/rs=AGKMywH4LPspX8J2pHZZtFqyFq1PQpGx0g/m=r78Drb'); print('AB FILE',len(t))
for k in ['shorts-embeds','ytShortsEmbedsHost','SHORTS_EMBED','ShortsEmbeds','shortsEmbeds','embeds_enable_shorts','isShortsEligible','isEmbedsShortsMode','reelWatch','embedsShorts','SHORTS_EMBEDS']:
    ms=[m.start() for m in re.finditer(re.escape(k),t)]; print('AB KEY',k,len(ms)); last=-9999;c=0
    for m in ms:
        if m-last<700: continue
        last=m;c+=1
        if c>4: break
        print('AB   ..',t[max(0,m-900):m+700].replace('\n',' '))
ids={}
for ch,w in [('UUSHIBaDdAbGlFDeS33shmlD0A','eight months'),('UUSHGHZpIpAWJQ-Jy_CeCdXhMA','How Will History')]:
    f=get('https://www.youtube.com/feeds/videos.xml?playlist_id='+ch)
    for i,ti in re.findall(r'<yt:videoId>(.*?)</yt:videoId>.*?<title>(.*?)</title>',f,re.S):
        if w.lower() in ti.lower(): ids[w]=i
print('AB IDS',ids)
q='?playsinline=1&controls=0&rel=0&enablejsapi=1&origin=https://com.azmihaider.fikragram&widgetid=1'
def keys(h):
    d={}
    for m in re.finditer(r'"([a-zA-Z_0-9]*(?:[sS]hort|embeds)[a-zA-Z_0-9]*)":("[^"]{0,80}"|true|false|[\d.]+)',h): d[m[1]]=m[2]
    return d
for w,i in list(ids.items()):
    for n in range(4):
        h=get('https://www.youtube.com/embed/'+i+q); k=keys(h)
        body=re.sub(r'<script.*?</script>','',h,flags=re.S)
        print('AB PAGE',w,i,n,len(h),'exp=',re.findall(r'"(?:EXPERIMENTS_TOKEN|serializedExperimentIds)":"([^"]{0,60})',h)[:1],'tags',sorted(set(re.findall(r'<([a-z]+-[a-z-]+)',h)))[:12], {a:b for a,b in k.items() if 'mweb' not in a})
