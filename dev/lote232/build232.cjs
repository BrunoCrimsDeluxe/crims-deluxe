const fs=require("node:fs"),path=require("node:path");
const root=path.resolve(__dirname,"../.."),input=process.argv[2]||path.resolve(root,"../01_ANTES/index.html");let h=fs.readFileSync(input,"utf8");
function one(a,b){const i=h.indexOf(a);if(i<0||h.indexOf(a,i+a.length)>=0)throw Error("expected one: "+a.slice(0,150));h=h.slice(0,i)+b+h.slice(i+a.length)}
one("<title>Crims Deluxe 3 · v231</title>","<title>Crims Deluxe 3 · v232</title>");one('L43_VER="v231"','L43_VER="v232"');h=h.replaceAll("l214ver=231","l214ver=232");
const js=fs.readFileSync(__dirname+"/lote232.js","utf8").trim(),css=fs.readFileSync(__dirname+"/lote232.css","utf8").trim();
const i=h.lastIndexOf("</script>");if(i<0)throw Error("no final script");h=h.slice(0,i)+"\n"+js+"\n"+h.slice(i);
one("</head>","<style>\n"+css+"\n</style>\n</head>");fs.writeFileSync(root+"/index.html",h);console.log("Built v232 "+Buffer.byteLength(h));
