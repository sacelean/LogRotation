// Genera una copia autónoma del ejemplo sin credenciales ni tráfico de red.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs'
import {Script} from 'node:vm'
const read=name=>readFileSync(new URL('../web/'+name,import.meta.url),'utf8')
const modules=['rotation','logs','specs','demo','app']
const adapter=`
const access='Demostración sin conexión. Puedes comprobar el formato de un enlace y probar una rotación ficticia.'
const privacy='Sin identificadores reales.'
async function openReport(){throw new Error('Enlace válido. Esta demostración solo usa el ejemplo ficticio.')}
const readCasts=openReport
const header=(_,s)=>({spec:s.spec,code:'LogRotationShare',fight:1,source:1})
`
const script='(()=>{\n'+adapter+modules.map(name=>read(name+'.mjs')
  .replace(/^import .*$/gm,'').replace(/^export /gm,'')).join('\n')+'\n})()'
new Script(script)
const html=read('index.html').replace(/<link rel="stylesheet".*?>/,()=>'<style>'+read('style.css')+'</style>')
  .replace(/<script type="module".*?<\/script>/,'')
  .replace('Abrir informe →','Comprobar enlace →')
  .replace('</body>',()=>'<script>'+script+'</script></body>')
mkdirSync('releases',{recursive:true})
writeFileSync('releases/LogRotation-0.8.0-demo.html',html)
