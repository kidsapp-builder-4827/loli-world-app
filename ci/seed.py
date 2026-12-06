import json, sys
from xml.sax.saxutils import escape
child = {
  'id': 'cSEED', 'name': 'سلمى', 'gender': 'f', 'birth': '2021-03-01T00:00:00.000',
  'interests': {'animals': 5}, 'subjects': ['math', 'arabic', 'science'], 'points': 321, 'badges': ['story3'],
  'level': {'math': 3}, 'recent': {}, 'usage': {}, 'bonus': {}, 'chatCount': {}, 'gameLevel': {},
  'pools': {'math:1': [3, 4, 5]}, 'retry': {'math:1': [2]}, 'seenH': {}, 'retryH': {}, 'chatLog': [],
  'storiesRead': ['n01'], 'played': {}, 'totalAns': {'math': 10}, 'totalOk': {'math': 8}, 'pointsByDay': {},
  'quizDone': True, 'streak': 2, 'stickers': [],
}
state = {'v': 3, 'bankEpoch': 22, 'email': None, 'passHash': None, 'pinHash': None, 'consent': True,
         'religion': False, 'loggedIn': True, 'children': [child], 'support': [], 'hidden': [], 'voiceAns': False}
val = escape(json.dumps(state, ensure_ascii=False, separators=(',', ':')), {'"': '&quot;'})
sys.stdout.write("<?xml version='1.0' encoding='utf-8' standalone='yes' ?>\n<map>\n    <string name=\"flutter.state\">%s</string>\n</map>\n" % val)
