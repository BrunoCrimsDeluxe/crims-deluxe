const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'../..');
const input=process.argv[2]||path.resolve(root,'../01_ANTES/index.html');
let h=fs.readFileSync(input,'utf8');
const js=fs.readFileSync(__dirname+'/lote231.js','utf8').trim(),css=fs.readFileSync(__dirname+'/lote231.css','utf8').trim();
function one(a,b){const i=h.indexOf(a);if(i<0||h.indexOf(a,i+a.length)>=0)throw Error('Expected exactly one '+a.slice(0,100));h=h.slice(0,i)+b+h.slice(i+a.length)}
one('<title>Crims Deluxe 3 · v230</title>','<title>Crims Deluxe 3 · v231</title>');
one('L43_VER="v230"','L43_VER="v231"');
h=h.replaceAll('l214ver=230','l214ver=231');
one('const b=l224Account(raw,account);const r=fn();l224Record(raw,account,b,l224Account(raw,account));return r','l231Before(raw);const b=l224Account(raw,account);const r=fn();l224Record(raw,account,b,l224Account(raw,account));return r');
one('if(typeof u==="string"&&/^\\d{1,160}$/.test(u)){let v=l224Dec(BigInt(u),12);if(Number(v)===Number(cc))return v}','if(typeof u==="string"&&/^\\d{1,160}$/.test(u))return l224Dec(BigInt(u),12)');
one('if(raw!==null&&Number(l214Decimal(raw))===mirror)return raw;','if(raw!==null){if(Number(l214Decimal(raw))!==mirror)G.cc=Number(l214Decimal(raw));return raw;}');
one('if(/CD3_SAVE_CONFLICT|CD3_ECONOMY_REVIEW|CD3_LOCAL_REVIEW|CD3_UPDATE_REQUIRED/i.test(L43.msg))','if(/CD3_SAVE_CONFLICT|CD3_ECONOMY_REVIEW|CD3_LOCAL_REVIEW|CD3_UPDATE_REQUIRED|CD3_L231_BLOCKED/i.test(L43.msg))');
const i=h.lastIndexOf('</script>');if(i<0)throw Error('No final script');h=h.slice(0,i)+'\n'+js+'\n'+h.slice(i);
one('</head>','<style>\n'+css+'\n</style>\n</head>');
fs.writeFileSync(root+'/index.html',h);
console.log('Built v231',Buffer.byteLength(h));
