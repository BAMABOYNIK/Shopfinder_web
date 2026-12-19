'use strict';

// Only mvhd carries the movie timescale and duration. Skip media payloads
// using absolute offsets, including files with moov after a large mdat.
function boxAt(bytes, offset, end) {
  if (bytes.length < 8 || end - offset < 8) return null;
  let size = bytes.readUInt32BE(0);
  const type = bytes.toString('latin1', 4, 8);
  let header = 8;
  if (size === 1) {
    if (bytes.length < 16) return null;
    size = Number(bytes.readBigUInt64BE(8));
    header = 16;
  } else if (!size) {
    size = end - offset;
  }
  if (size < header || size > end - offset) return null;
  return {type, begin: offset + header, end: offset + size};
}

function duration(bytes) {
  const version = bytes[0];
  if (version !== 0 && version !== 1) return NaN;
  const cursor = version ? 20 : 12;
  if (bytes.length < cursor + (version ? 12 : 8)) return NaN;
  const scale = bytes.readUInt32BE(cursor);
  const ticks = version ? Number(bytes.readBigUInt64BE(cursor + 4)) :
    bytes.readUInt32BE(cursor + 4);
  return scale ? ticks / scale : NaN;
}

// A generator lets both the in-memory and asynchronous readers use the
// same bounds checks. Each request needs at most 16 + 32 bytes.
function* scan(size) {
  let offset = 0;
  let end = size;
  let inMovie = false;
  for (let count = 0; count < 1024 && offset + 8 <= end; count++) {
    const bytes = yield offset;
    const box = boxAt(bytes, offset, end);
    if (!box) return NaN;
    if (!inMovie && box.type === 'moov') {
      offset = box.begin;
      end = box.end;
      inMovie = true;
    } else if (inMovie && box.type === 'mvhd') {
      return duration(bytes.subarray(box.begin - offset, box.end - offset));
    } else {
      offset = box.end;
    }
  }
  return NaN;
}

function mp4DurationSeconds(buffer) {
  const scanner = scan(buffer.length);
  let step = scanner.next();
  while (!step.done) step = scanner.next(buffer.subarray(step.value));
  return step.value;
}

async function readMovieDuration(size, readRange) {
  const scanner = scan(size);
  let step = scanner.next();
  let start = -1;
  let chunk = Buffer.alloc(0);
  let requests = 0;
  while (!step.done) {
    const offset = step.value;
    if (start + chunk.length < Math.min(offset + 48, size)) {
      if (++requests > 12) return NaN;
      start = offset;
      const end = Math.min(start + 16384, size);
      chunk = await readRange(start, end - 1);
      if (chunk.length !== end - start) return NaN;
    }
    step = scanner.next(chunk.subarray(offset - start));
  }
  return step.value;
}

module.exports = {mp4DurationSeconds, readMovieDuration};
