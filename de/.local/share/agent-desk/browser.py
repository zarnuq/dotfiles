"""agent-desk browser: work web pages in a Firefox on the agent desktop, through
Marionette (DOM level: no OCR, no pixel coordinates).

The window is an ordinary GUI Firefox on the private desktop, so the user can
watch it (View) or take it over (Take control) at any time. Every command opens
a Marionette session and closes it again; nothing stays attached between calls.

Adapted from ~/notes/certs/bin/web (the Marionette client, shadow-DOM walking,
tabs and frames, settling SPAs) and from Omarchy's `agent browser` (stable
control numbers, a report of what changed after every action, fields read back
after filling, guards for secrets and destructive buttons).

Exit status: 0 done, 1 failed, 2 bad arguments, 3 not found / stale / ambiguous,
4 refused by a guard (secret field, paste, destructive control without
--confirmed).
"""
import base64
import json
import os
import re
import socket
import struct
import sys
import time
from pathlib import Path

ELEM = 'element-6066-11e4-a52e-4f735466cecf'
DEFAULT_PORT = 2899  # certs workers use 2828+N on the same desktop
STATE_HOME = Path(os.environ.get('XDG_STATE_HOME', str(Path.home() / '.local/state'))) / 'agent-desk'
DEFAULT_PROFILE = STATE_HOME / 'firefox'
DOWNLOADS = Path.home() / 'Downloads' / 'agent-desk'
# Names and autocomplete tokens of fields that take secrets. Checked in the page too.
SECRET_RE = (r'(^|[^a-z0-9])(pass(word|code|phrase)?|pwd|pin|otp|one ?time|2fa|totp|cvv|cvc|csc|card ?(number|no)|'
             r'cc ?(num|csc|exp)|ssn|security ?code)([^a-z0-9]|$)')  # on words: camelCase and _-. split first
# A press on one of these needs --confirmed: it can lose data or spend money.
DESTRUCTIVE_RE = re.compile(r'\b(delete|remove|erase|purge|destroy|wipe|discard|permanently|empty trash|'
                            r'close account|deactivate|unsubscribe|cancel (subscription|plan|order)|'
                            r'pay|purchase|buy|place order|checkout|confirm order|transfer|send money)\b', re.I)
KEYS = {'enter': '\ue007', 'return': '\ue006', 'tab': '\ue004', 'escape': '\ue00c', 'esc': '\ue00c',
        'backspace': '\ue003', 'delete': '\ue017', 'insert': '\ue016', 'space': ' ',
        'up': '\ue013', 'down': '\ue015', 'left': '\ue012', 'right': '\ue014',
        'pageup': '\ue00e', 'pagedown': '\ue00f', 'home': '\ue011', 'end': '\ue010',
        'ctrl': '\ue009', 'control': '\ue009', 'shift': '\ue008', 'alt': '\ue00a',
        'meta': '\ue03d', 'super': '\ue03d',
        **{f'f{i}': chr(0xe030 + i) for i in range(1, 13)}}
CTRL, META, SHIFT, INSERT, END = KEYS['ctrl'], KEYS['meta'], KEYS['shift'], KEYS['insert'], KEYS['end']
# ElementSendKeys reads these as key codes: Ctrl+V or Enter hidden inside "text".
PRIVATE_USE = re.compile('[\ue000-\uf8ff]')


class Usage(Exception):
    code = 2


class Stale(Exception):
    code = 3


class Refused(Exception):
    code = 4


class Marionette:
    """The Marionette wire protocol: length-prefixed JSON over TCP."""

    def __init__(self, port):
        self.sock = socket.create_connection(('127.0.0.1', port), timeout=60)
        self.buf = b''
        self.msg_id = 0
        self._read()  # handshake

    def _read(self):
        while b':' not in self.buf:
            self.buf += self._recv()
        size, rest = self.buf.split(b':', 1)
        size = int(size)
        while len(rest) < size:
            rest += self._recv()
        self.buf = rest[size:]
        return json.loads(rest[:size])

    def _recv(self):
        chunk = self.sock.recv(65536)
        if not chunk:
            raise RuntimeError('Marionette closed the connection')
        return chunk

    def cmd(self, name, params=None):
        self.msg_id += 1
        data = json.dumps([0, self.msg_id, name, params or {}]).encode()
        self.sock.sendall(str(len(data)).encode() + b':' + data)
        while True:
            reply = self._read()
            if reply[0] == 1 and reply[1] == self.msg_id:
                break
        if reply[2]:
            err = reply[2]
            raise RuntimeError(f"{err.get('error')}: {err.get('message', '')[:300]}")
        result = reply[3]
        return result.get('value', result) if isinstance(result, dict) else result

    def js(self, script, *args):
        return self.cmd('WebDriver:ExecuteScript', {'script': script, 'args': list(args)})

    def close(self):
        try:
            self.cmd('WebDriver:DeleteSession')
        except (OSError, RuntimeError):
            pass
        self.sock.close()


# Pages built from web components keep their content in open shadow roots,
# which querySelectorAll and innerText don't see (netacad).
DEEP = r"""
const deepAll = (sel) => {
  const out = [];
  const visit = (root) => {
    for (const e of root.querySelectorAll('*')) {
      if (e.matches(sel)) out.push(e);
      if (e.shadowRoot) visit(e.shadowRoot);
    }
  };
  visit(document);
  return out;
};
const byRef = (n) => deepAll(`[data-agent-ref="${n}"]`)[0] || null;
"""

