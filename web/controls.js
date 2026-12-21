const screenCanvas = document.querySelector('#canvas');
const touchDevice = navigator.maxTouchPoints > 0 || matchMedia('(pointer:coarse)').matches;
const pad = document.querySelector('#pad');

// Keep the title visible while the browser waits for a trusted audio gesture.
const sound = document.querySelector('#sound');
let gameAudio;
let titleActive = true;
function updateSoundPrompt() {
    sound.hidden = !titleActive || !gameAudio || gameAudio.state === 'running' ||
        !!document.querySelector('#status');
}
if (window.AudioContext) {
    window.AudioContext = class extends window.AudioContext {
        constructor(...args) {
            super(...args);
            gameAudio = this;
            this.addEventListener('statechange', updateSoundPrompt);
            updateSoundPrompt();
        }
    };
}
function unlockAudio() {
    if (gameAudio && gameAudio.state !== 'running') {
        gameAudio.resume().then(updateSoundPrompt).catch(updateSoundPrompt);
    }
}
window.addEventListener('pointerup', unlockAudio, true);
window.addEventListener('keydown', unlockAudio, true);
sound.onclick = () => {
    unlockAudio();
    screenCanvas.focus({preventScroll:true});
};
screenCanvas.addEventListener('keydown', e => {
    if (e.code === 'Space') {
        titleActive = false;
        sound.hidden = true;
    }
});
const limit = touchDevice ? 960 : 1280;

function fitGame() {
    // Keep the display at 16:9 without allocating a native high-DPI framebuffer.
    const available = Math.min(innerWidth, innerHeight * 16 / 9) * devicePixelRatio;
    const units = Math.max(40, Math.floor(Math.min(limit, available) / 16));
    if (screenCanvas.width !== units * 16 || screenCanvas.height !== units * 9) {
        screenCanvas.width = units * 16;
        screenCanvas.height = units * 9;
    }
}
fitGame();
let resizeTimer;
window.addEventListener('resize', () => {
    clearTimeout(resizeTimer);
    resizeTimer = setTimeout(fitGame, 180);
});

function startControls() {
    updateSoundPrompt();
    if (!touchDevice) return;
    document.body.classList.add('touch');
    const held = new Map();
    const keys = {ArrowLeft:37, ArrowRight:39, ArrowUp:38, ArrowDown:40, Space:32, KeyE:69, KeyR:82};
    function key(button, down) {
        const code = button.dataset.code;
        const value = code === 'Space' ? ' ' : code.startsWith('Key') ? code.slice(-1).toLowerCase() : code;
        button.classList.toggle('active', down);
        screenCanvas.dispatchEvent(new KeyboardEvent(down ? 'keydown' : 'keyup', {
            key:value, code, keyCode:keys[code], which:keys[code], bubbles:true, cancelable:true
        }));
    }
    function release(id) {
        const button = held.get(id);
        held.delete(id);
        if (button && ![...held.values()].includes(button)) key(button, false);
    }
    function press(id, button) {
        if (held.get(id) === button) return;
        release(id);
        if (!button) return;
        if (![...held.values()].includes(button)) key(button, true);
        held.set(id, button);
    }
    pad.oncontextmenu = e => e.preventDefault();
    pad.onpointerdown = e => {
        if (!e.target.dataset.code) return;
        e.preventDefault();
        screenCanvas.focus({preventScroll:true});
        pad.setPointerCapture(e.pointerId);
        press(e.pointerId, e.target);
    };
    pad.onpointermove = e => {
        const old = held.get(e.pointerId);
        if (!old?.dataset.code.startsWith('Arrow')) return;
        const next = document.elementFromPoint(e.clientX, e.clientY);
        if (next?.dataset.code?.startsWith('Arrow')) press(e.pointerId, next);
    };
    for (const event of ['pointerup','pointercancel','lostpointercapture']) {
        pad.addEventListener(event, e => release(e.pointerId));
    }
    function clear() { for (const id of held.keys()) release(id); }
    window.addEventListener('blur', clear);
    document.addEventListener('visibilitychange', clear);
    screenCanvas.addEventListener('keydown', e => {
        if (e.code === 'Space') pad.querySelector('[data-code=Space]').textContent = '점프';
    });
}
