'use strict';
const $ = id => document.getElementById(id);
const feed = $('feed'), started = Date.now();
const TOPICS = {
  world: { science: 'Science', space: 'Space', nature: 'Nature', history: 'History & culture', technology: 'Technology', coding: 'Coding & AI' },
  mind: { psychology: 'Psychology', thinking: 'Critical thinking', philosophy: 'Philosophy', maths: 'Maths & puzzles', languages: 'Languages' },
  create: { drawing: 'Drawing', photography: 'Photography', design: 'Design', making: 'Making', writing: 'Writing', music: 'Music' },
  life: { cooking: 'Cooking', money: 'Money', health: 'Health', everyday: 'Everyday skills' },
};
const GROUPS = Object.keys(TOPICS);
const titled = name => name[0].toUpperCase() + name.slice(1);

// The topics that are switched off are what is saved, so topics added later start switched on.
let off = new Set();
try { off = new Set(JSON.parse(localStorage.getItem('topicsOff')) || []); } catch {}
const isOn = topic => !off.has(topic);
const onIn = name => Object.keys(TOPICS[name]).filter(isOn).length;
const icon = d => `<svg viewBox="0 0 24 24" aria-hidden="true">${d}</svg>`;
const ICONS = {
  off: icon('<path d="M4 9v6h4l5 4V5L8 9zM17 9l5 6M22 9l-5 6"/>'),
  on: icon('<path d="M4 9v6h4l5 4V5L8 9zM16.5 8.5a5 5 0 0 1 0 7M19.5 6a9 9 0 0 1 0 12"/>'),
  share: icon('<path d="M12 15V3M8 7l4-4 4 4M7 11H5v10h14V11h-2"/>'),
  more: icon('<path d="M5 12h.01M12 12h.01M19 12h.01" stroke-width="3"/>'),
};

let all = [], list = [], group = null, index = 0;
let player = null, ready = false, loaded = null, playing = false;
let wantSound = false, fellBack = false, askedAt = 0, startTimer = 0, showTimer = 0, refusals = 0, errors = 0;

// A short record of what the iPhone allowed. It stays on the phone unless it is copied.
const log = [];
function note(text) {
  log.push(`${((Date.now() - started) / 1000).toFixed(1)}s ${text}`);
  if (log.length > 300) log.shift();
}
const pinned = matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
note(`opened pinned=${pinned} ios=${(navigator.userAgent.match(/OS (\d+_\d+)/) || [])[1] || '?'} safari=${(navigator.userAgent.match(/Version\/([\d.]+)/) || [])[1] || '?'}`);

const stage = document.createElement('div');
stage.id = 'stage';
stage.innerHTML = '<div id="player"></div>';

function shuffled(videos) {
  const a = videos.slice();
  for (let i = a.length - 1; i > 0; i--) { const j = Math.floor(Math.random() * (i + 1)); [a[i], a[j]] = [a[j], a[i]]; }
  return a;
}

function drawChips() {
  $('chips').replaceChildren(...[null, ...GROUPS.filter(onIn)].map(name => {
    const chip = document.createElement('button');
    chip.textContent = name ? titled(name) : 'For you';
    chip.setAttribute('aria-pressed', String(name === group));
    chip.onclick = () => { group = name; drawChips(); fill(); };
    return chip;
  }));
}

function card(video) {
  const el = document.createElement('section');
  el.className = 'card';
  el.innerHTML = `<div class="picture"><img alt="" loading="lazy" decoding="async"></div><div class="row">
    <div class="text"><b></b><span></span></div>
    <button class="sound"></button><button class="share" aria-label="Share">${ICONS.share}</button>
    <button class="more" aria-label="Video options">${ICONS.more}</button></div>`;
  const img = el.querySelector('img');
  // oar2 is the sharp, tall picture. A few videos only have the small one.
  img.onerror = () => { img.onerror = null; img.src = `https://i.ytimg.com/vi/${video.id}/hqdefault.jpg`; };
  img.src = `https://i.ytimg.com/vi/${video.id}/oar2.jpg`;
  el.querySelector('b').textContent = video.title;
  el.querySelector('.text span').textContent = `${video.creator} · YouTube`;
  el.querySelector('.sound').onclick = toggleSound;
  el.querySelector('.share').onclick = () => share(video);
  el.querySelector('.more').onclick = () => openMenu(video);
  return el;
}