# Accessible-ish role and name, secret fields, the focused element. One copy,
# shared by the listing and by the type/key guards.
NAMES = r"""
const SECRET_SRC = %s;
""" % json.dumps(SECRET_RE) + r"""
const squeeze = (s) => (s || '').replace(/\s+/g, ' ').trim();
const roleOf = (e) => {
  const r = (e.getAttribute('role') || '').split(' ')[0];
  if (r) return {checkbox: 'check box', radio: 'radio button', menuitem: 'menu item', combobox: 'combo box',
                 textbox: 'entry', searchbox: 'entry', spinbutton: 'spin button', option: 'list item',
                 tab: 'page tab'}[r] || r;
  const t = e.tagName;
  if (t === 'A') return 'link';
  if (t === 'BUTTON' || t === 'SUMMARY') return 'button';
  if (t === 'SELECT') return e.multiple ? 'list box' : 'combo box';
  if (t === 'TEXTAREA' || e.isContentEditable) return 'entry';
  if (t === 'INPUT') return {checkbox: 'check box', radio: 'radio button', range: 'slider', number: 'spin button',
    submit: 'button', button: 'button', reset: 'button', image: 'button', file: 'file chooser',
    password: 'password text'}[e.type] || 'entry';
  return 'clickable';
};
const nameOf = (e) => {
  const by = e.getAttribute('aria-labelledby');
  if (by) { const t = squeeze(by.split(/\s+/).map(id => (document.getElementById(id) || {}).innerText || '').join(' ')); if (t) return t; }
  const aria = squeeze(e.getAttribute('aria-label')); if (aria) return aria;
  if (e.labels && e.labels.length) { const t = squeeze([...e.labels].map(l => l.innerText).join(' ')); if (t) return t; }
  if (e.tagName === 'INPUT' && /^(submit|button|reset)$/.test(e.type)) return squeeze(e.value);
  if (!/^(INPUT|SELECT|TEXTAREA)$/.test(e.tagName) && !e.isContentEditable) { const t = squeeze(e.innerText); if (t) return t; }
  const img = e.querySelector && e.querySelector('img[alt]'); if (img && squeeze(img.alt)) return squeeze(img.alt);
  return squeeze(e.title || e.placeholder || e.getAttribute('name') || '');
};
const secretRe = new RegExp(SECRET_SRC, 'i');
const words = (t) => (t || '').replace(/([a-z])([A-Z])/g, '$1 $2').replace(/[_.\-]/g, ' ');
// Fields only: a link named "Forgot password?" is not a secret field.
const isSecret = (e) => (/^(INPUT|TEXTAREA)$/.test(e.tagName) || e.isContentEditable) && (e.type === 'password'
  || /cc-|password|one-time-code/.test(e.getAttribute('autocomplete') || '')
  || secretRe.test(words([e.getAttribute('name'), e.id, e.getAttribute('aria-label'), e.placeholder, nameOf(e)].join(' '))));
const focused = () => { let a = document.activeElement;
  while (a && a.shadowRoot && a.shadowRoot.activeElement) a = a.shadowRoot.activeElement;
  return a && a !== document.body && a !== document.documentElement ? a : null; };
"""

# Every visible control in the current frame, numbered. A control keeps its
# number while it stays in the DOM; a new one takes the next number from a
# counter that only grows (kept by the caller across pages), so a number never
# comes to mean a different control.
SNAPSHOT_JS = DEEP + NAMES + r"""
// Numbers already on the page win over the saved counter (a command killed after
// stamping never saved it), and a stamp a page cloned onto a copy is dropped, so
// two elements never share a number.
const stamped = deepAll('[data-agent-ref]');
let next = Math.max(arguments[0], 1 + stamped.reduce((m, e) => Math.max(m, +e.getAttribute('data-agent-ref') || 0), 0));
const seen = new Set();
for (const e of stamped) { const n = e.getAttribute('data-agent-ref'); if (seen.has(n)) e.removeAttribute('data-agent-ref'); else seen.add(n); }
const SEL = 'a[href],button,input:not([type=hidden]),select,textarea,summary,[contenteditable=""],[contenteditable=true],'
  + '[role=button],[role=link],[role=checkbox],[role=radio],[role=switch],[role=tab],[role=menuitem],'
  + '[role=menuitemcheckbox],[role=menuitemradio],[role=option],[role=combobox],[role=textbox],'
  + '[role=searchbox],[role=slider],[role=spinbutton],[onclick]';
const out = [];
for (const e of deepAll(SEL)) {
  const r = e.getBoundingClientRect();
  if (r.width < 2 || r.height < 2) continue;
  const st = getComputedStyle(e);
  if (st.visibility === 'hidden' || st.display === 'none' || e.closest('[aria-hidden=true]')) continue;
  let n = e.getAttribute('data-agent-ref');
  if (n === null) { n = String(next++); e.setAttribute('data-agent-ref', n); }
  const role = roleOf(e);
  const secret = isSecret(e);
  let value = '';
  if (e.tagName === 'SELECT') value = squeeze([...e.selectedOptions].map(o => o.text).join(', '));
  else if (e.tagName === 'TEXTAREA' || (e.tagName === 'INPUT' && /entry|spin|slider|password/.test(role))) value = e.value;
  else if (e.isContentEditable) value = squeeze(e.innerText);
  if (secret && value) value = '••••';
  const states = [];
  if (e.checked || e.getAttribute('aria-checked') === 'true') states.push('checked');
  if (e.disabled || e.getAttribute('aria-disabled') === 'true') states.push('disabled');
  if (e.getAttribute('aria-expanded') === 'true') states.push('expanded');
  if (e.getAttribute('aria-selected') === 'true' || e.getAttribute('aria-pressed') === 'true') states.push('selected');
  if (e.readOnly) states.push('read-only');
  if (secret) states.push('secret');
  const row = e.parentElement && e.parentElement.closest('tr,[role=row],li,[role=listitem],article,fieldset');
  out.push({n: +n, role, name: nameOf(e).slice(0, 100), value: String(value).slice(0, 80), states,
            view: r.bottom < 0 ? 'above' : r.top > innerHeight ? 'below' : 'in',
            row: row ? squeeze(row.innerText).split(' ').slice(0, 6).join(' ').slice(0, 40) : ''});
  if (out.length >= 600) break;
}
return {items: out, next};
"""

TEXT_JS = r"""
let t = document.body ? document.body.innerText : '';
if (t.trim().length < 200 && [...document.querySelectorAll('*')].some(e => e.shadowRoot)) {
  const txt = (n) => {
    if (n.nodeType === 3) return n.data;
    if (n.nodeType !== 1 && n.nodeType !== 11) return '';
    if (n.nodeType === 1) {
      if (/^(SCRIPT|STYLE|TEMPLATE|NOSCRIPT)$/.test(n.tagName)) return '';
      const st = getComputedStyle(n);
      if (st.display === 'none' || st.visibility === 'hidden') return '';
      if (n.tagName === 'SLOT') return n.assignedNodes().map(txt).join('');
      const inner = n.shadowRoot ? txt(n.shadowRoot) : [...n.childNodes].map(txt).join('');
      return /^(inline|contents)/.test(st.display) ? inner : '\n' + inner + '\n';
    }
    return [...n.childNodes].map(txt).join('');
  };
  t = txt(document.body);
}
return t.replace(/[ \t]+/g, ' ').replace(/\n\s*\n+/g, '\n').trim();
"""

