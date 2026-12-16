import { createServer } from 'node:http'
import { readFileSync, statSync } from 'node:fs'
import { extname, resolve, sep } from 'node:path'

const root = resolve('dist')
const mime = { '.svg':'image/svg+xml', '.webp':'image/webp', '.woff2':'font/woff2', '.css':'text/css',
  '.js':'text/javascript', '.html':'text/html', '.xml':'application/xml' }
createServer((req, res) => {
  try {
    const path = new URL(req.url, 'http://localhost').pathname
    let file = resolve(root, '.' + path)
    if (file !== root && !file.startsWith(root + sep)) throw Error()
    if (statSync(file).isDirectory()) {
      if (!path.endsWith('/')) {
        res.writeHead(301, { Location: path + '/' })
        return res.end()
      }
      file += '/index.html'
    }
    const data = readFileSync(file)
    res.writeHead(200, { 'Content-Type': mime[extname(file)] || 'text/plain' })
    res.end(data)
  } catch {
    res.writeHead(404, { 'Content-Type':'text/html' })
    res.end(readFileSync(root + '/404.html'))
  }
}).listen(4173,'127.0.0.1', () => console.log('Preview at http://127.0.0.1:4173/'))
