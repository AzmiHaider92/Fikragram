import re,urllib.request as u
UA={'phone':'Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1'}
def get(x,a): 
    r=u.Request(x,headers={'User-Agent':a,'Accept-Language':'en','Referer':'https://com.azmihaider.fikragram/'}); return u.urlopen(r,timeout=30).read().decode('utf8','replace')
seen=set()
for n,a in UA.items():
    h=get('https://www.youtube.com/embed/S_K3dwEgJUk?playsinline=1&controls=0&rel=0&enablejsapi=1&origin=https://com.azmihaider.fikragram',a)
    js=set(re.findall(r'(?:src|href)="(/s/[^"]+?\.js)"',h))|set(re.findall(r'"(/s/player/[^"]+?\.js)"',h.replace('\\/','/')))
    print('AB page',len(h),sorted(js))
    print('AB flags',re.findall(r'"[a-z_]*(?:short|control|autohide|overlay)[a-z_]*":(?:"[^"]*"|\w+)',h)[:60])
    for p in js:
        if p in seen: continue
        seen.add(p); t=get('https://www.youtube.com'+p,a); print('AB FILE',p,len(t))
        for k in ['fadein','player-controls-content','new-controls','ytp-shorts-mode','ytmCuedOverlayShorts','reel-player-overlay-actions','hideControls','controlsTimeout','autohide','showControls','CONTROLS_TIMEOUT','controlsVisible']:
            ms=[m.start() for m in re.finditer(re.escape(k),t)]
            print('AB KEY',k,len(ms))
            last=-9999
            c=0
            for m in ms:
                if m-last<500: continue
                last=m; c+=1
                if c>5: break
                print('AB   ..',t[max(0,m-330):m+380].replace('\n',' '))
