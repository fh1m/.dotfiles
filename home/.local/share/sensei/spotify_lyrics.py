"""Bounded lyrics lookup with local overrides, conservative matching and stale fallback."""
import hashlib,json,os,re,time,unicodedata,urllib.request,urllib.parse,urllib.error
from pathlib import Path
from difflib import SequenceMatcher
from xml.etree import ElementTree
CACHE=Path.home()/'.cache/sensei-spotify/lyrics-v2'
LOCAL=Path.home()/'.local/share/sensei-spotify/lyrics'

def identity(track):
 return hashlib.sha256((str(track.get('title','')).strip()+'|'+str(track.get('artist','')).split(',')[0].strip()+'|'+str(round(float(track.get('duration') or 0)/1000))).encode()).hexdigest()
def atomic(path,data):
 path.parent.mkdir(parents=True,exist_ok=True,mode=0o700)
 temp=path.with_name(path.name+'.'+str(os.getpid())+'.tmp')
 with temp.open('w') as f:os.chmod(temp,0o600);json.dump(data,f,ensure_ascii=False)
 temp.replace(path)
def normalized(value):
 return ' '.join(re.findall(r'\w+',unicodedata.normalize('NFKC',str(value)).casefold()))
def clean_title(value):
 return re.sub(r'\s*[-–]\s*(?:\d{4}\s*)?remaster(?:ed)?.*$','',re.sub(r'\s*[\[(](?:feat\.?|ft\.?|remaster(?:ed)?)[^\])]*[\])]','',value,flags=re.I),flags=re.I).strip()

TIMESTAMP=re.compile(r'\[(\d+):([0-5]?\d(?:[.:]\d{1,3})?)\]')
VERSION=re.compile(r'\b(sped up|slowed|live|acoustic|instrumental|karaoke|remix|radio edit|demo|nightcore|reverb)\b')

def parse(data,provider='LRCLIB'):
 if not isinstance(data,dict):data={}
 raw=data.get('syncedLyrics') or '';raw=raw if isinstance(raw,str) else '';lines=[]
 offset=re.search(r'\[offset:\s*([+-]?\d{1,8})\s*\]',raw,re.I);shift=int(offset.group(1)) if offset else 0
 for line in raw.splitlines():
  stamps=list(TIMESTAMP.finditer(line))
  if not stamps:continue
  words=re.sub(r'<\d+:[0-5]?\d(?:[.:]\d{1,3})?>','',TIMESTAMP.sub('',line)).strip()
  for stamp in stamps:
   minute,second=stamp.groups()
   lines.append({'time':max(0,round((int(minute)*60+float(second.replace(':','.')))*1000)+shift),'text':words})
 lines.sort(key=lambda v:v['time'])
 return {'lines':lines,'plain':data.get('plainLyrics') or '', 'synced':any(line['text'] for line in lines),'instrumental':bool(data.get('instrumental')),'provider':provider,'notice':'Instrumental · no sung lyrics' if data.get('instrumental') else ''}

def ttml_time(value):
 if re.fullmatch(r'\d+(?:\.\d+)?(?:ms|s)',value):
  return round(float(value[:-2])) if value.endswith('ms') else round(float(value[:-1])*1000)
 if not re.fullmatch(r'(?:\d+:)?\d{1,2}:[0-5]?\d(?:\.\d+)?',value):return None
 return round(sum(float(part)*60**i for i,part in enumerate(reversed(value.split(':'))))*1000)

def parse_ttml(raw,duration):
 if not isinstance(raw,str) or not raw or '<!' in raw:return None
 try:document=ElementTree.fromstring(raw)
 except ElementTree.ParseError:return None
 lines=[]
 for paragraph in document.findall('.//{*}p'):
  start=ttml_time(paragraph.get('begin',''))
  end=ttml_time(paragraph.get('end',''))
  words=' '.join(''.join(paragraph.itertext()).split())
  if start is None or not words:continue
  line={'time':start,'text':words}
  if end is not None and end>start:line['end']=end
  lines.append(line)
 result=dict(parse({},'Better Lyrics'),lines=sorted(lines,key=lambda line:line['time']),synced=bool(lines))
 return result if fits_duration(result,duration) else None

def fits_duration(result,duration):
 return result['synced'] and (not duration or result['lines'][-1]['time']<=(duration+3)*1000)

def fetch(url):
 req=urllib.request.Request(url,headers={'User-Agent':'SenseiDen/2.0 (personal lyrics viewer)','Accept':'application/json'})
 try:
  with urllib.request.urlopen(req,timeout=3.5) as response:
   data=response.read(2*1024*1024+1)
   if len(data)>2*1024*1024:raise ValueError('Lyrics response too large')
   return json.loads(data)
 except urllib.error.HTTPError as ex:
  if ex.code==404:return None
  raise

