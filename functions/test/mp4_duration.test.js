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
