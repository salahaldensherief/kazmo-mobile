const { env, guard, sql, id, verifyLocalDatabase } = require('../local.cjs')
const { createClient } = require('@supabase/supabase-js')
const fs = require('fs')
async function run() {
  verifyLocalDatabase()
  const count = Number(process.env.USERS || 200)
  if (!Number.isInteger(count) || count < 1 || count > 200)
    throw Error('USERS 1..200')
  const admin = createClient(env.API_URL, env.SERVICE_ROLE_KEY, {
    auth: { persistSession: false, autoRefreshToken: false },
  }).auth.admin
  const { data, error } = await admin.listUsers({ perPage: 1000 })
  if (error) throw Error('admin list ' + error.status)
  const ids = []
  for (let i = 0; i < count + 5; i++) {
    const email = 'vu' + i + '@kazmo-loadtest.test'
    let u = data.users.find((x) => x.email === email)
    if (!u) {
      guard()
      const r = await admin.createUser({
        email,
        password: env.PASSWORD,
        email_confirm: true,
        app_metadata: { fixture: id },
        user_metadata: { full_name: 'Player ' + i },
      })
      if (r.error)
        throw Error('create ' + i + ' ' + r.error.status + ' ' + r.error.code)
      u = r.data.user
    }
    if (u.app_metadata.fixture !== id || !/^[-a-f0-9]{36}$/.test(u.id))
      throw Error('foreign account')
    ids.push(u.id)
  }
  sql(
    "BEGIN; SET LOCAL loadtest.fixture='" +
      id +
      "'; CREATE TEMP TABLE actors(n int primary key,uid uuid); INSERT INTO actors VALUES " +
      ids.map((u, i) => '(' + i + ",'" + u + "')").join(',') +
      ';\n' +
      fs.readFileSync('seed/seed.sql', 'utf8') +
      '\nCOMMIT;',
  )
  console.log('Seeded', ids.length)
}
run().catch((e) => {
  console.error(e.message.slice(0, 140))
  process.exitCode = 1
})
