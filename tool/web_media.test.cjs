const test = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const source = fs.readFileSync(__dirname + '/../web/media-bridge.js', 'utf8');
function mock(size=1200){
  const canvas = {
    getContext(){return {drawImage(){}};},
    toBlob(done,type){this.type=type;done(new Blob([new Uint8Array(size)]));}
  };
  const ctx={Blob,Uint8Array,document:{createElement:()=>canvas},
    createImageBitmap: async()=>({width:2400,height:1200,close(){canvas.closed=true;}})};
  ctx.window=ctx;
  vm.runInNewContext(source,ctx);
  return {ctx,canvas};
}
for(const [type,bytes] of [['image/png',[137,80,78,71]],['image/jpeg',[255,216]]]){
  test(type+' maintains aspect ratio, format and releases bitmap',async()=>{
    const {ctx,canvas}=mock();
    const image=new Uint8Array(8000);image.set(bytes);
    assert.equal((await ctx.monomartResize(image,640,.8)).length,1200);
    assert.deepEqual([canvas.type,canvas.width,canvas.height,canvas.closed],[type,640,320,true]);
  });
}
test('retain input if conversion expands image or format is unknown', async()=>{
  const {ctx}=mock(9000);
  const image=new Uint8Array(8000);
  assert.equal(await ctx.monomartResize(image,640,.8),null);
  image.set([255,216]);
  assert.equal(await ctx.monomartResize(image,640,.8),null);
});
test('avoid video conversion without WebCodecs or for small videos',async()=>{
  const {ctx}=mock();
  assert.equal(await ctx.monomartEncodeVideo(new Uint8Array(5000000)),null);
  ctx.VideoEncoder=ctx.VideoDecoder=class {};
  assert.equal(await ctx.monomartEncodeVideo(new Uint8Array(1024)),null);
});
