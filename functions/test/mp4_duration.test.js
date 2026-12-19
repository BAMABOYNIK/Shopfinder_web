const assert = require('node:assert/strict');
const test = require('node:test');
const {mp4DurationSeconds} = require('../mp4_duration');

function atom(type, data) {
  const out = Buffer.alloc(data.length + 8);
  out.writeUInt32BE(out.length, 0);
  out.write(type, 4, 4, 'ascii');
  data.copy(out, 8);
  return out;
}
function movie(seconds) {
  const mvhd = Buffer.alloc(24);
  // Version 0 mvhd: 4-byte version/flags, creation, modification,
  // then 4-byte timescale and duration.
  mvhd.writeUInt32BE(1000, 12);
  mvhd.writeUInt32BE(Math.round(seconds * 1000), 16);
  return Buffer.concat([
    atom('ftyp', Buffer.from('isom')),
    atom('moov', atom('mvhd', mvhd)),
  ]);
}

test('20-second MP4 is accepted by the parser', () => {
  assert.equal(mp4DurationSeconds(movie(20)), 20);
});
test('longer MP4 is detected', () => {
  assert.equal(mp4DurationSeconds(movie(21)), 21);
});
test('missing/invalid headers fail closed', () => {
  assert.ok(Number.isNaN(mp4DurationSeconds(Buffer.from('fake'))));
  assert.ok(Number.isNaN(mp4DurationSeconds(atom('moov', Buffer.alloc(0)))));
});

const {readMovieDuration} = require('../mp4_duration');
test('large tail-moov movie uses two small reads', async () => {
  const clip = Buffer.concat([atom('mdat', Buffer.alloc(10 * 1024 * 1024)), movie(20)]);
  let transferred = 0;
  const seconds = await readMovieDuration(clip.length, async (start, end) => {
    transferred += end - start + 1;
    return clip.subarray(start, end + 1);
  });
  assert.equal(seconds, 20);
  assert.equal(transferred, 16384 + movie(20).length);
});

test('version 1, extended sizes and truncated responses', async () => {
  const header = Buffer.alloc(32);
  header[0] = 1;
  header.writeUInt32BE(1000, 20);
  header.writeBigUInt64BE(21000n, 24);
  const clip = atom('moov', Buffer.concat([Buffer.alloc(8), atom('mvhd', header)]));
  clip.writeUInt32BE(1, 0);
  clip.writeBigUInt64BE(BigInt(clip.length), 8);
  assert.equal(await readMovieDuration(clip.length, async () => clip), 21);
  assert.ok(Number.isNaN(await readMovieDuration(clip.length, async () => clip.subarray(1))));
});
test('sparse boxes cannot drive unlimited range requests', async () => {
  const box = atom('free', Buffer.alloc(16376));
  let reads = 0;
  const seconds = await readMovieDuration(box.length * 100, async () => {
    reads++;
    return box;
  });
  assert.ok(Number.isNaN(seconds));
  assert.equal(reads, 12);
});
