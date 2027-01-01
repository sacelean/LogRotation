import {parseLink,encode,interval} from './rotation.mjs'
import {specs} from './specs.mjs'
import {example} from './demo.mjs'
import {fetchReport,loadSteps} from './logs.mjs'
import {openReport,readCasts,access,privacy} from './connection.mjs'

const $ = id => document.getElementById(id)
const pages = ['intro','fight','review']
const text = (id,value) => { $(id).textContent=value }
const seconds = t => String(t/1000)
const clock = t => (t<0?'−':'')+Math.floor(Math.abs(t)/60000)+':'+(Math.abs(t)%60000/1000).toFixed(3).padStart(6,'0')
const targets = {B:'JEFE',A:'ADD',S:'Propio',F:'Aliado',X:'Sin identificar'}
const groups = [['R','Principal'],['U','Utilidad'],['I','Objeto'],['-','Excluir']]
const difficulties = {1:'Buscador',3:'Normal',4:'Heroico',5:'Mítico'}
const pageSize=25
let report,link,demo,pull,selection,data,page,busy
const rules=new Map()
if (document.documentElement?.hasAttribute('data-demo-only')) {
  $('open').hidden=true
  $('sample').className='primary'
  text('availability','Warcraft Logs aún no está configurado. Puedes generar un LR1 con datos ficticios.')
} else text('access',access)
function element(tag,value,cls) {
  const node=document.createElement(tag)
  if (value!=null) node.textContent=value
  if (cls) node.className=cls
  return node
}
function options(select,items,value) {
  select.replaceChildren(...items.map(([id,label])=>new Option(label,id)))
  if (items.some(([id])=>id===value)) select.value=String(value)
}
function message(value,error=false) {
  text('status',value)
  $('status').classList.toggle('error',error)
}
function show(id) {
  const index=pages.indexOf(id)
  pages.forEach((name,i)=>{
    $(name).hidden=name!==id
    const li=document.querySelectorAll('nav li')[i]
    if (i===index) li.setAttribute('aria-current','step')
    else li.removeAttribute('aria-current')
  })
  message('')
  window.scrollTo(0,0)
}
async function request(action) {
  if (busy) return
  busy=true
  const panel=document.querySelector('main section:not([hidden])')
  panel.inert=true
  message('Leyendo el informe…')
  try { await action() }
  catch (error) {
    message(error.message,true)
    $('status').scrollIntoView({block:'nearest'})
  } finally { panel.inert=false; busy=false }
}
async function open(sample) {
  link=sample ? {code:'DemoLogRotation1',fight:2,source:11} : parseLink($('link').value)
  demo=sample || link.code==='DemoLogRotation1'
  report=demo ? await fetchReport(example,link.code) : await openReport(link.code)
  const fights=report.fights
  const selected=link.fight==='last'?fights.at(-1):fights.find(f=>f.id===link.fight)
  const bosses=new Map(fights.map(f=>[f.boss,f.name]))
  options($('boss'),[...bosses],selected?.boss)
  for (const n of document.querySelectorAll('.report')) n.textContent=report.title
  $('pre').value=sample?'3':'0'
  setBoss(selected?.id)
  show('fight')
  if (link.fight && !selected) message('No se encontró el pull del enlace. Elige otro combate.',true)
}
function setBoss(id) {
  const fights=report.fights.filter(f=>f.boss===+$('boss').value)
  options($('pull'),fights.map(f=>[f.id,'#'+f.id+' · '+(difficulties[f.difficulty]||'Jefe')+' · '+
    (f.kill?'Victoria':'Intento')+' · '+seconds(f.endTime-f.startTime)+' s']),id)
  setPull()
}
function setPull() {
  pull=report.fights.find(f=>f.id===+$('pull').value)
  const players=pull.players.map(p=>[p.id,p.name+' · '+p.id])
  options($('player'),[['','Elige jugador'],...players],link.source)
  $('player').required=true
  setPlayer()
  const duration=pull.endTime-pull.startTime
  const from=Math.max(0,(link.start??pull.startTime)-pull.startTime)
  const to=Math.min(duration,(link.end??pull.endTime)-pull.startTime)
  const clip=from<to && (from>0 || to<duration)
  $('length').value=clip?'-1':'0'
  $('from').value=seconds(clip?from:0)
  $('to').value=seconds(clip?to:duration)
  $('to').max=seconds(duration)
  $('from').max=seconds(duration-1)
  if (link.start!=null && link.start<pull.startTime && link.start>=pull.startTime-60000)
    $('pre').value=seconds(pull.startTime-link.start)
  describeRange()
}
function setPlayer() {
  const player=pull.players.find(p=>p.id===+$('player').value)
  const {options:items,selected}=specs(player)
  options($('spec'),[['','Selecciona especialización'],...items],selected)
  $('spec').disabled=!player
  text('hint',!pull.players.length?'No hay jugadores disponibles para este pull.':
    !player?'Selecciona un participante del combate.':selected?'Comprueba la especialización antes de continuar.':
    'No se ha podido identificar la especialización. Elígela manualmente.')
}
function times() {
  const duration=pull.endTime-pull.startTime
  const length=+$('length').value
  const from=length===-1?Math.round($('from').valueAsNumber*1000):0
  const to=length===-1?Math.round($('to').valueAsNumber*1000):length?Math.min(duration,length*1000):duration
  const prepull=from?0:Math.round($('pre').valueAsNumber*1000)
  return {from,to,prepull}
}
function describeRange() {
  const custom=$('length').value==='-1'
  for (const el of document.querySelectorAll('.custom')) {
    el.hidden=!custom
    el.querySelector('input').disabled=!custom
  }
  const {from,to}=times()
  $('pre').disabled=from>0
  text('range','Duración del pull · '+seconds(pull.endTime-pull.startTime)+' s. El segundo 0 siempre es el inicio del combate.'+
    (from>0?' El recorte conserva los tiempos originales y no incluye prepull.':'')+
    (to<pull.endTime-pull.startTime?' El instante final queda fuera.':''))
}
async function review() {
  selection={fight:pull.id, source:+$('player').value, spec:+$('spec').value, ...times()}
  interval(pull,selection.from,selection.to,selection.prepull)
  data=demo?await loadSteps(example,report,selection):await readCasts(link.code,selection)
  const player=pull.players.find(p=>p.id===selection.source)
  text('context',pull.name+' · Pull '+pull.id+' · '+player.name+' · '+$('spec').selectedOptions[0].text+
    ' · '+seconds(data.start)+' a '+seconds(data.end)+' s desde el pull')
  const original=$('original')
  original.hidden=demo
  if (demo) original.removeAttribute('href')
  else original.href='https://www.warcraftlogs.com/reports/'+link.code+'?fight='+pull.id+'&source='+selection.source
  text('privacy',demo?'Ejemplo ficticio · Código de práctica sin identificadores reales.':privacy)
  rules.clear()
  $('filter').value='4'
  $('flagged').checked=false
  const skills=new Map()
  for (const s of data.steps) {
    s.use=true
    rules.set(s.id,'R')
    skills.set(s.id,s.name)
  }
  const list=$('skills')
  list.replaceChildren()
  for (const [id,name] of skills) {
    const row=element('label',name+' · '+id,'skill')
    const group=element('select')
    options(group,groups,'R')
    group.onchange=()=>{ rules.set(id,group.value); page=0; render() }
    row.append(group)
    list.append(row)
  }
  const count=key=>data.steps.filter(s=>s[key]).length
  text('flags',count('duplicate')+' posibles duplicados · '+count('automatic')+' efectos señalados por el registro · '+
    count('simultaneous')+' pasos simultáneos · '+data.skipped+' sin ID válido. Revisa los efectos automáticos, el registro no siempre los identifica.')
  page=0
  render()
  show('review')
}
function output() {
  const steps=data.steps.filter(s=>s.use && rules.get(s.id)!=='-').map(s=>({...s,group:rules.get(s.id)}))
  text('summary',steps.length+' de '+data.steps.length+' pasos en el código')
  $('lr').value=''
  $('copy').disabled=true
  try {
    $('lr').value=encode(selection,steps)
    $('copy').disabled=false
    text('result',steps.some(s=>s.group==='R') ? $('lr').value.length+' caracteres' :
      'Sin pasos principales. Selecciona Todo al importar en WoW.')
  } catch (e) { text('result',e.message) }
}
function render() {
  output()
  const view=+$('filter').value
  const steps=data.steps.filter(s=>{
    const group=rules.get(s.id)
    return (view===4 || group==='R' || (group==='U' && view===2) || (group==='I' && view===3)) &&
      (!$('flagged').checked || s.automatic || s.duplicate || s.simultaneous)
  })
  const total=Math.max(1,Math.ceil(steps.length/pageSize))
  page=Math.min(total-1,Math.max(page,0))
  $('prev').disabled=!page
  $('next').disabled=page===total-1
  text('page',(page+1)+' / '+total)
  text('shown',steps.filter(s=>s.use && rules.get(s.id)!=='-').length+' pasos activos en esta vista. La vista previa no cambia el código.')
  const body=$('rows')
  body.replaceChildren()
  for (const s of steps.slice(page*pageSize,(page+1)*pageSize)) {
    const row=element('tr')
    const check=element('input')
    check.type='checkbox'
    check.disabled=rules.get(s.id)==='-'
    check.checked=s.use && !check.disabled
    check.setAttribute('aria-label','Incluir '+s.name+' '+clock(s.time))
    check.onchange=()=>{s.use=check.checked;render()}
    row.classList.toggle('off',!check.checked)
    const cell=element('td')
    cell.append(check)
    const ability=element('td',s.name)
    const notes=[s.automatic?'Posible efecto':'',s.duplicate?'Posible duplicado':'',s.simultaneous?'Simultáneo':''].filter(Boolean)
    ability.append(element('small',s.id+' · '+groups.find(g=>g[0]===rules.get(s.id))[1]))
    if (notes.length) ability.append(element('small',notes.join(' · '),'warning'))
    const target=element('td')
    const picker=element('select')
    picker.setAttribute('aria-label','Objetivo de '+s.name+' '+clock(s.time))
    options(picker,Object.entries(targets),s.target)
    picker.className='tag '+s.target
    picker.onchange=()=>{s.target=picker.value;picker.className='tag '+s.target;output()}
    target.append(picker)
    if (s.targetName) target.append(element('small',s.targetName))
    row.append(cell,element('td',clock(s.time)),ability,target,element('td',s.duration?seconds(s.duration)+' s':'—'))
    body.append(row)
  }
}
$('open').onsubmit=e=>{e.preventDefault();return request(()=>open(false))}
$('sample').onclick=()=>request(()=>open(true))
$('boss').onchange=()=>setBoss()
$('pull').onchange=setPull
$('player').onchange=setPlayer
for (const id of ['from','to','length']) $(id).oninput=describeRange
$('select').onsubmit=e=>{e.preventDefault();return request(review)}
document.querySelector('.back').onclick=()=>show('intro')
$('edit').onclick=()=>show('fight')
$('prev').onclick=()=>{page--;render()}
$('next').onclick=()=>{page++;render()}
$('all').onclick=()=>{
  for (const s of data.steps) { s.use=true; if (rules.get(s.id)==='-') rules.set(s.id,'R') }
  for (const select of $('skills').querySelectorAll('select')) if (select.value==='-') select.value='R'
  render()
}
for (const id of ['filter','flagged']) $(id).onchange=()=>{page=0;render()}
$('copy').onclick=async()=>{
  try { await navigator.clipboard.writeText($('lr').value);text('result','Código copiado') }
  catch { $('lr').focus();$('lr').select();text('result','Código seleccionado. Usa ⌘C o Ctrl+C.') }
}
show('intro')
