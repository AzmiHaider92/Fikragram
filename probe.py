import re,sys,urllib.request as u
a='Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1'
def get(x): return u.urlopen(u.Request(x,headers={'User-Agent':a,'Referer':'https://www.youtube.com/'}),timeout=30).read().decode('utf8','replace')
o=open('out.txt').read()
for p in sorted(set(re.findall(r'https://www\.youtube\.com/s/\S+m=r78Drb',o)))[:1]:
    t=get(p); print('AB FILE',len(t))
    for k,b,a_ in [('.Qo',900,900),('fadein:t',3800,0),('.Gj',250,300),('hideVideoInfo',300,300),('wakeUpControls',300,300),('isMutedByEmbedsMutedAutoplay',300,300),('hideControls',200,300),('.tA',400,400),('.xA',300,300),('setTimeout(',160,260)]:
        ms=[m.start() for m in re.finditer(re.escape(k),t)]; print('AB KEY',k,len(ms)); last=-9999;c=0
        for m in ms:
            if m-last<500 or t[m+len(k)].isalnum() and k[0]=='.': continue
            if k=='setTimeout(' and not re.search('Qo|hide|ontrols|visible',t[m-160:m+260]): continue
            last=m;c+=1
            if c>5: break
            print('AB   ..',t[max(0,m-b):m+a_].replace('\n',' '))
