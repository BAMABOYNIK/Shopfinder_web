// Reads the MOV/MP4 'moov/mvhd' movie-header timescale and duration.
// We do not trust a user-supplied duration or file extension.
function mp4DurationSeconds(buffer) {
  function boxes(start, end) {
    const result = [];
    let offset = start;
    while (offset + 8 <= end) {
      let size = buffer.readUInt32BE(offset);
      const type = buffer.toString('ascii', offset + 4, offset + 8);
      let header = 8;
      if (size === 1) {
        if (offset + 16 > end) break;
        const wide = buffer.readBigUInt64BE(offset + 8);
        if (wide > BigInt(Number.MAX_SAFE_INTEGER)) break;
        size = Number(wide);
        header = 16;
      } else if (size === 0) { size = end - offset; }
      if (size < header || offset + size > end) break;
      result.push({type, begin: offset + header, end: offset + size});
      offset += size;
    }
    return result;
  }
  const moov = boxes(0, buffer.length).find((box) => box.type === 'moov');
  if (!moov) return NaN;
  const mvhd = boxes(moov.begin, moov.end).find((box) => box.type === 'mvhd');
  if (!mvhd || mvhd.begin + 1 > mvhd.end) return NaN;
  const v = buffer.readUInt8(mvhd.begin);
  const cursor = mvhd.begin + (v === 1 ? 20 : 12);
  if (cursor + (v === 1 ? 12 : 8) > mvhd.end) return NaN;
  const timescale = buffer.readUInt32BE(cursor);
  const duration = v === 1
    ? Number(buffer.readBigUInt64BE(cursor + 4))
    : buffer.readUInt32BE(cursor + 4);
  return timescale ? duration / timescale : NaN;
}

module.exports = {mp4DurationSeconds};
