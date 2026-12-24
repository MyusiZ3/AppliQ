import { readFile } from 'node:fs/promises'
import { resolve } from 'node:path'
import { fileURLToPath } from 'node:url'
import react from '@vitejs/plugin-react'
import { defineConfig, loadEnv, type Plugin } from 'vite'

const repo = fileURLToPath(new URL('../', import.meta.url))

const landingTypes: Record<string, string> = {
  html: 'text/html; charset=utf-8',
  ico: 'image/x-icon',
  png: 'image/png',
  webp: 'image/webp',
  webmanifest: 'application/manifest+json',
  txt: 'text/plain; charset=utf-8',
  xml: 'application/xml',
}

function landingPage(): Plugin {
  return {
    name: 'appliq-landing',
    configureServer(server) {
      server.middlewares.use(async (request, response, next) => {
        if (request.method !== 'GET' && request.method !== 'HEAD') return next()

        const path = request.url?.split('?')[0]
        const filename = path === '/' ? '/index.html' : path
        // Serve only the landing site's files and let Vite handle /app/.
        if (!filename || !/^\/(?:[\w-]+\/)*[\w-]+\.[\w]+$/.test(filename)) return next()
        if (filename.slice(1).includes('/') && !filename.startsWith('/assets/')) return next()

        const type = landingTypes[filename.split('.').at(-1) ?? '']
        if (!type) return next()

        try {
          const content = await readFile(resolve(repo, 'public', filename.slice(1)))
          response.setHeader('Content-Type', type)
          response.setHeader('Content-Length', content.byteLength)
          response.end(request.method === 'HEAD' ? undefined : content)
        } catch (error) {
          if ((error as NodeJS.ErrnoException).code === 'ENOENT') return next()
          next(error)
        }
      })
    },
  }
}

function isClientKey(value: string) {
  if (value.startsWith('sb_publishable_')) return true
  try {
    const payload = JSON.parse(Buffer.from(value.split('.')[1], 'base64url').toString())
    return payload.role === 'anon'
  } catch {
    return false
  }
}

export default defineConfig(({ mode, command }) => {
  const env = loadEnv(mode, repo, ['SUPABASE_URL', 'SUPABASE_ANON_KEY', 'GOOGLE_WEB_CLIENT_ID'])
  const url = env.SUPABASE_URL?.trim()
  const key = env.SUPABASE_ANON_KEY?.trim()
  if (!url?.startsWith('https://') || !key || !isClientKey(key)) {
    throw new Error('Set SUPABASE_URL and a public SUPABASE_ANON_KEY in the root .env or build environment.')
  }

  return {
    plugins: [landingPage(), react()],
    base: command === 'build' ? './' : '/app/',
    define: {
      'import.meta.env.VITE_SUPABASE_URL': JSON.stringify(url),
      'import.meta.env.VITE_SUPABASE_ANON_KEY': JSON.stringify(key),
      'import.meta.env.VITE_GOOGLE_WEB_CLIENT_ID': JSON.stringify(env.GOOGLE_WEB_CLIENT_ID?.trim() ?? ''),
    },
    build: { outDir: resolve(repo, 'public/app'), emptyOutDir: true },
    server: { port: 5173, strictPort: true },
  }
})
