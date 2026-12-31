// Compilación sin dependencias para el formato Worker ESM de ChatGPT Sites.
import {mkdir,readFile,writeFile,readdir} from 'node:fs/promises'
import {dirname,join,posix} from 'node:path'
import {fileURLToPath,pathToFileURL} from 'node:url'
import {Script} from 'node:vm'

const root=dirname(dirname(fileURLToPath(import.meta.url)))
const read=file=>readFile(join(root,file),'utf8')
const common=['web/errors.mjs','web/rotation.mjs','web/logs.mjs']
const client=[...common,'web/specs.mjs','web/demo.mjs','web/connection.mjs','web/app.mjs']
const server=[...common,'web/api.mjs','web/reader.mjs','server/oauth.mjs','server/handler.mjs','sites/worker.mjs']

// Solo módulos del proyecto y declaraciones con nombres, en orden de dependencia.
// Una importación nueva fuera de la lista debe detener la compilación.
async function bundle(files) {
  const sources=[]
  const loaded=new Map()
  for (const file of files) {
    const source=await read(file)
    const names=new Set()
    const code=source.replace(/^import \{([\w, ]+)\} from '([^']+)'$/gm,(_,bindings,path)=>{
      const dependency=posix.join(posix.dirname(file),path)
      for (const name of bindings.split(',')) {
        if (!loaded.get(dependency)?.has(name.trim())) throw new Error('Dependencia no incluida en '+file+': '+path)
      }
      return ''
    }).replace(/^export ((?:async )?(?:function|class|const) (\w+))/gm,(_,decl,name)=>{
      names.add(name)
      return decl
    })
    loaded.set(file,names)
    sources.push(code)
  }
  const code=sources.join('\n')
  new Script(code)
  return code
}

export async function buildSites(outDir,{hosting=false}={}) {
  const assets={
    'index.html':await read('web/index.html'),
    'style.css':await read('web/style.css'),
    'app.mjs':await bundle(client)
  }
  const source=await bundle(server)+'\nexport default createWorker('+JSON.stringify(assets)+')\n'
  const worker=await import('data:text/javascript;base64,'+Buffer.from(source).toString('base64'))
  if (typeof worker.default?.fetch!=='function') throw new Error('El Worker no exporta fetch.')
  let manifest
  if (hosting) {
    manifest=JSON.parse(await read('.openai/hosting.json'))
    if (typeof manifest.project_id!=='string' || !manifest.project_id.trim() || manifest.static!=null) {
      throw new Error('Se necesita el identificador de un Site registrado en modo Worker.')
    }
  }
  // Evitar mezclar una compilación anterior de otra aplicación con este Worker.
  await mkdir(join(outDir,'server'),{recursive:true})
  const allowed=['server','server/index.js']
  if (hosting) allowed.push('.openai','.openai/hosting.json')
  for (const entry of await readdir(outDir,{recursive:true})) {
    if (!allowed.includes(entry)) throw new Error('Contenido inesperado en la salida de Sites: '+entry)
  }
  await writeFile(join(outDir,'server/index.js'),source)
  if (hosting) {
    await mkdir(join(outDir,'.openai'),{recursive:true})
    await writeFile(join(outDir,'.openai/hosting.json'),JSON.stringify(manifest,null,2)+'\n')
  }
}

if (process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href) {
  const hosting=process.argv.includes('--hosting')
  await buildSites(join(root,hosting?'dist':'releases/sites'),{hosting})
  console.log(hosting?'Worker y manifiesto preparados en dist/.':'Worker local validado en releases/sites/server/index.js')
}
