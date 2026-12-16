"""Small, on-demand ScreenPad projections. Existing tools remain authoritative."""
import json,subprocess,os,sqlite3,time
from pathlib import Path
import engineering as e

def output(argv,cwd=None):
 try:
  r=subprocess.run(argv,cwd=cwd,capture_output=True,text=True,timeout=3)
  return r.stdout.strip()[:4000] if r.returncode==0 else ''
 except (OSError,subprocess.SubprocessError):return ''

def snapshot(mode,project=None):
 if mode not in ('normal','coding','simulation','hardware','drawing'):raise ValueError('Unknown instrument')
 projects=e.projects()
 p=next((row for row in projects if row['id']==project),None)
 root=None
 if p:
  try:root=e.checkout(p)
  except (OSError,ValueError):pass
 project_note=('Saved project is no longer registered' if not p else 'Checkout unavailable on this host') if project and not root else ''
 cards=[]
 def card(title,value,detail='',action='',**metadata):cards.append(dict(title=title,value=str(value),detail=detail,action=action,**metadata))
 receipts=e.read(e.state()/'receipts.json',{'events':[]}).get('events',[])
 latest=next((r for r in reversed(receipts) if r.get('kind')=='job.completed' and (not project or r.get('project')==project)),None)
 if mode=='coding':
  sessions=output(['tmux','list-sessions','-F','#{session_name}']).splitlines()
  agents=[]
  for proc in Path('/proc').iterdir():
   if not proc.name.isdigit():continue
   try:
    if proc.stat().st_uid!=os.getuid():continue
    name=(proc/'comm').read_text().strip()
    if name in ('codex','claude','opencode'):agents.append(name)
   except OSError:pass
  card('AGENTS',str(len(agents))+' active processes',' · '.join(sorted(set(agents))) or 'No CLI agent process detected','terminal')
  branch=output(['git','branch','--show-current'],root) if root else ''
  changes=output(['git','status','--porcelain'],root).splitlines() if root else []
  card('GIT',branch or ('Checkout unavailable' if project and not root else 'Branch unavailable' if root else 'Choose a project'),str(len(changes))+' changed paths' if root else 'Select an available project','project')
  job=latest.get('data',{}).get('job','') if latest else ''
  job_host=latest.get('host','') if latest else ''
  card('LAST RUN',latest.get('data',{}).get('outcome','No receipt') if latest else 'No recorded run',
       job or 'No success inferred','job-log' if job and job_host in ('arete','homie') else 'engineering',
       job=job,host=job_host)
  trees=output(['git','worktree','list','--porcelain'],root) if root else ''
  card('WORKTREES',sum(l.startswith('worktree ') for l in trees.splitlines()) if root else '—',str(len(sessions))+' tmux sessions · '+(p.get('title',project) if p else 'Choose a project'),'project')
 elif mode=='drawing':
  from drawing import status
  pen=status();card('PEN',pen['model'] if pen['connected'] else 'Disconnected',pen['mappedOutput'],'drawing');card('SCRATCH','Native ink','Resume or start a sheet','drawing');card('LEARNING','Linked diagram','Obsidian editable drawing','drawing');card('PRESSURE','Explicit test','No background stroke collection','drawing')
 elif mode=='hardware':
  inventory=e.hardware_inventory();devices=inventory['devices']
  card('KNOWN DEVICES',len(devices),'Hardware passports','hardware')
  for d in devices[:3]:card(d.get('label',d.get('id','DEVICE')),d.get('status',d.get('state','Inspect')),d.get('node',''),'hardware')
  while len(cards)<4:card('PASSPORT','No device selected','Register identity before choosing a port','hardware')
 elif mode=='simulation':
  environments=list(p.get('environments',{})) if p else []
  card('ENVIRONMENT',environments[0] if environments else 'Choose a project','Readiness is checked explicitly','engineering')
  card('PREFLIGHT','Not run in this view','Use the reviewed project preflight','preflight')
  card('ROS GRAPH','Inspect on demand','No persistent graph discovery','engineering')
  card('LAST RUN',latest.get('data',{}).get('outcome','No receipt') if latest else 'No recorded run',latest.get('data',{}).get('job','') if latest else 'Run provenance is preserved','engineering')
 else:
  presence=e.read(e.home()/'.local/state/sensei-den/presence.json',{})
  card('DEN',presence.get('mode',{}).get('effective','Unknown'),'Explicit input controls in System → Den','den')
  card('CURRENT PROJECT',p.get('title',project) if p else 'Choose a project','Keep one useful context nearby','project')
  count=None
  db=e.home()/'.local/share/sensei-calendar/calendar.sqlite'
  if db.exists():
   try:
    with sqlite3.connect(db.as_uri()+'?mode=ro',uri=True,timeout=1) as conn:count=conn.execute('select count(*) from tasks where done=0 and archived=0').fetchone()[0]
   except sqlite3.Error:pass
  card('AGENDA',str(count)+' open tasks' if count is not None else 'Tasks & reviews','Source-owned calendar; no duplicate task records','calendar')
  card('CAPTURE','Keep an observation','Screenshot, revision and run evidence','capture')
 touch=Path('/sys/bus/i2c/devices/i2c-ELAN9009:00')
 touch_state=('detected' if (touch/'driver').is_symlink() else 'detached') if touch.exists() else 'unknown'
 return {'version':1,'mode':mode,'host':e.machine(),'project':project,'checkout':str(root) if root else '', 'screenpadTouch':touch_state,'projects':[{'id':row['id'],'title':row.get('title',row['id'])} for row in projects],'cards':cards,'note':project_note}
