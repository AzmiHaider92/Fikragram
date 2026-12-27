import re,sys,urllib.request as u
a='Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1'
def get(x): return u.urlopen(u.Request(x,headers={'User-Agent':a,'Referer':'https://www.youtube.com/'}),timeout=30).read().decode('utf8','replace')
o=open('out.txt').read()
for p in sorted(set(re.findall(r'https://www\.youtube\.com/s/\S+',o))):
    try: t=get(p)
    except Exception as e: print('AB bad',p[:160],e); continue
    print('AB FILE',p[:300],len(t))
    for k in ['isEmbedsShortsMode(){','isEmbedsShortsMode=','delay_controls_hide','player-controls-content','new-controls','fadein','hideControls']:
        ms=[m.start() for m in re.finditer(re.escape(k),t)]
        if ms: print('AB KEY',k,len(ms))
        last=-9999;c=0
        for m in ms:
            if m-last<800: continue
            last=m;c+=1
            if c>5: break
            print('AB   ..',t[max(0,m-600):m+900].replace('\n',' '))
