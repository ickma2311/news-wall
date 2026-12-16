// Convert Natural Earth land polygons into a single-channel geographic lookup table.
// Run "node tools/land.mjs path/to/ne_110m_land.geojson" to regenerate it.
import { readFileSync, writeFileSync } from 'node:fs'
const {features} = JSON.parse(readFileSync(process.argv[2], 'utf8'))
const width = 2048, height = width / 2
const land = Buffer.alloc(width * height)
for (const {geometry} of features) {
  if (geometry.type !== 'Polygon') throw new Error('Expected 110m land polygons')
  const rows = Array.from({length:height}, () => [])
  for (const ring of geometry.coordinates) {
    for (let i = 1; i < ring.length; i++) {
      const [x1,y1] = ring[i-1], [x2,y2] = ring[i]
      const start = (90 - Math.max(y1,y2)) * height / 180
      const end = (90 - Math.min(y1,y2)) * height / 180
      for (let y = Math.ceil(start - .5); y + .5 < end; y++) {
        const lat = 90 - (y + .5) * 180 / height
        const lon = x1 + (lat - y1) * (x2 - x1) / (y2 - y1)
        rows[y].push(Math.round((lon + 180) * width / 360))
      }
    }
  }
  rows.forEach((row,y) => {
    row.sort((a,b) => a-b)
    for (let i = 0; i < row.length; i += 2) land.fill(255, y*width+row[i], y*width+row[i+1])
  })
}
writeFileSync(new URL('../data/land.bin', import.meta.url), land)