def choose(items,title,artist,duration,album=''):
 matches=[]
 wanted=normalized(clean_title(title));versions=set(VERSION.findall(wanted))
 primary=normalized(re.split(r'\s+(?:feat\.?|ft\.?|featuring)\s+|,',artist,maxsplit=1,flags=re.I)[0])
 for item in items if isinstance(items,list) else []:
  if not isinstance(item,dict):continue
  name=normalized(clean_title(str(item.get('trackName') or '')))
  if set(VERSION.findall(name))!=versions:continue
  ts=SequenceMatcher(None,wanted,name).ratio()
  credited=normalized(re.split(r'\s+(?:feat\.?|ft\.?|featuring)\s+|,',str(item.get('artistName') or ''),maxsplit=1,flags=re.I)[0])
  ar=SequenceMatcher(None,primary,credited).ratio()
  try:delta=abs(float(item.get('duration') or 0)-duration) if duration else 0
  except (TypeError,ValueError):continue
  if ts<.88 or ar<.78 or (duration and delta>max(4,duration*.025)):continue
  if not duration and (ts!=1 or ar!=1):continue
  timed=fits_duration(parse(item),duration)
  same_album=bool(album and normalized(album)==normalized(item.get('albumName','')))
  if timed or item.get('plainLyrics') or item.get('instrumental'):
   matches.append(((timed,ts+ar+(.10 if same_album else 0)-delta/50),item))
 return max(matches,key=lambda x:x[0])[1] if matches else None

def better_lyrics(title,artist,album,duration):
 if not duration:return None
 params=urllib.parse.urlencode({'s':title,'a':artist,'al':album,'d':round(duration)})
 base='https://api.betterlyrics.org/'
 try:data=fetch(base+'getLyrics?'+params)
 except urllib.error.HTTPError as ex:
  if ex.code!=401:raise
  data=None  # Uncached TTML may require a key. Kugou has a documented public endpoint.
 if isinstance(data,dict) and (data.get('score') is None or float(data['score'])>=.85):
  result=parse_ttml(data.get('ttml'),duration)
  if result:return result
 data=fetch(base+'kugou/getLyrics?'+params)
 result=parse({'syncedLyrics':data.get('lyrics') if isinstance(data,dict) else None},'Kugou via Better Lyrics')
 return result if fits_duration(result,duration) else None

def musixmatch(track,timed=False):
 # Only a user-provided licensed API key; never reuse a web client's token.
 key=os.environ.get('MUSIXMATCH_API_KEY','').strip()
 if not key:
  try:key=(Path.home()/'.config/sensei-spotify/musixmatch.key').read_text().strip()
  except OSError:return None
 if not key:return None
 params={'q_track':str(track.get('title',''))[:250],'q_artist':str(track.get('artist','')).split(',')[0][:200],'apikey':key,'format':'json'}
 duration=float(track.get('duration') or 0)/1000
 if timed:
  if not duration:return None
  params.update(subtitle_format='lrc',f_subtitle_length=round(duration),f_subtitle_length_max_deviation=3)
 kind='subtitle' if timed else 'lyrics'
 data=fetch(f'https://api.musixmatch.com/ws/1.1/matcher.{kind}.get?'+urllib.parse.urlencode(params))
 if data is None:return None
 if not isinstance(data,dict):raise ValueError('Invalid Musixmatch response')
 message=data.get('message',{})
 if not isinstance(message,dict):raise ValueError('Invalid Musixmatch response')
 header=message.get('header',{})
 if not isinstance(header,dict):raise ValueError('Invalid Musixmatch response')
 code=int(header.get('status_code',0))
 if code==404:return None
 if code!=200:raise ValueError('Musixmatch is unavailable or requires authorization')
 body=message.get('body',{})
 lyrics=body.get(kind,{}) if isinstance(body,dict) else {}
 if not isinstance(lyrics,dict):return None
 if lyrics.get('restricted'):return None
 text=str(lyrics.get('subtitle_body' if timed else 'lyrics_body') or '').strip()
 if not text:return None
 result=parse({'syncedLyrics' if timed else 'plainLyrics':text},'Musixmatch')
 if timed and not fits_duration(result,duration):return None
 result['notice']=str(lyrics.get('lyrics_copyright') or lyrics.get('subtitle_copyright') or 'Musixmatch · licensed lyrics')
 result['attribution_url']=str(lyrics.get('backlink_url') or 'https://www.musixmatch.com/')
 return result

