import time,urllib.request as u
A='Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1'
r=[]
for n in range(30):
    h=u.urlopen(u.Request('https://www.youtube.com/embed/8f07dBhXIzc?playsinline=1&controls=0&rel=0&enablejsapi=1&origin=https://com.azmihaider.fikragram',headers={'User-Agent':A,'Referer':'https://com.azmihaider.fikragram/'}),timeout=30).read().decode('utf8','replace')
    r.append('"embeds_enable_shorts_ui":true' in h); time.sleep(1)
print('AB RATE',sum(r),'of',len(r),''.join('N' if x else '.' for x in r))