function fill() {
  list = shuffled(all.filter(v => isOn(v.topic) && (!group || v.group === group))).slice(0, 150);
  index = 0;
  for (const el of feed.querySelectorAll('.card')) el.remove();
  $('status').hidden = list.length > 0;
  $('status').style.display = list.length ? 'none' : '';
  feed.prepend(...list.map(card));
  feed.scrollTop = 0;
  drawSound();
  loaded = null;
  startCurrent();
}

// The player plays whatever card the swipe settled on.
function startCurrent() {
  const video = list[index];
  if (!video || !ready || !onFeed) return;
  if (loaded === video.id) { player.playVideo(); return; }
  hidePlayer();
  loaded = video.id;
  playing = false;
  fellBack = false;
  askedAt = Date.now();
  stage.style.top = `${index * feed.clientHeight}px`;
  if (wantSound) player.unMute(); else player.mute();
  player.loadVideoById(video.id);
  note(`load ${video.id} sound=${wantSound}`);
  clearTimeout(startTimer);
  startTimer = setTimeout(() => {
    if (playing || loaded !== video.id) return;
    if (wantSound) {
      // iPhone refused to start with sound, so start silently instead of not at all.
      fellBack = true;
      // Waiting 3 seconds on every video would be worse than silence. After two refusals, wait for a tap.
      if (++refusals >= 2) { wantSound = false; refusals = 0; }
      note('did not start with sound after 3s, trying silent');
      player.mute();
      player.playVideo();
      drawSound();
    } else note('did not start silently after 3s');
  }, 3000);
  // If nothing works, show YouTube's own start button so it can be tapped.
  showTimer = setTimeout(() => { if (!playing && loaded === video.id) { note('showing the start button'); stage.classList.add('show'); } }, 6000);
}
function hidePlayer() { clearTimeout(showTimer); stage.classList.remove('show'); }

function toggleSound() {
  if (!ready) return;
  wantSound = !(wantSound && !fellBack);
  fellBack = false;
  if (wantSound) { player.unMute(); player.setVolume(100); player.playVideo(); } else player.mute();
  note(`tapped sound ${wantSound ? 'on' : 'off'}`);
  setTimeout(() => note(`after the tap: state=${player.getPlayerState()} muted=${player.isMuted()}`), 1200);
  drawSound();
}
function drawSound() {
  const on = wantSound && !fellBack;
  for (const b of feed.querySelectorAll('.sound')) {
    b.classList.toggle('on', on);
    b.innerHTML = (on ? ICONS.on : ICONS.off) + '<span>Sound</span>';
    b.setAttribute('aria-label', on ? 'Turn sound off' : 'Turn sound on');
  }
}

window.onYouTubeIframeAPIReady = () => {
  player = new YT.Player('player', {
    width: '100%', height: '100%',
    playerVars: { playsinline: 1, controls: 0, autoplay: 1, mute: 1, rel: 0, origin: location.origin },
    events: {
      onReady() { ready = true; note('player ready'); startCurrent(); },
      onStateChange(e) {
        if (e.data === 1 && !onFeed) { player.pauseVideo(); return; }
        if (e.data === 1) {
          if (!playing) note(`playing after ${Date.now() - askedAt}ms muted=${player.isMuted()}`);
          if (wantSound && !fellBack) refusals = 0;
          playing = true;
          errors = 0;
          clearTimeout(startTimer); clearTimeout(showTimer);
          stage.classList.add('show');
          try { player.unloadModule('captions'); } catch {}
        } else if (e.data === 2) note(`paused at ${player.getCurrentTime().toFixed(1)}s`);
        else if (e.data === 0) { player.seekTo(0); player.playVideo(); }
      },
      onError(e) {
        note(`error ${e.data} on ${loaded}`);
        const text = feed.querySelectorAll('.card')[index]?.querySelector('b');
        if (text) text.textContent = 'This video can’t play here. Swipe to the next one.';
        clearTimeout(startTimer);
        // One refusal means this video is blocked outside YouTube, so move on. Several in a row mean something else.
        if (++errors <= 3) feed.scrollTo({ top: (index + 1) * feed.clientHeight, behavior: 'smooth' });
      },
      onAutoplayBlocked() { note('the browser blocked autoplay'); },
    },
  });
};

