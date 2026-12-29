const test = require('node:test')
const assert = require('node:assert/strict')
const { readFileSync } = require('node:fs')
const { runInNewContext } = require('node:vm')

// Exercise the actual loader without touching a real .env or opening sockets.
function load(ref, url) {
  const source = readFileSync(__dirname + '/local.cjs', 'utf8')
  return runInNewContext(source, {
    module: {},
    require(name) {
      if (name === 'node:fs')
        return {
          readFileSync: () =>
            'PROJECT_REF=' + ref + '\nAPI_URL=' + url + '\nPASSWORD=fixture',
        }
      if (name === 'node:util') return require(name)
      if (name === 'node:child_process')
        return { execFileSync: () => assert.fail('unexpected process') }
      throw Error(name)
    },
  })
}

test('deny both hosted refs, unknown refs, wrong port and lookalikes', () => {
  const a = 'kazmo-loadtest-20261229'
  const url = 'http://127.0.0.1:58321'
  for (const ref of [
    'tgpdexoitemmpruepgyt',
    'tmqhncduzlavgqoyjcmn',
    'unknown',
    a + '-b',
  ]) {
    assert.throws(() => load(ref, url), /Local target required/)
  }
  for (const other of [
    url + '@example.org',
    url + '/rest',
    'https://example.org',
    'http://localhost:58321',
  ]) {
    assert.throws(() => load(a, other), /Local target required/)
  }
  assert.doesNotThrow(() => load(a, url))
  assert.doesNotThrow(() => load(a + '-b', 'http://127.0.0.1:58331'))
})