READ_VALUE_JS = DEEP + r"""
const e = byRef(arguments[0]);
if (!e) return null;
if (e.tagName === 'SELECT') return [...e.selectedOptions].map(o => o.text.trim()).join(', ');
if (e.isContentEditable) return e.innerText.replace(/\s+/g, ' ').trim();
return e.value;
"""

CHOOSE_JS = DEEP + r"""
const e = byRef(arguments[0]); const want = arguments[1].toLowerCase().trim();
const opts = [...e.options];
let hit = opts.filter(o => o.text.trim().toLowerCase() === want);
if (!hit.length) hit = opts.filter(o => o.text.toLowerCase().includes(want) || o.value.toLowerCase() === want);
if (hit.length !== 1) return {error: hit.length ? 'several options match' : 'no option matches',
                              options: (hit.length ? hit : opts).map(o => o.text.trim()).slice(0, 20)};
e.value = hit[0].value;
e.dispatchEvent(new Event('input', {bubbles: true}));
e.dispatchEvent(new Event('change', {bubbles: true}));
return {chose: hit[0].text.trim()};
"""


def rt_path(runtime, name):
    return Path(runtime) / name


def load_json(path, default):
    try:
        return json.loads(Path(path).read_text())
    except (OSError, ValueError):
        return default


def save_json(path, value):
    tmp = Path(str(path) + '.tmp')
    tmp.write_text(json.dumps(value))
    tmp.chmod(0o600)
    tmp.replace(path)


def port_open(port):
    try:
        with socket.create_connection(('127.0.0.1', port), timeout=.5):
            return True
    except OSError:
        return False


def pid_alive(pid):
    try:
        os.kill(int(pid), 0)
        return True
    except (OSError, ValueError, TypeError):
        return False


