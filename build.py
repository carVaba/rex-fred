import os, plistlib, re, sys, uuid

VERSION = '1.3.0'

# Usage: python3 build.py [path/to/info.plist]. Rewrites the objects, connections and scripts of the plist in place.
# The scripts live in src/: filters/ for Script Filters, actions/ for Run Script actions, shared/ for the parts
# they share. "{{name}}" in a file is replaced with the file of that name, and "{{subtitle}}"-style words with values.
ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, 'src')
path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'workflow', 'info.plist')
d = plistlib.load(open(path, 'rb'))

FILES = {f: os.path.join(dirpath, f) for dirpath, _, names in os.walk(SRC) for f in names}


def read(name, **values):
    text = open(FILES[name]).read()
    return re.sub(r'\{\{([\w.-]+)\}\}', lambda m: values[m[1]] if m[1] in values else read(m[1], **values), text)


PATH = read('path.zsh')
COMMON = PATH + read('common.zsh')
RUN_COMMON = COMMON + read('run-common.zsh')


def host_step(subtitle, query):
    return read('host-step.zsh', subtitle=subtitle, query=query)


SESSIONS = COMMON + read('sessions.zsh')
NAME = PATH + read('name.zsh')
RENAME_INPUT = PATH + read('rename-input.zsh')
COMMAND_INPUT = PATH + read('command-input.zsh')
CONFIRM_KILL = PATH + read('confirm-close.zsh')
OPEN = RUN_COMMON + read('open.zsh')
CREATE = RUN_COMMON + read('create.zsh')
RENAME = RUN_COMMON + read('rename.zsh')
RUN_COMMAND = RUN_COMMON + read('run-command.zsh')
KILL = RUN_COMMON + read('close.zsh')


_uid_count = 0


def uid():
    # Same IDs on every build, so a rebuild changes only what the code changed.
    global _uid_count
    _uid_count += 1
    return str(uuid.uuid5(uuid.NAMESPACE_URL, f'rex-fred/{_uid_count}')).upper()


objects, connections, uidata = [], {}, {}
CMD, ALT, CTRL = 1048576, 524288, 262144


def add(obj_type, config, x, y, version=1):
    u = uid()
    objects.append({'type': f'alfred.workflow.{obj_type}', 'uid': u, 'version': version, 'config': config})
    uidata[u] = {'xpos': float(x), 'ypos': float(y)}
    return u


def link(src, dst, output=None, modifiers=0):
    c = {'destinationuid': dst, 'modifiers': modifiers, 'modifiersubtext': '', 'vitoclose': False}
    if output:
        c['sourceoutputuid'] = output
    connections.setdefault(src, []).append(c)


def script_filter(title, subtext, running, script, filters, keyword=''):
    return {'keyword': keyword, 'withspace': True, 'argumenttype': 1, 'argumenttrimmode': 0,
            'argumenttreatemptyqueryasnil': True, 'type': 11, 'script': script, 'scriptfile': '',
            'scriptargtype': 1, 'escaping': 102, 'title': title, 'subtext': subtext,
            'runningsubtext': running, 'queuemode': 1, 'queuedelaymode': 0, 'queuedelaycustom': 3,
            'queuedelayimmediatelyinitially': True, 'alfredfiltersresults': filters,
            'alfredfiltersresultsmatchmode': 2, 'skipuniversalaction': True}


def run_script(script):
    return {'type': 11, 'script': script, 'scriptfile': '', 'scriptargtype': 1, 'escaping': 102, 'concurrently': False}


LIST_ENTRY = PATH + host_step('Sessions on', '${1:-}') + SESSIONS
NEW_ENTRY = PATH + host_step('New session on', '') + NAME


def step_is(value, x, y):
    out = uid()
    u = add('utility.conditional', {'hideelse': False, 'elselabel': 'host chosen', 'conditions': [
        {'uid': out, 'inputstring': '{var:step}', 'matchstring': value, 'matchmode': 0,
         'matchcasesensitive': False, 'outputlabel': value}]}, x, y)
    return u, out


kw_list = add('input.scriptfilter', script_filter('Open Rex Session', 'Sessions on your hosts', 'Collecting sessions…',
                                                  LIST_ENTRY, False, '{var:list_keyword}'), 40, 150, 3)
list_step, list_step_session = step_is('session', 240, 180)
sessions = add('input.scriptfilter', script_filter('Choose a Session', 'Sessions on the host', 'Collecting sessions…', SESSIONS, False), 420, 300, 3)
open_run = add('action.script', run_script(OPEN), 640, 60, 2)
rename_in = add('input.scriptfilter', script_filter('Rename the Session', 'Type the new name', 'Loading…', RENAME_INPUT, False), 640, 180, 3)
rename_run = add('action.script', run_script(RENAME), 840, 180, 2)
command_in = add('input.scriptfilter', script_filter('Run a Command', 'Runs in a new tab', 'Loading…', COMMAND_INPUT, False), 640, 300, 3)
command_run = add('action.script', run_script(RUN_COMMAND), 840, 300, 2)
confirm = add('input.scriptfilter', script_filter('Close This Session?', 'Stops every program in it', 'Loading…', CONFIRM_KILL, False), 640, 420, 3)
kill_run = add('action.script', run_script(KILL), 840, 420, 2)

kw_new = add('input.scriptfilter', script_filter('New Rex Session', 'Create a session and open it', 'Loading…',
                                                 NEW_ENTRY, False, '{var:new_keyword}'), 40, 580, 3)
new_step, new_step_name = step_is('name', 240, 610)
name = add('input.scriptfilter', script_filter('Name the Session', 'Name of the new session', 'Loading…', NAME, False), 420, 700, 3)
create_run = add('action.script', run_script(CREATE), 640, 580, 2)

for src in (kw_list, sessions):
    link(src, rename_in, modifiers=CMD)
    link(src, command_in, modifiers=ALT)
    link(src, confirm, modifiers=CTRL)
link(kw_list, list_step)
link(list_step, open_run, list_step_session)
link(list_step, sessions)
link(sessions, open_run)
link(rename_in, rename_run)
link(command_in, command_run)
link(confirm, kill_run)

link(kw_new, new_step)
link(kw_new, create_run, modifiers=CMD)
link(new_step, create_run, new_step_name)
link(new_step, name)
link(name, create_run)
link(name, create_run, modifiers=CMD)

d['objects'] = objects
d['connections'] = connections
d['uidata'] = uidata
d['userconfigurationconfig'] = [
    {'type': 'textfield', 'variable': var, 'label': label, 'description': desc,
     'config': {'default': default, 'placeholder': '', 'required': False, 'trim': True}}
    for var, label, default, desc in [
        ('list_keyword', 'Open Session Keyword', 'rxl', 'Choose a host, then open a session'),
        ('new_keyword', 'New Session Keyword', 'rxn', 'Choose a host, then name a new session')]]
d['version'] = VERSION
d['webaddress'] = 'https://github.com/carVaba/rex-fred'
d['description'] = 'Open and manage Rex terminal sessions'
d['readme'] = read('readme.md')
plistlib.dump(d, open(path, 'wb'))
print(f'{len(objects)} objects, {sum(len(v) for v in connections.values())} connections')
