const fs = require('node:fs'),
  { execFileSync } = require('node:child_process')
const env = require('node:util').parseEnv(
  fs.readFileSync('.env.loadtest', 'utf8'),
)
const id = env.PROJECT_REF
function guard() {
  if (
    ['tgpdexoitemmpruepgyt', 'tmqhncduzlavgqoyjcmn'].includes(
      env.PROJECT_REF,
    ) ||
    !['kazmo-loadtest-20261229', 'kazmo-loadtest-20261229-b'].includes(id) ||
    env.API_URL !==
      (id.endsWith('-b')
        ? 'http://127.0.0.1:58331'
        : 'http://127.0.0.1:58321') ||
    !env.PASSWORD
  )
    throw Error('Local target required')
}
function sql(input) {
  guard()
  return execFileSync(
    'wsl.exe',
    [
      '-d',
      'PlaySpotAcceptance20261030',
      '-u',
      'root',
      '--',
      'docker',
      '-H',
      'unix:///run/playspot-docker.sock',
      'exec',
      '-i',
      'supabase_db_' + id,
      'psql',
      '-XqAt',
      '-v',
      'ON_ERROR_STOP=1',
      '-U',
      'postgres',
      '-d',
      'postgres',
    ],
    { input, encoding: 'utf8' },
  ).trim()
}
guard()
function verifyLocalDatabase() {
  guard()
  const ready = sql(
    "select current_setting('playspot.local_dev_marker',true)='1' and current_database()='postgres'",
  )
  if (ready !== 't') throw Error('Missing local database marker')
}
Object.freeze(env)
module.exports = { env, guard, sql, id, verifyLocalDatabase }
