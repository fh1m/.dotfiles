import importlib.util
import json
from pathlib import Path
import sys
import os
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/'home/.local/share/sensei'))
spec=importlib.util.spec_from_file_location('job',ROOT/'home/.local/share/sensei/den_job.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
class Receipts(unittest.TestCase):
 def test_execution_records_success_and_checksums(self):
  with tempfile.TemporaryDirectory() as d:
   p=Path(d);receipt=p/'receipt.json'
   receipt.write_text(json.dumps({'project':d,'command':[sys.executable,'-c','from pathlib import Path; Path("result.txt").write_text("measurement")'],'expectedArtifacts':['result.txt']}))
   self.assertEqual(m.execute(receipt),0);data=json.loads(receipt.read_text());self.assertEqual(data['state'],'succeeded');self.assertEqual(data['artifacts'][0]['sha256'],m.digest(p/'result.txt'));self.assertGreaterEqual(data['finished'],data['started'])
 def test_failed_experiment_is_preserved(self):
  with tempfile.TemporaryDirectory() as d:
   p=Path(d)/'receipt.json';p.write_text(json.dumps({'project':d,'command':[sys.executable,'-c','raise SystemExit(3)'],'expectedArtifacts':['missing.csv']}))
   self.assertEqual(m.execute(p),3);data=json.loads(p.read_text());self.assertEqual(data['exitCode'],3);self.assertEqual(data['state'],'failed');self.assertTrue(data['artifactErrors'])
 def test_artifact_escape_and_symlink_rejected(self):
  with tempfile.TemporaryDirectory() as d:
   p=Path(d);(p/'project').mkdir();(p/'private').write_text('secret');(p/'project/link').symlink_to(p/'private')
   for name in ('../private','link'):
    with self.assertRaises(ValueError):m.artifact(p/'project',name)

 def test_changed_queued_input_is_not_executed(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d);source=root/'input';source.write_text('original');expected=m.digest(source);source.write_text('changed')
   receipt=root/'receipt.json';receipt.write_text(json.dumps({'project':d,'command':[sys.executable,'-c','from pathlib import Path;Path("ran").touch()'],'inputs':[{'path':str(source),'sha256':expected}]}))
   self.assertNotEqual(m.execute(receipt),0);self.assertFalse((root/'ran').exists());self.assertEqual(json.loads(receipt.read_text())['state'],'failed')

 def test_full_queue_rejected_without_starting_another_worker(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d)
   for i in range(16):(root/(str(i)+'.json')).write_text(json.dumps({'state':'queued'}))
   with self.assertRaises(ValueError):
    with m.submission(root):self.fail('admission must reject a full queue')
   (root/'0.json').write_text(json.dumps({'state':'succeeded'}))
   with m.submission(root):pass

 def test_queued_inputs_cannot_escape_checkout_through_symlink(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d);project=root/'project';project.mkdir();(root/'private').write_text('not an input');(project/'link').symlink_to(root/'private')
   with self.assertRaises(ValueError):m.checked_input(project,'link')
   (project/'input').write_text('measurement');row=m.checked_input(project,'input')
   self.assertEqual(row['path'],str(project/'input'));self.assertEqual(row['sha256'],m.digest(project/'input'))

 def test_brief_only_projects_completed_receipt(self):
  with tempfile.TemporaryDirectory() as d:
   root=Path(d); jobs=root/'.local/state/sensei-den/jobs'; jobs.mkdir(parents=True)
   row={'id':'probe','project':'/some/private/path/fixture','commit':'deadbeef','state':'failed',
        'exitCode':3,'firstFailure':'error: expected a measurement','command':['private argument'],
        'finished':1,'artifacts':[{'path':'sample.csv','sha256':'example'}]}
   receipt=jobs/'probe.json';receipt.write_text(json.dumps(row))
   call=[sys.executable,str(ROOT/'home/.local/bin/sensei-den'),'job','brief','--id','probe']
   env=dict(os.environ,HOME=d)
   result=subprocess.run(call,env=env,capture_output=True,text=True,check=True)
   brief=json.loads(result.stdout)
   self.assertEqual((brief['state'],brief['revision'],brief['failure']),('failed','deadbeef',row['firstFailure']))
   self.assertEqual(brief['artifacts'],row['artifacts'])
   self.assertNotIn('private',result.stdout)
   self.assertEqual(json.loads(receipt.read_text()),row)
   receipt.write_text(json.dumps({**row,'state':'running'}))
   result=subprocess.run(call,env=env,capture_output=True,text=True)
   self.assertNotEqual(result.returncode,0)
   self.assertIn('not complete',json.loads(result.stdout)['error'])
