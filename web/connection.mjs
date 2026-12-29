// Adaptador de la demostración. El ejemplo nunca realiza solicitudes externas.
export const access='Vista previa sin conexión. Puedes comprobar un enlace o practicar con el ejemplo ficticio.'
export const privacy='El ejemplo no incluye identificadores reales.'
export async function openReport() {
  throw new Error('El formato del enlace es válido. El acceso a informes reales todavía no está conectado.')
}
export const readCasts=openReport
export function header(code,selection,demo) {
  if (!demo) throw new Error('Selecciona el ejemplo para generar un código de prueba.')
  return {spec:selection.spec,code:'LogRotationShare',fight:1,source:1}
}
