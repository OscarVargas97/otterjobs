// Lo que cambia según el sistema operativo, en un solo lugar: sistema() (factory) entrega la implementación de
// Windows, macOS o Linux, y el resto del código no pregunta por process.platform.
import { execFileSync } from 'node:child_process'
import { join } from 'node:path'

export interface Sistema {
  /** Archivo y argumentos para lanzar `cmd` en un pseudoterminal. */
  comando(cmd: string, args: string[]): [string, string[]]
  /** Descomprime un .zip en `destino`; lanza si la herramienta del sistema falta o falla. */
  descomprimir(zip: string, destino: string): void
  /** Rutas habituales de Edge o Chrome, para el PDF del CV. */
  navegadores: string[]
}

const directo = (cmd: string, args: string[]): [string, string[]] => [cmd, args]
const tar = (bin: string, zip: string, destino: string) => execFileSync(bin, ['-xf', zip, '-C', destino], { stdio: 'ignore' })

// shortcut (descomprimir): usa el tar del sistema (bsdtar en Windows 10+ y macOS) o unzip en Linux; si falta, la persona elige los CSV sueltos.
const windows: Sistema = {
  // Pasa por cmd.exe para encontrar tanto claude.exe como el claude.cmd de npm.
  comando: (cmd, args) => [process.env.ComSpec ?? 'cmd.exe', ['/c', cmd, ...args]],
  descomprimir: (zip, destino) => tar(join(process.env.SystemRoot ?? 'C:/Windows', 'System32', 'tar.exe'), zip, destino),
  navegadores: [
    'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
    'C:/Program Files/Microsoft/Edge/Application/msedge.exe',
    'C:/Program Files/Google/Chrome/Application/chrome.exe'
  ]
}

const macos: Sistema = {
  comando: directo,
  descomprimir: (zip, destino) => tar('tar', zip, destino),
  navegadores: ['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome']
}

const linux: Sistema = {
  comando: directo,
  descomprimir: (zip, destino) => execFileSync('unzip', ['-oq', zip, '-d', destino], { stdio: 'ignore' }),
  navegadores: ['/usr/bin/google-chrome', '/usr/bin/chromium', '/usr/bin/microsoft-edge']
}

/** La implementación del sistema donde corre (u otro, para las pruebas). Los demás Unix usan la de Linux. */
export function sistema(plataforma: NodeJS.Platform = process.platform): Sistema {
  return plataforma === 'win32' ? windows : plataforma === 'darwin' ? macos : linux
}
