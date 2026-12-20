import json,sys,tempfile,unittest
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'home/.local/share/sensei'))
import spotify_lyrics as l
import spotify_video as v
TRACK={'title':'A Song','artist':'An Artist','duration':180000}
class Lyrics(unittest.TestCase):
 def setUp(self):
  self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup)
  self.p1=patch.object(l,'CACHE',Path(self.temp.name)/'cache');self.p2=patch.object(l,'LOCAL',Path(self.temp.name)/'local');self.p1.start();self.p2.start();self.addCleanup(self.p1.stop);self.addCleanup(self.p2.stop)
 def test_parser_multiple_stamps_unicode_offset(self):
  d=l.parse({'syncedLyrics':'[offset:-100]\n[00:01.25][00:02.50]বাংলা'})
  self.assertEqual([x['time'] for x in d['lines']],[1150,2400]);self.assertEqual(d['lines'][0]['text'],'বাংলা')
 def test_exact_lyrics_cached_without_repeat_request(self):
  with patch.object(l,'fetch',return_value={'syncedLyrics':'[00:01]Words'}) as f:
   self.assertTrue(l.lookup(TRACK)['synced']);l.lookup(TRACK);self.assertEqual(f.call_count,1)
 def test_plain_exact_match_does_not_hide_a_timed_search_match(self):
  timed={'trackName':'A Song','artistName':'An Artist','duration':180,'syncedLyrics':'[00:01]Timed'}
  with patch.object(l,'fetch',side_effect=[{'plainLyrics':'Plain'},[timed]]) as fetch:
   result=l.lookup(dict(TRACK,album='The Album'))
   self.assertTrue(result['synced'])
   self.assertIn('album_name=The+Album',fetch.call_args_list[0].args[0])
 def test_search_keeps_the_recording_version(self):
  items=[{'trackName':'A Song (Live)','artistName':'An Artist','duration':180,'syncedLyrics':'[00:01]Live'},
         {'trackName':'A Song','artistName':'An Artist feat. Guest','duration':180,'syncedLyrics':'[00:01]Studio'}]
  self.assertEqual(l.choose(items,'A Song','An Artist',180),items[1])
  self.assertIsNone(l.choose(items,'A Song (Acoustic)','An Artist',180))
 def test_better_lyrics_fallback_uses_real_ttml_timestamps(self):
  ttml='<tt xmlns="http://www.w3.org/ns/ttml"><body><div><p begin="00:02.125" end="00:05.0"><span>First </span><span>line [live]</span></p></div></body></tt>'
  with patch.object(l,'fetch',side_effect=[None,[],{'ttml':ttml}]):
   result=l.lookup(TRACK)
  self.assertEqual(result['provider'],'Better Lyrics')
  self.assertEqual(result['lines'],[{'time':2125,'text':'First line [live]','end':5000}])
 def test_kugou_fallback_rejects_timestamps_past_the_recording(self):
  with patch.object(l,'fetch',side_effect=[None,{'provider':'kugou','lyrics':'[03:20.00]Wrong recording'}]):
   self.assertIsNone(l.better_lyrics('A Song','An Artist','Album',180))
  with patch.object(l,'fetch',side_effect=[None,{'provider':'kugou','lyrics':'[00:13.00]Valid'}]):
   self.assertEqual(l.better_lyrics('A Song','An Artist','Album',180)['provider'],'Kugou via Better Lyrics')
 def test_search_rejects_wrong_recording(self):
  items=[{'trackName':'A Song','artistName':'An Artist','duration':360,'syncedLyrics':'wrong'},{'trackName':'A Song','artistName':'Other Person','duration':180,'plainLyrics':'wrong'}]
  self.assertIsNone(l.choose(items,'A Song','An Artist',180))
 def test_plain_provider_fallback_never_invents_timing(self):
  with patch.object(l,'fetch',side_effect=[None,[],{'lyrics':'Plain words'}]),patch.object(l,'better_lyrics',return_value=None):
   d=l.lookup(TRACK);self.assertFalse(d['synced']);self.assertEqual(d['plain'],'Plain words');self.assertEqual(d['provider'],'lyrics.ovh')
 def test_malformed_fallback_is_a_safe_miss(self):
  with patch.object(l,'fetch',side_effect=[None,[],['invalid response']]),patch.object(l,'better_lyrics',return_value=None),patch.object(l,'musixmatch',return_value=None):
   d=l.lookup(TRACK);self.assertFalse(d['synced']);self.assertEqual(d['plain'],'')
 def test_provider_outage_keeps_positive_cache(self):
  l.atomic(l.CACHE/(l.identity(TRACK)+'.json'),{'lines':[],'plain':'Saved','synced':False})
  with patch.object(l,'fetch',side_effect=OSError('offline')):
   d=l.lookup(TRACK,True);self.assertEqual(d['plain'],'Saved');self.assertIn('Saved',d['notice'])
 def test_local_override_and_persistent_offset(self):
  l.LOCAL.mkdir();(l.LOCAL/'An Artist - A Song.lrc').write_text('[00:02]Local')
  l.save_offset(TRACK,-250)
  with patch.object(l,'fetch') as f:
   d=l.lookup(TRACK);self.assertEqual(d['provider'],'Local');self.assertEqual(d['offset'],-250);f.assert_not_called()
 def test_instrumental_is_valid_not_an_error(self):
  with patch.object(l,'fetch',return_value={'instrumental':True}):self.assertTrue(l.lookup(TRACK)['instrumental'])
 def test_incorrect_instrumental_flag_can_be_corrected(self):
  l.atomic(l.CACHE/(l.identity(TRACK)+'.json'),l.parse({'instrumental':True}))
  timed={'trackName':'A Song','artistName':'An Artist','duration':180,'syncedLyrics':'[00:01]Words'}
  with patch.object(l,'fetch',side_effect=[{'instrumental':True},[timed]]):
   result=l.lookup(TRACK)
  self.assertTrue(result['synced']);self.assertFalse(result['instrumental'])
 def test_musixmatch_authorized_plain_and_copyright(self):
  response={'message':{'header':{'status_code':200},'body':{'lyrics':{'lyrics_body':'Licensed sample','lyrics_copyright':'Copyright owner'}}}}
  with patch.dict(l.os.environ,{'MUSIXMATCH_API_KEY':'test-only'}),patch.object(l,'fetch',return_value=response):
   result=l.musixmatch(TRACK);self.assertEqual(result['provider'],'Musixmatch');self.assertFalse(result['synced']);self.assertEqual(result['notice'],'Copyright owner')
 def test_musixmatch_authorized_timing_requires_a_duration_match(self):
  response={'message':{'header':{'status_code':200},'body':{'subtitle':{'subtitle_body':'[00:18.50]Licensed sample','subtitle_copyright':'Copyright owner'}}}}
  with patch.dict(l.os.environ,{'MUSIXMATCH_API_KEY':'test-only'}),patch.object(l,'fetch',return_value=response) as fetch:
   result=l.musixmatch(TRACK,timed=True)
   self.assertEqual(result['lines'][0]['time'],18500);self.assertEqual(result['notice'],'Copyright owner')
   self.assertIn('matcher.subtitle.get',fetch.call_args.args[0]);self.assertIn('f_subtitle_length=180',fetch.call_args.args[0])
 def test_musixmatch_restricted_is_not_displayed(self):
  response={'message':{'header':{'status_code':200},'body':{'lyrics':{'restricted':1,'lyrics_body':'Restricted'}}}}
  with patch.dict(l.os.environ,{'MUSIXMATCH_API_KEY':'test-only'}),patch.object(l,'fetch',return_value=response):self.assertIsNone(l.musixmatch(TRACK))
 def test_musixmatch_failure_never_exposes_key(self):
  with patch.dict(l.os.environ,{'MUSIXMATCH_API_KEY':'test-only'}),patch.object(l,'fetch',return_value={'message':{'header':{'status_code':401}}}):
   with self.assertRaisesRegex(ValueError,'requires authorization') as e:l.musixmatch(TRACK)
   self.assertNotIn('test-only',str(e.exception))
 def test_versions_have_separate_timing_cache(self):
  self.assertNotEqual(l.identity(TRACK),l.identity(dict(TRACK,duration=300000)))
