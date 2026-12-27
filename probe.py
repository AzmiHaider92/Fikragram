import re,urllib.request as u
a='Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1'
def get(x): return u.urlopen(u.Request(x,headers={'User-Agent':a,'Accept-Language':'en','Referer':'https://com.azmihaider.fikragram/'}),timeout=30).read().decode('utf8','replace')
h=get('https://www.youtube.com/embed/S_K3dwEgJUk?playsinline=1&controls=0&rel=0&enablejsapi=1&origin=https://com.azmihaider.fikragram')
print('AB eflags',re.findall(r'"embeds?_[a-z_0-9]*":(?:"[^"]*"|[\w.]+)',h))
print('AB scripts',sorted(set(re.findall(r'https?:[^"\' ]+?(?:\.js|/js/[^"\' ]+|/ss/[^"\' ]+)',h.replace('\\/','/'))))[:20], re.findall(r'<script[^>]{0,400}src="[^"]+"',h)[:10])
urls=set(x for x in re.findall(r'src="([^"]+)"',h) if 'js' in x)|set(re.findall(r'"(/s/player/[^"]+?\.js)"',h.replace('\\/','/')))
urls={x if x.startswith('http') else 'https://www.youtube.com'+x for x in urls}
for p in urls:
    try: t=get(p.replace('&amp;','&'))
    except Exception as e: print('AB bad',p[:200],e); continue
    print('AB FILE',p[:260],len(t))
    for k in ['delay_controls_hide','player-controls-content','new-controls','fadein','ytmCuedOverlayShorts','reel-player-overlay','isShortsMode','hideControls','autohide','setAutoHide','onAutohide']:
        ms=[m.start() for m in re.finditer(re.escape(k),t)]; print('AB KEY',k,len(ms)); last=-9999;c=0
        for m in ms:
            if m-last<600: continue
            last=m;c+=1
            if c>6: break
            print('AB   ..',t[max(0,m-500):m+600].replace('\n',' '))
