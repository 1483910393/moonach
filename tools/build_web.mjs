// Run from the repository root. Use the exact library revision under test.
import { execFileSync } from 'node:child_process'
import { copyFileSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { resolve } from 'node:path'
import { pathToFileURL } from 'node:url'
import assert from 'node:assert/strict'

const out = '_build/playground'
mkdirSync(out, { recursive: true })
execFileSync('moon', ['build', 'cmd/web', '--target', 'js', '--release', '--deny-warn'], {
  stdio: 'inherit',
})
copyFileSync('_build/js/release/build/cmd/web/web.js', out + '/engine.js')
writeFileSync(out + '/package.json', JSON.stringify({ type: 'module' }) + '\n')
const engine = await import(pathToFileURL(resolve(out, 'engine.js')))
const read = (path) => readFileSync(path, 'utf8').replaceAll('\r\n', '\n')
const samples = {
  payroll: read('examples/payroll_ppd.ach'),
  returns: read('examples/return_r01.ach'),
  international: read('tests/corpus/valid/54_iat_outbound_gb.ach'),
  advice: read('tests/corpus/valid/58_adv_credit_advice.ach'),
  broken: read('examples/bad_hash.ach'),
}
for (const [id, sample] of Object.entries(samples)) {
  const summary = JSON.parse(engine.analyze(sample))
  assert.equal(summary.valid, id !== 'broken', id)
  assert.equal(JSON.parse(engine.inspectFile(sample)).batches.length, summary.batch_count)
  const fixed = engine.recalculate(sample)
  if (id !== 'broken') assert.equal(fixed.trimEnd(), sample.trimEnd())
  else
    assert.deepEqual(
      JSON.parse(engine.analyze(fixed)).issues.map((i) => i.code),
      ['ACH032'],
    )
}
assert.equal(JSON.parse(engine.analyze(samples.payroll)).total_credit_cents, 525050)
assert.ok(JSON.parse(engine.analyze('"')).parse_error)

// Derive column spans from the record declarations. A gap, overlap or dropped
// annotation must fail the build rather than mislabel a payment field.
const layouts = {}
for (const name of ['file', 'batch', 'entry', 'addenda']) {
  const source = read('record/' + name + '_records.mbt')
  for (const [, type, body] of source.matchAll(/pub\(all\) struct (\w+) \{([^}]*)\}/g)) {
    const fields = [...body.matchAll(/(\w+) : \w+ \/\/ \[(\d+),(\d+)\)/g)]
    if (!fields.length) continue
    const rows = [['record_type', 0, 1]]
    if (type.startsWith('Addenda')) rows.push(['addenda_type', 1, 3])
    for (const [, key, start, end] of fields) {
      assert.equal(+start, rows.at(-1)[2], type + '.' + key)
      rows.push([key, +start, +end])
    }
    assert.equal(rows.at(-1)[2], 94, type)
    layouts[type] = rows
  }
}
assert.equal(Object.keys(layouts).length, 23)
const version = read('moon.mod').match(/^version = "([^"]+)"/m)[1]
for (const [key, data] of Object.entries({ samples, layouts, version })) {
  writeFileSync(out + '/' + key + '.js', 'export default ' + JSON.stringify(data) + '\n')
}
for (const file of ['index.html', 'app.js', 'style.css', 'mark.svg'])
  copyFileSync('web/' + file, out + '/' + file)
console.log('Built MoonACH ' + version + ' with 23 verified record layouts in ' + out)
