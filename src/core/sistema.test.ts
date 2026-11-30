import { test } from 'node:test'
import assert from 'node:assert/strict'
import { sistema } from './sistema.ts'

test('sistema: la factory entrega la implementación de cada sistema operativo', () => {
  const [file, args] = sistema('win32').comando('claude', ['/perfil'])
  assert.match(file, /cmd\.exe$/i)
  assert.deepEqual(args, ['/c', 'claude', '/perfil'])
  for (const p of ['darwin', 'linux', 'freebsd'] as const) assert.deepEqual(sistema(p).comando('claude', ['/perfil']), ['claude', ['/perfil']])
  assert.ok(sistema('win32').navegadores.every((n) => n.endsWith('.exe')))
  assert.ok(sistema('darwin').navegadores[0].startsWith('/Applications/'))
  assert.equal(sistema('freebsd'), sistema('linux')) // los demás Unix usan la de Linux
  assert.equal(sistema(), sistema(process.platform))
  assert.equal(sistema('win32').path('C:/a;C:/b'), 'C:/a;C:/b')
  if (process.platform !== 'win32') assert.ok(sistema().path('/usr/bin:/bin').split(':').length >= 2) // el de la shell o el de respaldo
})