class Browser:
    def __init__(self, runtime, request, ask, port=None):
        self.runtime, self.request, self.ask = Path(runtime), request, ask
        self.info_file = rt_path(runtime, 'browser.json')
        self.info = load_json(self.info_file, {})
        self.explicit = bool(port or os.environ.get('AGENT_DESK_BROWSER_PORT'))
        self.port = int(port or os.environ.get('AGENT_DESK_BROWSER_PORT') or self.info.get('port') or DEFAULT_PORT)
        self.state_file = rt_path(runtime, f'browser-state-{self.port}.json')
        self.state = load_json(self.state_file, {})
        self.state.setdefault('next', 1)
        self.m = None

    # ---- lifecycle -------------------------------------------------------
    def running(self):
        """The recorded Firefox is alive: its PID runs with our profile (PIDs get reused)."""
        pid = self.info.get('pid')
        try:
            cmdline = Path(f'/proc/{int(pid)}/cmdline').read_bytes().split(b'\0')
        except (OSError, ValueError, TypeError):
            return False
        return self.info.get('profile', '').encode() in cmdline

    def start(self, profile=None, binary=None, plain=False, url='about:blank'):
        wanted = Path(profile).expanduser().absolute() if profile else None
        if self.running() and wanted and str(wanted) != self.info.get('profile'):
            raise RuntimeError(f"running with profile {self.info['profile']}; `browser stop` first")
        if self.running() and bool(self.info.get('plain')) == plain:
            return f"running pid {self.info['pid']} port {self.info['port']}" + (' (plain)' if plain else '')
        if self.running():
            self.stop()
        if port_open(self.port):  # not ours (ours was stopped above): never drive another browser
            raise RuntimeError(f'port {self.port} is already taken (a certs worker?); pass --port N')
        profile = wanted or Path(self.info.get('profile') or DEFAULT_PROFILE)
        binary = binary or self.info.get('binary') or 'firefox'
        profile.mkdir(parents=True, exist_ok=True, mode=0o700)
        DOWNLOADS.mkdir(parents=True, exist_ok=True)
        prefs = {
            'browser.aboutwelcome.enabled': False, 'browser.startup.homepage_override.mstone': 'ignore',
            'browser.shell.checkDefaultBrowser': False, 'browser.sessionstore.resume_from_crash': False,
            'datareporting.policy.dataSubmissionPolicyBypassNotification': True,
            'toolkit.telemetry.reportingpolicy.firstRun': False, 'browser.tabs.warnOnClose': False,
            'signon.rememberSignons': False, 'zen.welcome-screen.seen': True,
            'marionette.port': self.port,
            'browser.download.folderList': 2, 'browser.download.dir': str(DOWNLOADS),
            'browser.download.useDownloadDir': True, 'browser.download.always_ask_before_handling_new_types': False,
        }
        (profile / 'user.js').write_text(''.join(f'user_pref({json.dumps(k)}, {json.dumps(v)});\n' for k, v in prefs.items()))
        args = ['env', 'MOZ_CRASHREPORTER_DISABLE=1', binary, '--no-remote'] + ([] if plain else ['--marionette']) \
            + ['--profile', str(profile), url]
        pid = self.request('run', args)['pid']
        self.info = dict(pid=pid, port=self.port, profile=str(profile), binary=binary, plain=plain)
        save_json(self.info_file, self.info)
        if not plain:
            deadline = time.monotonic() + 30
            while not port_open(self.port):
                if time.monotonic() > deadline or not pid_alive(pid):
                    raise RuntimeError(f'Marionette did not open port {self.port}; see app-{pid}.log')
                time.sleep(.3)
        return f'started pid {pid} port {self.port}' + (' (plain: no Marionette)' if plain else '')

    def stop(self):
        """Quit Firefox cleanly, so it writes cookies and session to the
        profile first (a killed Firefox lost a fresh sign-in): Marionette's Quit,
        or with no Marionette (signin) closing its windows. Kill only if it hangs."""
        pid = self.info.get('pid')
        if self.running():
            try:
                if port_open(self.port):
                    m = Marionette(self.port)
                    m.cmd('WebDriver:NewSession', {})
                    m.cmd('Marionette:Quit', {'flags': ['eAttemptQuit']})
            except (OSError, RuntimeError):
                pass
            app = Path(self.info.get('binary') or 'firefox').name.split('-')[0]
            deadline, closed = time.monotonic() + 15, set()
            while self.running() and time.monotonic() < deadline:
                if not port_open(self.port):  # its window may not be mapped yet: keep looking
                    for w in self.request('windows')['windows']:
                        if app in w['appId'].lower() and w['id'] not in closed:
                            self.request('close', [str(w['id'])])
                            closed.add(w['id'])
                time.sleep(.3)
            if self.running():
                self.request('kill', [str(pid)])
        self.info_file.unlink(missing_ok=True)
        self.info = {k: v for k, v in self.info.items() if k in ('profile', 'binary')}
        return 'stopped'

    # ---- session ---------------------------------------------------------
    def connect(self):
        if not self.explicit and not self.running():
            raise RuntimeError('no agent browser is running; run `agent-desk browser start`')
        if not port_open(self.port):
            if self.info.get('plain') and self.running():
                raise RuntimeError('the browser runs without Marionette (sign-in); `browser start` after it')
            raise RuntimeError(f'no browser on port {self.port}; run `agent-desk browser start`')
        self.m = Marionette(self.port)
        self.m.cmd('WebDriver:NewSession', {
            # Flat: Marionette ignores the W3C {capabilities: {alwaysMatch}} form.
            # 'ignore' leaves a page's alert open for `dialog`; the default
            # dismisses it at the next command, before anyone saw it.
            'pageLoadStrategy': 'eager', 'unhandledPromptBehavior': 'ignore'})
        # A session can be left in chrome scope, which fails every content command
        # with "privileged scope" (certs NOTES); always start in content.
        self.m.cmd('Marionette:SetContext', {'value': 'content'})
        self.handles = self.m.cmd('WebDriver:GetWindowHandles')
        handle = self.state.get('handle')
        if handle in self.handles:
            self.m.cmd('WebDriver:SwitchToWindow', {'handle': handle})
            if self.dialog() is not None:  # the URL is unreadable under an alert: stay on this tab
                return
        if handle not in self.handles or self.url() is None:
            url = self.url()
            if url is None:  # privileged tab selected: use the last content tab
                for h in reversed(self.handles):
                    self.m.cmd('WebDriver:SwitchToWindow', {'handle': h})
                    url = self.url()
                    if url is not None:
                        break
            self.state['handle'] = self.m.cmd('WebDriver:GetWindowHandle')
            if strip(url or '') != strip(self.state.get('url') or ''):
                self.state['frame'] = None
        for i in self.state.get('frame') or []:
            frames = self.m.js("return [...document.querySelectorAll('iframe')]")
            if i >= len(frames):  # the page changed under the saved frame path
                self.top()
                break
            self.m.cmd('WebDriver:SwitchToFrame', {'element': frames[i][ELEM]})

    def close(self):
        if self.m:
            try:
                self.state['url'] = self.m.cmd('WebDriver:GetCurrentURL')
            except (OSError, RuntimeError):
                pass
            self.m.close()
        save_json(self.state_file, self.state)

    def top(self):
        self.state['frame'] = None
        self.m.cmd('WebDriver:SwitchToFrame', {'id': None})

    def url(self):
        """None on privileged pages (about:newtab etc. refuse content commands)."""
        try:
            u = self.m.cmd('WebDriver:GetCurrentURL')
        except RuntimeError:
            return None
        return None if u.startswith('about:') and u != 'about:blank' else u

    def key(self):
        return f"{self.state.get('handle')}|{self.state.get('frame')}"

    # ---- page model ------------------------------------------------------
    def snapshot(self, rebase=True):
        """rebase=False keeps the role/name each number had when last listed,
        so a press on a number whose control changed keeps refusing until the
        agent lists the page again."""
        result = self.m.js(SNAPSHOT_JS, self.state['next'])
        self.state['next'] = result['next']
        items = {str(i['n']): i for i in result['items']}
        refs = self.state.setdefault('refs', {})
        old = refs.pop(self.key(), {})  # re-inserted last, so pruning keeps it
        fresh = {n: [i['role'], i['name']] for n, i in items.items()}
        refs[self.key()] = fresh if rebase else {n: old.get(n, fp) for n, fp in fresh.items()}
        for stale in list(refs)[:-8]:  # this tab/frame plus a few others
            del refs[stale]
        save_json(self.state_file, self.state)  # the counter must survive a killed command
        return items

    def settle(self, timeout=8):
        """Until the page stops changing: loaded, and the text and control count
        steady over two polls (SPAs render after readyState says complete)."""
        end, last, steady = time.monotonic() + timeout, None, 0
        while time.monotonic() < end:
            try:
                now = self.m.js('return [document.readyState, document.body ? document.body.innerText.length : 0,'
                                ' document.querySelectorAll("*").length]')
            except RuntimeError as error:
                if 'alert' in str(error).lower():
                    return
                now = None
            if now and now[0] == 'complete' and now == last:
                steady += 1
                if steady >= 2:
                    return
            else:
                steady = 0
            last = now
            time.sleep(.3)

    def dialog(self):
        try:
            return self.m.cmd('WebDriver:GetAlertText')
        except RuntimeError:
            return None

    def resolve(self, ref, role=None):
        items = self.snapshot(rebase=False)
        if ref.isdigit():
            item = items.get(ref)
            if item is None:
                raise Stale(f'control {ref} is gone or hidden; run `agent-desk browser controls` again')
            return item
        want = ref.casefold()
        pool = [i for i in items.values() if not role or i['role'] == role]
        hits = [i for i in pool if i['name'].casefold() == want] or \
               [i for i in pool if want in i['name'].casefold()]
        if len(hits) == 1:
            return hits[0]
        if not hits:
            raise Stale(f'no control named {ref!r}' + (f' with role {role}' if role else ''))
        raise Stale(f'{len(hits)} controls match {ref!r}; press one by number:\n' +
                    '\n'.join(fmt(dict(i, dup=True)) for i in hits[:12]))

    def element(self, n):
        found = self.m.js(DEEP + 'return byRef(arguments[0]);', str(n))
        if not found:
            raise Stale(f'control {n} is gone; run controls again')
        return found[ELEM]

    # ---- reports ---------------------------------------------------------
    def in_view(self, limit=40):
        items = [i for i in self.snapshot().values() if i['view'] == 'in']
        lines = [fmt(i) for i in items[:limit]]
        if len(items) > limit:
            lines.append(f'… {len(items) - limit} more in view (controls --limit N)')
        return '\n'.join(lines) or '(no controls in view; try `controls --all` or `read`)'

    def page_lines(self):
        try:
            return self.m.js(TEXT_JS)[:200000].split('\n')
        except RuntimeError:
            return []

    def changes(self, before, url_before, lines_before):
        """What the action did: the page it led to, or the controls that are
        new, changed and gone. This is the check that the action worked."""
        self.settle()
        text = self.dialog()
        if text is not None:
            return f'dialog: {text!r}  (answer: browser dialog accept|dismiss [--text T])'
        url = self.url() or ''
        if strip(url) != strip(url_before):
            self.top()
            title = self.m.cmd('WebDriver:GetTitle')
            return f'navigated → {url} | {title}\n' + self.in_view()
        after = self.snapshot()
        new = [after[n] for n in after if n not in before]
        gone = [before[n] for n in before if n not in after]
        changed = [after[n] for n in after if n in before and
                   (after[n]['value'], after[n]['states'], after[n]['name']) !=
                   (before[n]['value'], before[n]['states'], before[n]['name'])]
        out = []
        if new:
            out.append(f'new ({len(new)}):')
            out += ['  ' + fmt(i) for i in new[:25]] + ([f'  … {len(new) - 25} more'] if len(new) > 25 else [])
        if changed:
            out.append(f'changed ({len(changed)}):')
            out += ['  ' + fmt(i) for i in changed[:25]]
        if gone:
            out.append(f'gone ({len(gone)}): ' + ', '.join(f"{i['n']} {i['name'][:30]!r}" for i in gone[:10]) +
                       (' …' if len(gone) > 10 else ''))
        unchanged = len(after) - len(new) - len(changed)
        seen = set(lines_before)
        added = [l for l in self.page_lines() if l.strip() and l not in seen]
        if added:
            out.append(f'text added ({len(added)} lines): ' +
                       ' | '.join(l[:80] for l in added[:5]) + (' …' if len(added) > 5 else ''))
        out.append(f'unchanged: {unchanged} controls' if out else
                   f'no change in the page\'s {unchanged} controls or text (check with `shot`)')
        return '\n'.join(out)

    # ---- actions ---------------------------------------------------------
    def click(self, eid):
        self.m.js('arguments[0].scrollIntoView({block: "center"})', {ELEM: eid})
        try:
            self.m.cmd('WebDriver:ElementClick', {'id': eid})
        except RuntimeError as error:
            if 'intercepted' in str(error) or 'not interactable' in str(error):
                self.m.js('arguments[0].click()', {ELEM: eid})
            else:
                raise

    def press(self, ref, text=None, enter=False, role=None, confirmed=False):
        if text and PRIVATE_USE.search(text):
            raise Refused('text holds WebDriver key codes (U+E000-U+F8FF); send keys with `key`')
        item = self.resolve(ref, role)
        n = str(item['n'])
        known = self.state['refs'].get(self.key(), {}).get(n)
        if ref.isdigit() and known and known != [item['role'], item['name']]:
            raise Stale(f'control {n} changed since it was listed (now {item["role"]} {item["name"]!r}); '
                        'run controls again')
        if 'disabled' in item['states']:
            raise Stale(f'control {n} is disabled')
        if text is None and not confirmed and DESTRUCTIVE_RE.search(item['name']):
            raise Refused(f'{item["role"]} {item["name"]!r} can delete data or spend money. Tell the person what it '
                          'does and what would be lost; press again with --confirmed only after they confirm.')
        if text is not None and 'secret' in item['states'] and os.environ.get('AGENT_DESK_SECRET_FIELDS') != 'allow':
            raise Refused(f'{item["role"]} {item["name"]!r} takes a secret; never fill one. '
                          'Ask the person (`agent-desk ask`) to type it under Take control.')
        if enter and not confirmed:
            submits = self.m.js(DEEP + NAMES + r"""const e = byRef(arguments[0]);
              return e && e.form ? [...e.form.querySelectorAll('button,input[type=submit]')]
                .filter(b => b.type === 'submit').map(nameOf) : [];""", n)
            bad = [x for x in submits if DESTRUCTIVE_RE.search(x)]
            if bad:
                raise Refused(f'Enter submits a form whose button is {bad[0]!r}; tell the person what it does '
                              'and repeat with --confirmed only after they confirm.')
        before, url_before, lines = self.snapshot(), self.url() or '', self.page_lines()
        eid = self.element(n)
        note = ''
        if text is not None:
            if item['role'] in ('combo box', 'list box') and self.m.js(DEEP + 'return byRef(arguments[0]).tagName', n) == 'SELECT':
                got = self.m.js(CHOOSE_JS, n, text)
                if 'error' in got:
                    raise Stale(f"{got['error']} {text!r}; options: " + ', '.join(got['options']))
                want = got['chose']
            else:
                self.m.js('arguments[0].scrollIntoView({block: "center"})', {ELEM: eid})
                self.m.cmd('WebDriver:ElementClear', {'id': eid})
                if text:
                    self.m.cmd('WebDriver:ElementSendKeys', {'id': eid, 'text': text})
                want = text
            got = self.m.js(READ_VALUE_JS, n)
            if squeeze(got) != squeeze(want):
                raise RuntimeError(f'field {n} now holds {got!r}, not {want!r} (autocomplete or a mask rewrote it)')
            note = f'{item["role"]} {n} {item["name"]!r} = {got!r} (read back)\n'
        else:
            self.click(eid)
            note = f'pressed {n} {item["role"]} {item["name"]!r}\n'
        if enter:
            self.m.cmd('WebDriver:ElementSendKeys', {'id': eid, 'text': KEYS['enter']})
        return note + self.changes(before, url_before, lines)

    def active_editable(self):
        found = self.m.js(DEEP + r"""
          let a = document.activeElement;
          while (a && a.shadowRoot && a.shadowRoot.activeElement) a = a.shadowRoot.activeElement;
          if (!a || !(a.matches('input,textarea,[contenteditable=""],[contenteditable=true]') || a.isContentEditable)) return null;
          return a;""")
        return found[ELEM] if found else None

    def type(self, text, editor=False, clear=False):
        if PRIVATE_USE.search(text):
            raise Refused('text holds WebDriver key codes (U+E000-U+F8FF); send keys with `key`')
        self.guard_focused_secret()
        before, url_before, lines = self.snapshot(), self.url() or '', self.page_lines()
        if editor:
            self.type_editor(text, clear)
        else:
            eid = self.active_editable()
            if not eid:
                raise Stale('nothing focused takes text; `press` a field first (or `press N --text T`)')
            if clear:
                self.m.cmd('WebDriver:ElementClear', {'id': eid})
            self.m.cmd('WebDriver:ElementSendKeys', {'id': eid, 'text': text})
        return f'typed {len(text)} chars\n' + self.changes(before, url_before, lines)

    def type_editor(self, text, clear):
        """Code editors (Monaco, Ace, CodeMirror) ignore field filling and mangle
        typed brackets (auto-close), so paste through the agent desktop's own
        clipboard, which is never the person's (certs bin/web)."""
        ed = self.m.js(DEEP + r"""
          const a = document.activeElement;
          const t = deepAll('.monaco-editor textarea, .ace_text-input, .cm-content, [contenteditable="true"]')[0]
            || (a && a.matches('textarea,input,[contenteditable="true"]') ? a : deepAll('textarea')[0]);
          if (t) t.focus();
          return t || null;""")
        if not ed:
            raise Stale('no code editor or text field in this frame (check `browser frames`)')
        if not self.m.js('return document.hasFocus()'):
            box = self.m.js("const e = arguments[0]; return e.closest('.monaco-editor,.ace_editor,.cm-editor') || e;", ed)
            try:
                self.m.cmd('WebDriver:ElementClick', {'id': box[ELEM]})
            except RuntimeError:
                pass
            self.m.js('arguments[0].focus()', ed)
        self.chord([CTRL, 'a' if clear else END])
        self.request('clip', ['set', '--', text if clear else '\n' + text])
        self.chord([CTRL, 'v'])
        time.sleep(.4)

    def focused(self):
        return self.m.js(DEEP + NAMES + 'const a = focused(); return a ? {secret: isSecret(a), name: nameOf(a)} : null;')

    def guard_focused_secret(self):
        f = self.focused()
        if f and f['secret'] and os.environ.get('AGENT_DESK_SECRET_FIELDS') != 'allow':
            raise Refused(f'the focused field {f["name"]!r} takes a secret; never type one. '
                          'Ask the person (`agent-desk ask`) to type it under Take control.')

    def chord(self, keys):
        acts = [{'type': 'keyDown', 'value': k} for k in keys] + [{'type': 'keyUp', 'value': k} for k in reversed(keys)]
        self.m.cmd('WebDriver:PerformActions', {'actions': [{'type': 'key', 'id': 'kb', 'actions': acts}]})
        self.m.cmd('WebDriver:ReleaseActions')

    def keys(self, combos, confirmed=False):
        chords = []
        for combo in combos:
            parts = [p for p in re.split(r'\+(?=.)', combo) if p]
            if not parts:
                raise Usage(f'empty key combo {combo!r}')
            keys = []
            for p in parts:
                k = KEYS.get(p.lower(), p if len(p) == 1 else None)
                if k is None:
                    raise Usage(f'unknown key {p!r} in {combo!r}')
                keys.append(k.lower() if len(k) == 1 and len(parts) > 1 else k)
            mods = set(keys[:-1])
            if (keys[-1] == 'v' and mods & {CTRL, META}) or (keys[-1] == INSERT and SHIFT in mods):
                raise Refused('paste is refused: type the text (`browser type`) instead')
            chords.append(keys)
        modifiers = {CTRL, META, KEYS['alt']}
        plain = [k for k in chords if not set(k[:-1]) & modifiers]
        if any(len(k[-1]) == 1 and k[-1] != ' ' for k in plain):
            self.guard_focused_secret()  # typing characters one key at a time is still typing
        if not confirmed and any(k[-1] in (KEYS['enter'], KEYS['return'], ' ') for k in plain):
            f = self.focused()
            if f and DESTRUCTIVE_RE.search(f['name']):
                raise Refused(f'Enter/Space would activate {f["name"]!r}, which can delete data or spend money; '
                              'repeat with --confirmed only after the person confirms.')
        before, url_before, lines = self.snapshot(), self.url() or '', self.page_lines()
        for keys in chords:
            self.chord(keys)
            time.sleep(.05)
        return f'sent {" ".join(combos)}\n' + self.changes(before, url_before, lines)

    def download(self, ref, timeout, confirmed):
        DOWNLOADS.mkdir(parents=True, exist_ok=True)
        before = {p.name for p in DOWNLOADS.iterdir()}
        self.press(ref, confirmed=confirmed)
        deadline, last = time.monotonic() + timeout, None
        while time.monotonic() < deadline:
            fresh = [p for p in DOWNLOADS.iterdir() if p.name not in before]  # only this download's files
            done = [p for p in fresh if not p.name.endswith('.part')]
            try:
                size = [(p.name, p.stat().st_size) for p in done]
            except FileNotFoundError:  # renamed from .part between listing and stat
                size = None
            if done and size and size == last and not any(p.name.endswith('.part') for p in fresh):
                return '\n'.join(f'saved {DOWNLOADS / n} ({b} bytes)' for n, b in size)
            last = size
            time.sleep(.5)
        raise RuntimeError(f'no finished download in {DOWNLOADS} within {timeout:g} s')

    def shot(self, full, out):
        data = base64.b64decode(self.m.cmd('WebDriver:TakeScreenshot', {'full': full, 'hash': False}))
        path = Path(out).expanduser().absolute() if out else self.runtime / f'browser-shot-{int(time.time() * 1000)}.png'
        path.write_bytes(data)
        w, h = struct.unpack('>II', data[16:24])
        return f'{path} {w}x{h}'

    def signin(self, url, message):
        """Hand the window to the person for a sign-in. Google and Cloudflare
        refuse sign-in while Marionette runs (navigator.webdriver is true), so
        the same profile restarts without it, the person signs in under Take
        control, and it restarts with Marionette on the page. The session
        cookies stay in the profile."""
        self.stop()
        self.start(plain=True, url=url)
        failure = answer = None
        try:  # Take control only: View would return at once and end the sign-in
            answer = self.ask(message or f'Please sign in at {url}, then press Resume', wait=True, control_only=True)
        except (OSError, RuntimeError) as error:
            failure = error
        try:  # back under Marionette even if the request was dismissed
            self.stop()
            self.start(url=url)
        except (OSError, RuntimeError) as error:
            raise RuntimeError(f'{failure or answer}; the browser is still running without Marionette ({error}). '
                               'After Resume: `agent-desk browser start`')
        if failure:
            raise failure
        self.connect()
        self.settle()
        return f'{answer}; back under Marionette at {self.url()}\n' + self.in_view()


