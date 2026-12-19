"""Local integration check. Requires Chromium, Playwright for Python and ffmpeg."""
import functools, http.server, pathlib, shutil, subprocess, tempfile, threading
from playwright.sync_api import sync_playwright

with tempfile.TemporaryDirectory() as folder, sync_playwright() as pw:
    root = pathlib.Path(folder)
    for name in ['media-bridge.js','video-encoder.mjs']:
        shutil.copy(pathlib.Path(__file__).resolve().parents[1]/'web'/name, root/name)
    (root/'index.html').write_text('<script src="media-bridge.js"></script>')
    subprocess.run(['ffmpeg','-loglevel','error','-f','lavfi','-i','testsrc2=size=1280x720:rate=24','-f','lavfi','-i','sine=frequency=440','-t','6','-c:v','libx264','-preset','ultrafast','-crf','10','-c:a','aac',str(root/'clip.mp4')],check=True)
    server = http.server.ThreadingHTTPServer(('127.0.0.1',0),functools.partial(http.server.SimpleHTTPRequestHandler,directory=folder))
    threading.Thread(target=server.serve_forever,daemon=True).start()
    browser = pw.chromium.launch(executable_path=shutil.which('chromium'))
    page = browser.new_page()
    page.goto('http://127.0.0.1:%s/'%server.server_port)
    result = page.evaluate("""async () => {
      const c=document.createElement('canvas'); c.width=2400; c.height=1200;
      const ctx=c.getContext('2d'); ctx.fillStyle='red'; ctx.fillRect(50,50,2300,1100);
      const out={};
      for(const type of ['image/jpeg','image/png']){
        const raw=new Uint8Array(await (await new Promise(r=>c.toBlob(r,type))).arrayBuffer());
        const b=await monomartResize(raw,640,.8);
        const img=await createImageBitmap(new Blob([b]));
        if(img.width!==640||img.height!==320||b.length>=raw.length)throw Error(type);
        ctx.clearRect(0,0,640,320);ctx.drawImage(img,0,0);
        if(type==='image/png'&&ctx.getImageData(0,0,1,1).data[3]!==0)throw Error('alpha');
        out[type]=[raw.length,b.length];
      }
      if(await monomartEncodeVideo(new Uint8Array(1500))!==null) throw Error('small clip');
      const src=new Uint8Array(await (await fetch('clip.mp4')).arrayBuffer());
      if(src.length<=4194304||src.length>25*1024*1024) throw Error('fixture '+src.length);
      const b=await monomartEncodeVideo(src);
      out.video=[src.length,b?.length||'original fallback'];
      if(b){
        const v=document.createElement('video');
        v.src=URL.createObjectURL(new Blob([b],{type:'video/mp4'}));
        await new Promise((r,j)=>{v.onloadedmetadata=r; v.onerror=()=>j(Error('playback'))});
        if(b.length>=src.length||Math.abs(v.duration-6)>.25||!v.videoWidth)throw Error('metadata');
      }
      return out;
    }""")
    print(result)
    browser.close()
    server.shutdown()
