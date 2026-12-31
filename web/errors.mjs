// Solo mensajes propios, nunca cuerpos de proveedores, cabeceras ni excepciones del sistema.
export class ImportError extends Error {
  constructor(message,status=400) {
    super(message)
    this.status=status
  }
}