def strip(url):
    return url.split('#')[0]


def squeeze(s):
    return re.sub(r'\s+', ' ', s or '').strip()


def fmt(i, marks=False):
    mark = {'above': '^', 'below': 'v'}.get(i['view'], ' ') if marks else ''
    s = f"{i['n']}{mark} {i['role']} {i['name']!r}"
    if i['value']:
        s += f" = {i['value']!r}"
    if i['states']:
        s += ' [' + ','.join(i['states']) + ']'
    row = squeeze(i.get('row', '').replace(i['name'], '')) if i.get('dup') else ''
    if row:
        s += f" in {row!r}"
    return s


def controls(b, all_, find, role, limit):
    items = list(b.snapshot().values())
    names = {}
    for i in items:
        names[i['name']] = names.get(i['name'], 0) + 1
    for i in items:
        i['dup'] = names[i['name']] > 1
    if find:
        items = [i for i in items if find.casefold() in (i['name'] + ' ' + i['value'] + ' ' + i['row']).casefold()]
    if role:
        items = [i for i in items if i['role'] == role]
    if not (all_ or find or role):
        items = [i for i in items if i['view'] == 'in']
    lines = [fmt(i, marks=bool(all_ or find or role)) for i in items[:limit]]
    if len(items) > limit:
        lines.append(f'… {len(items) - limit} more (--limit N)')
    return '\n'.join(lines) or '(no controls; try --all, `read`, or `frames` for an iframe)'