class Videos(unittest.TestCase):
 def test_untrusted_video_identity_cannot_launch(self):
  with patch.object(v.subprocess,'Popen') as p:
   with self.assertRaises(ValueError):v.launch('../shell')
   p.assert_not_called()
 def test_failed_stream_does_not_open_broken_player(self):
  with patch.object(v.shutil,'which',return_value='/bin/mpv'),patch.object(v.subprocess,'run',side_effect=OSError('offline')),patch.object(v.subprocess,'Popen') as p:
   self.assertFalse(v.launch('a'*11)['ok']);p.assert_not_called()
 def test_video_discovery_failure_is_nonfatal(self):
  with tempfile.TemporaryDirectory() as d,patch.object(v,'CACHE',Path(d)),patch.object(v.shutil,'which',return_value='/bin/yt-dlp'),patch.object(v.subprocess,'run',side_effect=OSError('offline')):
   result=v.candidates(TRACK);self.assertEqual(result['rows'],[]);self.assertIn('unavailable',result['warning'])
 def test_resolver_rejects_non_video_host(self):
  from subprocess import CompletedProcess
  with patch.object(v.subprocess,'run',return_value=CompletedProcess([],0,json.dumps({'url':'https://attacker.invalid/video'}),'')):
   self.assertFalse(v.resolve('a'*11)['ok'])
 def test_resolver_accepts_only_validated_video_stream(self):
  from subprocess import CompletedProcess
  with patch.object(v.subprocess,'run',return_value=CompletedProcess([],0,json.dumps({'url':'https://test.googlevideo.com/video'}),'')):
   self.assertTrue(v.resolve('a'*11)['ok'])
if __name__=='__main__':unittest.main()
