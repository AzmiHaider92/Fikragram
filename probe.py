import re,html,urllib.request as u,concurrent.futures as c
H={'space':'NASA astrumspace DrBecky EuropeanSpaceAgency NASAJPL SpaceX scottmanley StarTalk everydayastronaut CoolWorldsLab pbsspacetime NASAGoddard launchpadastronomy',
'history':'TEDEd OverSimplified extrahistory historyhit KingsandGenerals TastingHistory SmithsonianChannel britishmuseum MilesDaviesHistory metmuseum toldinstone InvictaHistory HistoryMatters WeirdHistory SnappyDragon smarthistory fallofcivilizations JackRackam knowledgia worldhistoryencyclopedia ReligionForBreakfast',
'psychology':'Psych2go TheSchoolofLifeTV HealthyGamerGG crashcourse BigThink DrJulie hubermanlab SciShowPsych BetterHelp DrTraceyMarks TherapyinaNutshell SproutsSchools PsychHub apaVideos MedCircle',
'thinking':'crashcourse Vox reuters APArchive ReutersFactCheck snopes kurzgesagt NewsLiteracyProject MediaWise poynter TEDEd CaptainDisillusion potholer54 MiniMinuteMan ProfessorDaveExplains FullFact BBCNews AFPFactCheck DWFactCheck DWNews hankschannel JessicaKellgrenFozard zefrank1',
'writing':'BrandonSanderson AbbieEmmons HelloFutureMe JennaMoreci StudioBinder EllenBrock Reedsy ShaelinWrites LocalScriptMan masterclass ReedsyBooks aliabdaal VinhGiang charismaoncommand toastmasters DiaryofaWriter BookFox writerbrandonmcnulty savannahgilbo NathanBaugh lessonsfromthescreenplay thecloserlook',
'maths':'3blue1brown numberphile standupmaths Mathologer blackpenredpen MindYourDecisions Vihart Numberphile2 AndyMath matholia mathantics tibees TomRocksMaths CrackingTheCryptic DrTreforBazett BriTheMathGuy ProfOmarMath MathVisualProofs howiehua Up_and_Atom chess',
'coding':'Fireship freecodecamp GoogleDevelopers ThePrimeTimeagen WebDevSimplified TwoMinutePapers NetworkChuck ByteByteGo TechWithTim codewithmosh programmingwithmosh IBMTechnology statquest AndrejKarpathy ComputerPhile Computerphile sentdex anthropic-ai OpenAI kevinpowell NeetCode coreyms WelchLabsVideo HuggingFace deeplearningai',
'cooking':'JoshuaWeissman babishculinaryuniverse americastestkitchen EthanChlebowski bonappetit SeriousEats aragusea NickDiGiovanni JKenjiLopezAlt epicurious JacquesPepin gordonramsay MiddleEats chefjeanpierre SortedFood FoodWishes ChineseCookingDemystified KWOOWK thatdudecancook MinuteFood InternetShaquille RecipeTinEats',
'money':'ThePlainBagel EconomicsExplained howmoneyworks TwoCentsPBS twocentspbs PatrickBoyleOnFinance moneymacro WSJ CNBCMakeIt khanacademy PlanetMoney planetmoney FinancialTimes TheEconomist YNABofficial ynab TheFinancialDiet HumphreyYang NischaShah Investopedia damientalksmoney MarginalRevolutionUniversity MRUniversity IMF worldbank',
'music':'DavidBennettPiano adamneely davidbennettpiano RickBeato 12tone JacobCollier andrewhuang MaryspenderMusic RobScallon CharlesCornellStudios NahreSol TwoSetViolin drumeo pianote Drumeo tonebase ClassicFM philharmoniaorchestra GuitarPilgrim JensLarsen justinguitar BeatoClub SamuraiGuitarist ListeningIn',
'health':'MayoClinic clevelandclinic NHS WHO DoctorMike johnshopkinsmedicine BobandBrad AskDoctorJo HarvardHealth StanfordMedicine britishheartfoundation InstituteofHumanAnatomy Dr.MattandDr.Mike squatuniversity uclahealth TomMerrickOfficial YogaWithAdriene SleepFoundation AmericanHeartAssociation MedlifeCrisis PhysicalTherapyVideo HarvardMedicalSchool DrSiobhan',
'philosophy':'PhilosophyTube TheSchoolofLifeTV crashcourse Einzelganger WirelessPhilosophy wirelessphilosophy AlexOConnor CosmicSkeptic BigThink closertotruthTV PursuitofWonder academyofideas philosophizethis DailyStoic TEDEd unsolicitedadvice9198 unsolicitedadvice AeonVideo JeffreyKaplan1 PlatosCave ThinkingPower oxforduniversity WiPhi_Philosophy LetsTalkReligion',
'everyday':'DadhowdoI RedCross BritishRedCross americanredcross StJohnAmbulance homerepairtutor thisoldhouse HomeDepot HowToBasicc ProjectFarm ifixit iFixitYourself familyhandyman ChrisFix NaomiBrockwellTV AllThingsSecured EFForg lifehacker RedCrossAustralia FixThis VancouverCarpenter HomeRenoVisionDIY stjohnambulance seejanedrill RogerWakefield eff'}
def get(x): return u.urlopen(u.Request(x,headers={'User-Agent':'Mozilla/5.0','Accept-Language':'en','Cookie':'SOCS=CAI'}),timeout=20).read().decode('utf8','replace')
def one(a):
    t,h=a
    try:
        p=get('https://www.youtube.com/@'+h); i=(re.search(r'"externalId":"(UC[\w-]{22})"',p) or re.search(r'channel_id=(UC[\w-]{22})',p))[1]
        f=get('https://www.youtube.com/feeds/videos.xml?playlist_id=UUSH'+i[2:])
        ti=re.findall(r'<media:title>(.*?)</media:title>',f); d=re.findall(r'<published>(.*?)</published>',f); n=re.search(r'<author>\s*<name>(.*?)</name>',f)
        return f'{t}|{h}|{i}|{html.unescape(n[1])}|{len(ti)}|{d[1][:10]}|'+' ## '.join(html.unescape(x)[:48] for x in ti[:4])
    except Exception as e: return f'BAD {t} {h} {str(e)[:40]}'
with c.ThreadPoolExecutor(6) as x:
    for r in x.map(one,[(t,h) for t,v in H.items() for h in v.split()]): print('R>',r,flush=True)