def lookup(track,refresh=False):
 title=str(track.get('title','')).strip()[:250];artist=str(track.get('artist','')).split(',')[0].strip()[:200]
 empty={'lines':[],'plain':'','synced':False,'provider':'','notice':'Start a song to follow its lyrics.'}
 if not title or not artist:return empty
 key=identity(track);path=CACHE/(key+'.json');offset_path=LOCAL/(key+'.offset.json');offset=0
 try:offset=max(-60000,min(60000,int(json.loads(offset_path.read_text())['offset'])))
 except (OSError,ValueError,KeyError,TypeError):pass
 # Local files always win, including after a cached online hit.
 readable=re.sub(r'[/\\\x00-\x1f]','_',artist+' - '+title)[:180]
 for suffix in ('.lrc','.txt'):
  local=LOCAL/(key+suffix)
  if not local.is_file():local=LOCAL/(readable+suffix)
  if local.is_file():
   if local.stat().st_size>2*1024*1024:continue
   text=local.read_text(errors='replace');return dict(parse({'syncedLyrics':text if suffix=='.lrc' else '', 'plainLyrics':text},'Local'),offset=offset)
 saved={}
 try:saved=json.loads(path.read_text())
 except (OSError,ValueError):pass
 if not isinstance(saved,dict):saved={}
 stable=bool(saved.get('synced') or (saved.get('instrumental') and saved.get('lookupRevision')==3))
 ttl=30*86400 if stable else 3600 if saved.get('plain') else 900
 if saved and not refresh and (stable or saved.get('lookupRevision')==3):
  try:
   if time.time()-path.stat().st_mtime<ttl:return dict(saved,offset=offset)
  except OSError:pass

 duration=max(0,float(track.get('duration') or 0)/1000)
 album=str(track.get('album') or '').strip()[:250]
 unavailable=False

 def attempt(operation):
  nonlocal unavailable
  try:return operation()
  except (OSError,ValueError,TypeError,TimeoutError):
   unavailable=True
   return None

 def finish(result):
  atomic(path,dict(result,lookupRevision=3))
  return dict(result,offset=offset)

 def usable(data):
  result=parse(data)
  if result['synced'] and not fits_duration(result,duration):
   return dict(result,synced=False,lines=[])
  return result

 params={'track_name':title,'artist_name':artist,'album_name':album,'duration':round(duration)}
 exact=usable(attempt(lambda:fetch('https://lrclib.net/api/get?'+urllib.parse.urlencode(params))) if duration else None)
 if exact['synced']:return finish(exact)

 if not unavailable:
  query=urllib.parse.urlencode({'track_name':clean_title(title),'artist_name':artist})
  items=attempt(lambda:fetch('https://lrclib.net/api/search?'+query))
  match=usable(choose(items,title,artist,duration,album))
  if match['synced']:return finish(match)
  if not exact['plain'] and (match['plain'] or not exact['instrumental']):exact=match

 for provider in (lambda:better_lyrics(title,artist,album,duration),lambda:musixmatch(track,timed=True)):
  timed=attempt(provider)
  if timed:return finish(timed)

 # A refresh or temporary provider failure must never downgrade saved timing to plain text.
 if stable:return dict(saved,offset=offset)
 if exact['plain'] or exact['instrumental']:return finish(exact)
 other=attempt(lambda:fetch('https://api.lyrics.ovh/v1/'+urllib.parse.quote(artist,safe='')+'/'+urllib.parse.quote(clean_title(title),safe='')))
 result=parse({'plainLyrics':other.get('lyrics','') if isinstance(other,dict) else ''},'lyrics.ovh')
 if not result['plain']:result=attempt(lambda:musixmatch(track)) or result
 if result['plain']:return finish(result)
 if saved.get('plain'):return dict(saved,offset=offset,notice=saved.get('notice') or 'Saved lyrics')
 result=dict(empty,notice='Lyrics providers are unavailable. Retry later or add a local lyric file.' if unavailable else 'No reliable lyrics matched this recording. Try Search or add a local lyric file.')
 return dict(result,offset=offset) if unavailable else finish(result)

def save_offset(track,value):
 offset=max(-60000,min(60000,int(value)));atomic(LOCAL/(identity(track)+'.offset.json'),{'offset':offset});return {'ok':True,'offset':offset}
def local_folder(track):
 LOCAL.mkdir(parents=True,exist_ok=True,mode=0o700)
 filename=re.sub(r'[/\\\x00-\x1f]','_',str(track.get('artist','')).split(',')[0].strip()+' - '+str(track.get('title','')).strip())[:180]+'.lrc'
 guide=LOCAL/'HOW-TO.txt'
 guide.write_text('Local lyrics override online results.\nSave UTF-8 .lrc (timed) or .txt (plain), using Artist - Title.\nFor the current song use: '+filename+'\nThen press Retry in the music widget.\nNo timestamps are invented for plain text.\n');guide.chmod(0o600)
 return {'folder':str(LOCAL),'filename':filename,'warning':'Local lyrics: save '+filename+' and press Retry.'}