HELP = """agent-desk browser VERB …   (a GUI Firefox on the agent desktop, driven over Marionette)
  start [--profile DIR] [--binary firefox|zen-browser] [--plain] [URL]
  stop | status
  open URL [--new-tab]                 go there; lists the controls in view
  controls [--all] [--find T] [--role R] [--limit N]
  press N|NAME [--text T] [--enter] [--role R] [--confirmed]
  type TEXT [--clear] [--editor]       into the focused field (--editor: Monaco/Ace/CodeMirror)
  key COMBO… [--confirmed]             Enter Tab Escape ctrl+a shift+Tab …
  read [--limit CHARS]                 the page's text
  scroll [down|up|top|bottom]
  back | forward | reload
  tabs | tab N | close [N]
  frames | frame N|N/M|top
  dialog accept|dismiss [--text T]
  download N|NAME [--timeout S] [--confirmed]   saves to ~/Downloads/agent-desk
  shot [--full] [--out PATH]          works while the window is covered
  signin URL [MESSAGE]                 hand the window to the person to sign in
  js 'return …'                        setup and assertions only: it bypasses every guard
Exit: 0 done, 1 failed, 2 bad arguments, 3 not found/stale/ambiguous, 4 refused by a guard."""


def take(args, flag, value=False):
    if flag not in args:
        return None if value else False
    i = args.index(flag)
    if value:
        if i + 1 >= len(args):
            raise Usage(f'{flag} needs a value')
        v = args[i + 1]
        del args[i:i + 2]
        return v
    del args[i]
    return True


