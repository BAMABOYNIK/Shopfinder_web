'use strict';
// Run from the Monomart web project root. Only local Dart source files change.
const fs=require('node:fs'), path=require('node:path'), crypto=require('node:crypto');
const hash=s=>crypto.createHash('sha256').update(s).digest('hex');
const changes={
  "lib/app/modules/shopkeeper/add_product/add_product_screen.dart": [
    "448950aa14c0eb8b6447af8bdf6599d66f1b0a276f101f975aa0938f49838b33",
    "86d05763d4bae800b421e5c651f51c088d0d9314d9e2ff71d3b395d003c16b5a",
    [
      [
        556,
        557,
        "                child: Image.network(url, webHtmlElementStrategy: WebHtmlElementStrategy.fallback, fit: BoxFit.cover),\n"
      ],
      [
        535,
        536,
        "      child: Image.network(url, webHtmlElementStrategy: WebHtmlElementStrategy.fallback, width: 80, height: 80, fit: BoxFit.cover),\n"
      ],
      [
        16,
        26,
        "class AddProductScreen extends GetView<AddProductController> {\n  const AddProductScreen({super.key});\n"
      ]
    ]
  ],
  "lib/app/routes/app_routes.dart": [
    "7dd0a3f11cf2dbcc1ac97e5cb5f969cf69ce51bbe9a130820d31d564e5bbbe9b",
    "4891647a84b6d8af0e912286d0ee4019b6f8da65801484541f21d559d46c9109",
    [
      [
        161,
        163,
        "      page: () => const AddProductScreen(),\n      binding: AddProductBinding(),\n"
      ]
    ]
  ],
  "lib/app/modules/shopkeeper/add_product/add_product_controller.dart": [
    "ad89405c966b2c795e05211745578c81bc09489a06d48a9669484278ce6ef4c0",
    "9a3adf3ce8a4eb8bbc08096c0c4bc1979ef1717612fe78b2c07f25758b9ca826",
    [
      [
        249,
        250,
        "      final categoryId = selectedCategory.value?['categoryId'];\n      if (categoryId is! String || categoryId.isEmpty) return;\n      _loadCategoryFields(categoryId);\n"
      ],
      [
        228,
        229,
        "      final categories = ShopGlobal.instance.shopCategories ?? const <Map<String, dynamic>>[];\n      selectedCategory.value = categories.firstWhereOrNull(\n"
      ]
    ]
  ],
  "lib/app/modules/shopkeeper/shop_dashboard/shop_dashboard_screen.dart": [
    "ac3116e2620eae5f83bf50a526a00557557f3538721ed83177bcb3c463add7af",
    "aa9118595ccb3f5517d0523eb8c86ceae6c182953958c620ee80617840276f44",
    [
      [
        21005,
        21005,
        "                        if (!controller.isSelectionMode.value && product.hasVideo)\n                          Positioned(\n                            bottom: 6,\n                            right: 6,\n                            child: ProductVideoPreviewButton(product: product),\n                          ),\n"
      ],
      [
        20910,
        20911,
        "                              errorBuilder:\n"
      ],
      [
        20899,
        20901,
        "                              frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(\n"
      ],
      [
        20896,
        20898,
        "                            child: Image.network(\n                              (product.mainImage ?? '').trim(),\n                              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,\n"
      ],
      [
        20685,
        20686,
        "                      errorBuilder:\n"
      ],
      [
        20663,
        20665,
        "                      frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(\n"
      ],
      [
        20660,
        20662,
        "                    child: Image.network(\n                      imageUrl.trim(),\n                      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,\n"
      ],
      [
        20467,
        20468,
        "      errorBuilder: (_, __, ___) => Container(\n"
      ],
      [
        20462,
        20463,
        "      frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(\n"
      ],
      [
        20459,
        20461,
        "    return Image.network(\n      imageUrl.trim(),\n      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,\n"
      ],
      [
        19417,
        19418,
        "import '../../../widgets/product_video_preview_button.dart';\n"
      ]
    ]
  ],
  "lib/app/modules/shopkeeper/product_details_screen/product_details_screen.dart": [
    "e7a75b96a57fff293b4985ebc86c0344b47c5b5eed84810b30b72282917aea71",
    "b92bc5952fcc222bd8aa34ffa37e255a255635dae172f4550ce63b5798044f90",
    [
      [
        741,
        744,
        "                        frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(color: Colors.grey.shade200),\n                        errorBuilder:\n"
      ],
      [
        738,
        740,
        "                      child: Image.network(\n                        images[index].trim(),\n                        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,\n"
      ],
      [
        159,
        160,
        "                          errorBuilder:\n"
      ],
      [
        152,
        154,
        "                          frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : Container(\n"
      ],
      [
        149,
        151,
        "                        return Image.network(\n                          images[index].trim(),\n                          webHtmlElementStrategy: WebHtmlElementStrategy.fallback,\n"
      ],
      [
        116,
        116,
        "        if (widget.product.hasVideo)\n          Center(child: ProductVideoPreviewButton(product: widget.product)),\n"
      ],
      [
        0,
        1,
        "import '../../../widgets/product_video_preview_button.dart';\n"
      ]
    ]
  ]
};
function run(){
  const target=JSON.parse(fs.readFileSync('.firebaserc','utf8')).targets?.['shopapp-cf253']?.hosting?.app;
  if(!target?.includes('monomart') || !fs.existsSync('tool/build_web.ps1'))
    throw Error('Run this from Monomart_Web_Updated, the web project.');
  const plan=[];
  for(const [file,[before,after,edits]] of Object.entries(changes)){
    const raw=fs.readFileSync(file,'utf8');
    const clean=raw.replace(/^\uFEFF/,'').replace(/\r\n/g,'\n');
    if(hash(clean)===after)continue;
    if(hash(clean)!==before)throw Error('Local changes detected in '+file+'. Stopped before writing.');
    const lines=clean.split(/(?<=\n)/);
    for(const [start,end,replacement] of edits)lines.splice(start,end-start,replacement);
    const result=lines.join('');
    if(hash(result)!==after)throw Error('Verification failed for '+file);
    plan.push([file,(raw.startsWith('\uFEFF')?'\uFEFF':'')+(raw.includes('\r\n')?result.replace(/\n/g,'\r\n'):result)]);
  }
  if(!plan.length)return console.log('Product patch already installed.');
  const dir=path.resolve('before-web-products-'+Date.now());
  fs.mkdirSync(dir);
  for(const [f] of plan){
    fs.mkdirSync(path.dirname(path.join(dir,f)),{recursive:true});
    fs.copyFileSync(f,path.join(dir,f));
  }
  console.log('Backup:',dir);
  try{
    for(const [f,s] of plan){
      fs.writeFileSync(f,s);
      if(fs.readFileSync(f,'utf8')!==s)throw Error('Could not verify '+f);
    }
  }catch(e){
    for(const [f] of plan)fs.copyFileSync(path.join(dir,f),f);
    throw e;
  }
  console.log('Product patch installed. No deployment made.');
}
try{run()}catch(e){console.error(e.message);process.exitCode=1}