setInterval(() => {
  if (!ready || !playing || player.getPlayerState() !== 1) return;
  // Loop just before the end, so YouTube's end screen doesn't appear.
  const length = player.getDuration();
  if (length > 1 && length - player.getCurrentTime() < 0.35) player.seekTo(0, true);
  // The viewer may use YouTube's own "tap to unmute" button. Remember that choice.
  const muted = player.isMuted();
  if (!muted && (!wantSound || fellBack)) { wantSound = true; fellBack = false; note('unmuted in the player'); drawSound(); }
}, 200);

let settle = 0;
feed.addEventListener('scroll', () => {
  clearTimeout(settle);
  settle = setTimeout(() => {
    if (!onFeed) return;
    const now = Math.min(list.length - 1, Math.max(0, Math.round(feed.scrollTop / feed.clientHeight)));
    if (now === index) return;
    index = now;
    note(`swiped to ${index + 1}`);
    if (ready) player.pauseVideo();
    startCurrent();
  }, 90);
}, { passive: true });

new ResizeObserver(() => {
  if (!feed.clientHeight) return;
  stage.style.top = `${index * feed.clientHeight}px`;
  feed.scrollTop = index * feed.clientHeight;
}).observe(feed);

document.addEventListener('visibilitychange', () => {
  note(document.hidden ? 'left' : 'came back');
  if (!ready) return;
  if (document.hidden) player.pauseVideo(); else if (onFeed) player.playVideo();
});

async function share(video) {
  const url = `https://www.youtube.com/watch?v=${video.id}`;
  try { if (navigator.share) await navigator.share({ url }); else await navigator.clipboard.writeText(url); } catch {}
}
function openMenu(video) {
  $('menuTitle').textContent = video.title;
  $('openYT').href = `https://www.youtube.com/watch?v=${video.id}`;
  $('copyReport').textContent = 'Copy test report';
  $('reportText').hidden = true;
  $('menu').showModal();
}
$('closeMenu').onclick = () => $('menu').close();
$('copyReport').onclick = async () => {
  try { await navigator.clipboard.writeText(log.join('\n')); $('copyReport').textContent = 'Copied'; }
  catch { $('reportText').value = log.join('\n'); $('reportText').hidden = false; $('reportText').select(); }
};

function drawTopics() {
  $('topics').replaceChildren(...GROUPS.map(name => {
    const box = document.createElement('details');
    box.innerHTML = `<summary><div><b>${titled(name)}</b><span></span></div></summary>`;
    const count = () => { box.querySelector('span').textContent = `${onIn(name)} of ${Object.keys(TOPICS[name]).length} on`; };
    for (const [topic, title] of Object.entries(TOPICS[name])) {
      const line = document.createElement('label');
      line.textContent = title;
      const box2 = document.createElement('input');
      box2.type = 'checkbox';
      box2.checked = isOn(topic);
      box2.onchange = () => {
        if (box2.checked) off.delete(topic); else off.add(topic);
        if (!GROUPS.some(onIn)) { off.delete(topic); box2.checked = true; }
        try { localStorage.setItem('topicsOff', JSON.stringify([...off])); } catch { note('could not save topics'); }
        count();
        changed = true;
      };
      line.append(box2);
      box.append(line);
    }
    count();
    return box;
  }));
}

let changed = false, onFeed = true;
function openTab(toFeed) {
  if (toFeed === onFeed) return;
  onFeed = toFeed;
  $('settings').hidden = toFeed;
  feed.hidden = !toFeed;
  document.querySelector('header').hidden = !toFeed;
  $('tabFeed').setAttribute('aria-pressed', String(toFeed));
  $('tabSettings').setAttribute('aria-pressed', String(!toFeed));
  if (!toFeed) { if (ready) player.pauseVideo(); return; }
  if (changed) {
    changed = false;
    if (group && !onIn(group)) group = null;
    drawChips();
    fill();
  } else {
    feed.scrollTop = index * feed.clientHeight;
    startCurrent();
  }
}
$('tabFeed').onclick = () => openTab(true);
$('tabSettings').onclick = () => openTab(false);

drawTopics();
drawChips();
feed.append(stage);
fetch('feed.json').then(r => { if (!r.ok) throw 0; return r.json(); }).then(data => {
  all = data.videos;
  fill();
  const api = document.createElement('script');
  api.src = 'https://www.youtube.com/iframe_api';
  api.onerror = () => note('YouTube player did not load');
  document.head.append(api);
}).catch(() => { $('status').textContent = 'The videos didn’t load. Close this page and open it again.'; });
