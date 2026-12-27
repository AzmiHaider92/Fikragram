import re,urllib.request as u,time,concurrent.futures as c
H={'science':'veritasium SteveMould NileRed ScienceMarshall minutephysics SciShow kurzgesagt MarkRober ActionLabShorts TheActionLab NASA Vsauce CleoAbram',
'drawing':'ProkoTV Jazza drawlikeasir LavaPuddle MarcoBucci SinixDesign DrawingwithWaffles KirstyPartridgeArt circlelinemedia Jaysartpainting ArtProfDotOrg',
'photography':'PeterMcKinnon mangostreet JamiePopple brandonwoelfel jordi.koalitic SeanTucker PiXimperfect thephotographicEye AdoramaTV BandHPhotoVideo pierrelambert',
'technology':'Fireship RealEngineering PracticalEngineeringChannel engineerguyvideo LinusTechTips BranchEducation Lesics MKBHD ThePrimeagen IBMTechnology greatscottlab',
'making':'tested Laurakampf ILikeToMakeStuff FlorianGadsby StuffMadeHere mymechanics Woodworkers StumpyNubs BlacktailStudio JohnMalecki FourEyesFurniture ClickSpring',
'nature':'KQEDDeepLook NatGeo BBCEarth MinuteEarth pbseons AntsCanada CrimePaysButBotanyDoesnt JourneytotheMicrocosmos epicgardening MontereyBayAquarium EmilyGraslie',
'languages':'EnglishwithLucy RobWords Langfocus Easygerman EasySpanish bbclearningenglish LinguaMarina Polyglots EnglishAddictwithMrDuncan DreamingSpanish rachelsenglish TEDEd',
'design':'TheFutur StewartHicks DamiLeeArch DezeenMagazine Vox 99pi flux-academy DesignTheory WillPaterson SatoriGraphics architecturaldigest juxtopposed'}
def get(x):
    r=u.Request(x,headers={'User-Agent':'Mozilla/5.0','Accept-Language':'en','Cookie':'SOCS=CAI'}); return u.urlopen(r,timeout=20).read().decode('utf8','replace')
def one(a):
    t,h=a
    try:
        p=get('https://www.youtube.com/@'+h); i=re.search(r'"externalId":"(UC[\w-]{22})"',p) or re.search(r'channel_id=(UC[\w-]{22})',p); i=i[1]
    except Exception as e: return f'BAD {t} {h} page {e}'
    try:
        f=get('https://www.youtube.com/feeds/videos.xml?playlist_id=UUSH'+i[2:])
        ti=re.findall(r'<media:title>(.*?)</media:title>',f); d=re.findall(r'<published>(.*?)</published>',f); n=re.search(r'<author>\s*<name>(.*?)</name>',f)
        return f'OK {t}|{h}|{i}|{n and n[1]}|{len(ti)}|{d[1][:10] if len(d)>1 else ""}|'+' ## '.join(x[:60] for x in ti[:4])
    except Exception as e: return f'BAD {t} {h} {i} feed {e}'
with c.ThreadPoolExecutor(4) as x:
    for r in x.map(one,[(t,h) for t,v in H.items() for h in v.split()]): print('R>',r,flush=True)
print('SAMPLE',get('https://www.youtube.com/feeds/videos.xml?playlist_id=UUSHHnyfMqiRRG1u-2MsSQLbXA')[:3000])
