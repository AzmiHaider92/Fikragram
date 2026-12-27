import re,struct,random,urllib.request as u,concurrent.futures as c
def raw(x):
    try: return u.urlopen(u.Request(x,headers={'User-Agent':'Mozilla/5.0'}),timeout=20).read()
    except Exception as e: return None
def size(b):
    i=2
    while i<len(b)-9:
        if b[i]!=0xFF: i+=1; continue
        m=b[i+1]
        if m in(0xC0,0xC1,0xC2): h,w=struct.unpack('>HH',b[i+5:i+9]); return w,h
        i+=2+struct.unpack('>H',b[i+2:i+4])[0]
chs='HnyfMqiRRG1u-2MsSQLbXA -9b7aDP6ZN0coj9-xFnrtw GHZpIpAWJQ-Jy_CeCdXhMA IBaDdAbGlFDeS33shmlD0A xAS_aK7sS2x_bqnlJHDSHw M2LuQ1q5WEc23462tQzBg qZL_f4Jp8yHnv2KNvcsWeg z4tgANd4yy8Oe0iXCdSWfA CODtTcd5M1JavPCOr_Uydg UtWNBWbFL9We-cdXkiAuJA bVg41jzM8UroywvEr73Pdw z2iUx-Imr6HgDC3zAFpjOw'.split()
ids=[]
for x in chs:
    f=raw('https://www.youtube.com/feeds/videos.xml?playlist_id=UUSH'+x)
    if f: ids+=re.findall(r'<yt:videoId>(.*?)</yt:videoId>',f.decode())[:6]
print('AB videos',len(ids))
for n in ['frame0','oar2','oardefault','maxres2','maxresdefault','hq720','hqdefault']:
    with c.ThreadPoolExecutor(8) as p: r=list(p.map(lambda i:raw(f'https://i.ytimg.com/vi/{i}/{n}.jpg'),ids))
    s=[size(b) for b in r if b]; from collections import Counter
    print('AB',n,'found',len(s),'of',len(ids),'sizes',Counter(s).most_common(4),'avg KB',round(sum(len(b) for b in r if b)/1024/max(1,len(s))))