def run(argv, runtime, request, ask):
    if not argv or argv[0] in ('-h', '--help', 'help'):
        print(HELP)
        return 0
    verb, args = argv[0], list(argv[1:])
    port = take(args, '--port', True)
    b = Browser(runtime, request, ask, port)
    if verb == 'status':
        if not b.running():
            print('stopped')
        else:
            print(f"running pid {b.info['pid']} port {b.port} profile {b.info['profile']}" +
                  (' (plain: no Marionette)' if b.info.get('plain') else ''))
        return 0
    # The supervisor refuses while the person has control (paused) or another
    # agent holds the claim, as it does for every input command.
    request('browser', [verb])
    if verb == 'start':
        print(b.start(take(args, '--profile', True), take(args, '--binary', True), take(args, '--plain'),
                      args[0] if args else 'about:blank'))
        return 0
    if verb == 'stop':
        print(b.stop())
        return 0
    if verb == 'signin':
        if not args:
            raise Usage('signin URL [MESSAGE]')
        try:
            print(b.signin(args[0], ' '.join(args[1:])))
        finally:
            b.close()
        return 0
    b.connect()
    try:
        out = dispatch(b, verb, args)
        if out:
            print(out)
    finally:
        b.close()
    return 0


def dispatch(b, verb, args):
    m = b.m
    if verb == 'open':
        if not args:
            raise Usage('open URL [--new-tab]')
        if take(args, '--new-tab'):
            h = m.cmd('WebDriver:NewWindow', {'type': 'tab'})
            b.state['handle'] = h['handle'] if isinstance(h, dict) else h
            m.cmd('WebDriver:SwitchToWindow', {'handle': b.state['handle']})
        url = args[0] if re.match(r'^[a-z]+:', args[0]) else 'https://' + args[0]
        b.top()
        m.cmd('WebDriver:Navigate', {'url': url})
        b.settle(12)
        return f"{b.url()} | {m.cmd('WebDriver:GetTitle')}\n" + b.in_view()
    if verb == 'controls':
        limit = int(take(args, '--limit', True) or 60)
        return controls(b, take(args, '--all'), take(args, '--find', True), take(args, '--role', True), limit)
    if verb == 'press':
        text = take(args, '--text', True)
        if text == '-':
            text = sys.stdin.read()
        enter, confirmed, role = take(args, '--enter'), take(args, '--confirmed'), take(args, '--role', True)
        if len(args) != 1:
            raise Usage('press N|NAME [--text T] [--enter] [--role R] [--confirmed]')
        return b.press(args[0], text, enter, role, confirmed)
    if verb == 'type':
        editor, clear = take(args, '--editor'), take(args, '--clear')
        if len(args) != 1:
            raise Usage('type TEXT (quote it) [--clear] [--editor]')
        return b.type(args[0], editor, clear)
    if verb == 'key':
        confirmed = take(args, '--confirmed')
        if not args:
            raise Usage('key COMBO… [--confirmed]')
        return b.keys(args, confirmed)
    if verb == 'read':
        limit = int(take(args, '--limit', True) or 4000)
        text = m.js(TEXT_JS)
        return text[:limit] + (f'\n…[{len(text) - limit} more chars: read --limit N]' if len(text) > limit else '')
    if verb == 'scroll':
        where = args[0] if args else 'down'
        script = {'down': 'scrollBy(0, innerHeight * .8)', 'up': 'scrollBy(0, -innerHeight * .8)',
                  'top': 'scrollTo(0, 0)', 'bottom': 'scrollTo(0, document.body.scrollHeight)'}.get(where)
        if not script:
            raise Usage('scroll down|up|top|bottom')
        m.js(script)
        time.sleep(.3)
        return b.in_view()
    if verb in ('back', 'forward', 'reload'):
        b.top()
        m.cmd({'back': 'WebDriver:Back', 'forward': 'WebDriver:Forward', 'reload': 'WebDriver:Refresh'}[verb])
        b.settle(12)
        return f"{b.url()} | {m.cmd('WebDriver:GetTitle')}\n" + b.in_view()
    if verb == 'tabs':
        out = []
        for i, h in enumerate(b.handles):
            try:
                m.cmd('WebDriver:SwitchToWindow', {'handle': h})
                out.append(f"{i}{'*' if h == b.state.get('handle') else ' '} {m.cmd('WebDriver:GetTitle')[:60]} | "
                           f"{m.cmd('WebDriver:GetCurrentURL')[:90]}")
            except RuntimeError:
                out.append(f'{i}  (privileged tab)')
        if b.state.get('handle') in b.handles:
            m.cmd('WebDriver:SwitchToWindow', {'handle': b.state['handle']})
        return '\n'.join(out)
    if verb == 'tab':
        if len(args) != 1 or not args[0].isdigit() or int(args[0]) >= len(b.handles):
            raise Usage(f'tab N (0..{len(b.handles) - 1})')
        b.state['handle'], b.state['frame'] = b.handles[int(args[0])], None
        m.cmd('WebDriver:SwitchToWindow', {'handle': b.state['handle']})
        return f"tab {args[0]}: {b.url() or '(privileged page)'}\n" + (b.in_view() if b.url() else '')
    if verb == 'close':
        i = int(args[0]) if args and args[0].isdigit() else b.handles.index(b.state['handle'])
        if i >= len(b.handles):
            raise Usage(f'close N (0..{len(b.handles) - 1})')
        if len(b.handles) < 2:
            raise Usage('refusing to close the last tab')
        m.cmd('WebDriver:SwitchToWindow', {'handle': b.handles[i]})
        left = m.cmd('WebDriver:CloseWindow')
        b.state['handle'] = b.state['handle'] if b.state.get('handle') in left else left[-1]
        b.state['frame'] = None
        m.cmd('WebDriver:SwitchToWindow', {'handle': b.state['handle']})
        return f'closed tab {i}; {len(left)} left'
    if verb == 'frames':
        frames = m.js("return [...document.querySelectorAll('iframe')].map(f => f.src || '(srcdoc)')")
        return '\n'.join(f'{i} {s[:100]}' for i, s in enumerate(frames)) or '(no iframes)'
    if verb == 'frame':
        if len(args) != 1:
            raise Usage('frame N|N/M|top')
        path = None if args[0] == 'top' else args[0].split('/')
        if path and not all(i.isdigit() for i in path):
            raise Usage('frame N|N/M|top (indexes from `frames`)')
        b.state['frame'] = path and [int(i) for i in path]
        return f'later commands work in frame {args[0]}'
    if verb == 'dialog':
        text = take(args, '--text', True)
        if args not in (['accept'], ['dismiss']):
            raise Usage('dialog accept|dismiss [--text T]')
        shown = b.dialog()
        if shown is None:
            raise Stale('no dialog is open')
        if text is not None:
            m.cmd('WebDriver:SendAlertText', {'text': text})
        m.cmd('WebDriver:AcceptAlert' if args[0] == 'accept' else 'WebDriver:DismissAlert')
        b.settle()
        return f'{args[0]}ed {shown!r}\n' + b.in_view()
    if verb == 'download':
        timeout, confirmed = float(take(args, '--timeout', True) or 60), take(args, '--confirmed')
        if len(args) != 1:
            raise Usage('download N|NAME [--timeout S]')
        return b.download(args[0], timeout, confirmed)
    if verb == 'shot':
        return b.shot(take(args, '--full'), take(args, '--out', True))
    if verb == 'js':
        if len(args) != 1:
            raise Usage("js 'return …'")
        return json.dumps(m.js(args[0]), ensure_ascii=False)[:4000]
    raise Usage(f'unknown verb {verb!r}; see `agent-desk browser --help`')


def main(argv, runtime, request, ask):
    """Returns the exit status; prints the reason for a failure on stderr."""
    import sys
    try:
        return run(argv, runtime, request, ask)
    except (Usage, Stale, Refused) as error:
        print(f'agent-desk browser: {error}', file=sys.stderr)
        return error.code
    except ConnectionRefusedError:
        print('agent-desk browser: no browser listening; run `agent-desk browser start`', file=sys.stderr)
        return 1
    except (OSError, RuntimeError, ValueError, KeyError, IndexError) as error:
        if 'unexpected alert open' in str(error):
            error = 'a dialog is open; read it and answer with `browser dialog accept|dismiss [--text T]`'
        print(f'agent-desk browser: {error}', file=sys.stderr)
        return 1
