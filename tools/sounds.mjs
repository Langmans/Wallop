// Makes the addon's sounds from tones and noise, as Ogg Vorbis files in Sounds/. Core/Sounds.lua names them.
//
//   node tools/sounds.mjs                 (needs VLC, which does the encoding; its path is in VLC when it is elsewhere)
//   node tools/sounds.mjs preview.mp3     all of them after each other, to listen to

import { execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const folder = join(dirname(fileURLToPath(import.meta.url)), "..", "Sounds");
const vlc = process.env.VLC ?? "C:/Program Files/VideoLAN/VLC/vlc.exe";
const RATE = 44100;
const LOUD = 0.16, PEAK = 0.9; // how loud the loudest 0.1 second is, and the most a sample may be

// What sounds along with a bell's note: how high and how loud next to it, and how much sooner it is gone.
const BELL = [[0.5, 0.35, 0.8], [1, 1, 1], [2, 0.45, 1.6], [3.01, 0.22, 2.4], [4.2, 0.1, 3.5]];
const GONG = [[1, 1, 1], [1.48, 0.6, 1.3], [2.09, 0.5, 1.7], [2.56, 0.35, 2.2], [3.9, 0.25, 3.5]];

// A thump falls in pitch: when it starts, from how high to how low in Hz, how fast it falls, how long it lasts, how
// loud. A burst is noise: when, how long, how loud, and what is left out below and above, in Hz. A note rings: when,
// how high, how long, how loud, and its voice.
const SOUNDS = {
    Crack: { length: 0.35, bursts: [[0, 0.018, 1, 900, 9000], [0.012, 0.05, 0.5, 500, 5000]], thumps: [[0, 420, 130, 0.015, 0.05, 0.9]] },
    Slap: { length: 0.3, bursts: [[0, 0.03, 1, 500, 3500], [0.02, 0.03, 0.6, 700, 4500]], thumps: [[0, 260, 110, 0.02, 0.05, 0.6]] },
    Wallop: { length: 0.9, bursts: [[0, 0.03, 0.7, 200, 3500], [0, 0.16, 0.35, 60, 700]], thumps: [[0, 190, 52, 0.05, 0.2, 1.2], [0.01, 330, 90, 0.03, 0.08, 0.6]] },
    Boom: { length: 1.5, bursts: [[0, 0.05, 0.5, 100, 2000], [0.02, 0.45, 0.5, 40, 320]], thumps: [[0, 140, 42, 0.09, 0.45, 1.2]] },
    Knockout: {
        length: 1.5,
        bursts: [[0, 0.03, 0.8, 200, 3000], [0.17, 0.07, 0.5, 60, 900]],
        thumps: [[0, 230, 60, 0.04, 0.12, 1.1], [0.17, 120, 45, 0.05, 0.2, 1.1]],
        notes: [[0.36, 1244.5, 0.35, 0.3, GONG]],
    },
    Bell: { length: 1.6, bursts: [[0, 0.006, 0.4, 2000, 9000]], notes: [[0, 1046.5, 0.45, 0.8, GONG], [0.16, 1046.5, 0.5, 0.8, GONG]] },
    Chime: { length: 1.4, notes: [[0, 880, 0.35, 0.7, BELL], [0.11, 1318.5, 0.5, 0.8, BELL]] },
    Rise: { length: 1.3, notes: [[0, 523.3, 0.25, 0.6, BELL], [0.09, 659.3, 0.25, 0.6, BELL], [0.18, 784, 0.3, 0.7, BELL], [0.27, 1046.5, 0.45, 0.8, BELL]] },
};

/** Noise that is the same every time. */
function noise() {
    let state = 1;
    return () => {
        state = (state * 48271) % 2147483647;
        return (state / 2147483647) * 2 - 1;
    };
}

/** The samples of a sound. */
function synthesize({ length, thumps = [], bursts = [], notes = [] }) {
    const dry = new Float64Array(Math.round(length * RATE));
    const each = (start, add) => {
        for (let i = Math.round(start * RATE), n = 0; i < dry.length; i++, n++) dry[i] += add(n / RATE);
    };
    for (const [start, from, to, falls, lasts, loud] of thumps) {
        let phase = 0;
        each(start, (t) => {
            phase += (2 * Math.PI * (to + (from - to) * Math.exp(-t / falls))) / RATE;
            return loud * Math.min(1, t / 0.001) * Math.exp(-t / lasts) * Math.sin(phase);
        });
    }
    for (const [start, lasts, loud, low, high] of bursts) {
        const random = noise(), keep = Math.exp((-2 * Math.PI * low) / RATE), take = 1 - Math.exp((-2 * Math.PI * high) / RATE);
        let smooth = 0, deep = 0;
        each(start, (t) => {
            smooth += take * (random() - smooth);
            deep = keep * deep + (1 - keep) * smooth;
            return 1.6 * loud * Math.exp(-t / lasts) * (smooth - deep);
        });
    }
    for (const [start, pitch, rings, loud, voice] of notes) {
        each(start, (t) => {
            const part = voice.reduce((sum, [ratio, much, sooner]) => sum + much * Math.exp((-t * sooner) / rings) * Math.sin(2 * Math.PI * pitch * ratio * t), 0);
            return loud * Math.min(1, t / 0.003) * part;
        });
    }
    // A little room: echoes at uneven times, each fainter.
    const wet = Float64Array.from(dry);
    for (const [delay, loud] of [[0.029, 0.18], [0.047, 0.14], [0.073, 0.1], [0.113, 0.07]]) {
        const late = Math.round(delay * RATE);
        for (let i = late; i < wet.length; i++) wet[i] += loud * dry[i - late];
    }
    const fade = 0.06 * RATE; // to silence at the end
    return level(wet.map((value, i) => value * Math.min(1, (wet.length - i) / fade)));
}

/** The loudness of the loudest 0.1 second. */
function loudness(samples) {
    const size = RATE / 10;
    let most = 0;
    for (let from = 0; from < samples.length; from += size / 2) {
        const part = samples.subarray(from, from + size);
        most = Math.max(most, part.reduce((sum, value) => sum + value * value, 0) / size);
    }
    return Math.sqrt(most);
}

/** As loud as the others, its peaks bent rather than cut off. */
function level(samples) {
    const gain = LOUD / loudness(samples);
    return samples.map((value) => PEAK * Math.tanh((value * gain) / PEAK));
}

/** A 16-bit mono WAV. */
function wav(samples) {
    const file = Buffer.alloc(44 + samples.length * 2);
    file.write("RIFF", 0);
    file.writeUInt32LE(36 + samples.length * 2, 4);
    file.write("WAVEfmt ", 8);
    file.writeUInt32LE(16, 16);
    file.writeUInt16LE(1, 20);
    file.writeUInt16LE(1, 22);
    file.writeUInt32LE(RATE, 24);
    file.writeUInt32LE(RATE * 2, 28);
    file.writeUInt16LE(2, 32);
    file.writeUInt16LE(16, 34);
    file.write("data", 36);
    file.writeUInt32LE(samples.length * 2, 40);
    samples.forEach((value, i) => file.writeInt16LE(Math.round(value * 32767), 44 + i * 2));
    return file;
}

function encode(samples, to, codec, mux) {
    const dir = mkdtempSync(join(tmpdir(), "sounds-")), from = join(dir, "sound.wav");
    writeFileSync(from, wav(samples));
    const chain = `#transcode{acodec=${codec},ab=128,channels=1,samplerate=${RATE}}:std{access=file,mux=${mux},dst='${to}'}`;
    execFileSync(vlc, ["-I", "dummy", "--dummy-quiet", "--no-sout-video", from, "--sout", chain, "vlc://quit"], { timeout: 20000 });
    rmSync(dir, { recursive: true });
}

const made = Object.entries(SOUNDS).map(([name, sound]) => [name, synthesize(sound)]);
if (process.argv[2]) {
    const pause = new Float64Array(0.7 * RATE);
    encode(Float64Array.from(made.flatMap(([, samples]) => [...samples, ...pause])), resolve(process.argv[2]), "mp3", "raw");
} else {
    mkdirSync(folder, { recursive: true });
    for (const [name, samples] of made) {
        encode(samples, join(folder, `${name}.ogg`), "vorb", "ogg");
        const peak = samples.reduce((most, value) => Math.max(most, Math.abs(value)), 0);
        console.log(`${name}: ${(samples.length / RATE).toFixed(2)} s, loudness ${loudness(samples).toFixed(3)}, peak ${peak.toFixed(2)}`);
    }
}
