const esbuild=require('esbuild');
esbuild.buildSync({entryPoints:[__dirname+'/video.mjs'],outfile:__dirname+'/../../web/video-encoder.mjs',
 bundle:true,minify:true,format:'esm',target:'es2022',platform:'browser',
 banner:{js:'/* Mediabunny 1.66.8, MPL-2.0. License: mediabunny-license.txt. Source: https://registry.npmjs.org/mediabunny/-/mediabunny-1.66.8.tgz */'}});
