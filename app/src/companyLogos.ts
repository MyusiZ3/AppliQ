import { useEffect, useState } from 'react'

const driveFiles = 'https://www.googleapis.com/drive/v3/files'
const maxLogoBytes = 5 * 1024 * 1024
const pngSignature = [137, 80, 78, 71, 13, 10, 26, 10]

async function imageBlob(blob: Blob) {
  if (!blob.size || blob.size > maxLogoBytes) throw new Error('Pilih gambar dengan ukuran maksimal 5 MB.')
  const bytes = new Uint8Array(await blob.slice(0, 12).arrayBuffer())
  const text = new TextDecoder().decode(bytes)
  const type = pngSignature.every((value, index) => bytes[index] === value) ? 'image/png'
    : bytes[0] === 255 && bytes[1] === 216 && bytes[2] === 255 ? 'image/jpeg'
    : text.startsWith('RIFF') && text.slice(8, 12) === 'WEBP' ? 'image/webp'
    : text.startsWith('GIF87a') || text.startsWith('GIF89a') ? 'image/gif'
    : undefined
  if (!type) throw new Error('Gunakan gambar PNG, JPG, JPEG, WebP, atau GIF.')
  return blob.slice(0, blob.size, type)
}

async function thumbnail(blob: Blob): Promise<Blob> {
  const bitmap = await createImageBitmap(await imageBlob(blob))
  try {
    if (bitmap.width * bitmap.height > 24_000_000) throw new Error('Resolusi gambar terlalu besar.')
    const scale = 256 / Math.max(bitmap.width, bitmap.height)
    const canvas = document.createElement('canvas')
    canvas.width = Math.max(1, Math.round(bitmap.width * scale))
    canvas.height = Math.max(1, Math.round(bitmap.height * scale))
    const context = canvas.getContext('2d')
    if (!context) throw new Error('Gambar tidak dapat diproses.')
    context.drawImage(bitmap, 0, 0, canvas.width, canvas.height)
    return await new Promise<Blob>((resolve, reject) => canvas.toBlob(
      result => result ? resolve(result) : reject(new Error('Gambar tidak dapat disimpan.')), 'image/png',
    ))
  } finally {
    bitmap.close()
  }
}

class DriveAccessError extends Error {
  constructor(readonly status: number) {
    super('Drive returned ' + status)
  }
}

async function logoKey(owner: string, company: string) {
  const name = company.trim().replace(/\s+/gu, ' ').toLowerCase()
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(owner + ':' + name))
  return Array.from(new Uint8Array(digest), value => value.toString(16).padStart(2, '0')).join('')
}

interface DriveLogo {
  id: string
  name?: string
  md5Checksum?: string
  size?: string
  appProperties?: { company?: string; appliqOwner?: string }
}

async function readLimited(response: Response, limit: number) {
  if (Number(response.headers.get('content-length')) > limit) {
    await response.body?.cancel()
    throw new Error('Ukuran file melebihi batas.')
  }
  const reader = response.body?.getReader()
  if (!reader) throw new Error('File tidak dapat dibaca.')
  const chunks: BlobPart[] = []
  let size = 0
  try {
    for (;;) {
      const { done, value } = await reader.read()
      if (done) return new Blob(chunks)
      size += value.byteLength
      if (size > limit) throw new Error('Ukuran file melebihi batas.')
      chunks.push(new Uint8Array(value))
    }
  } finally {
    await reader.cancel()
  }
}

export async function imageFromLink(input: string, token: string) {
  function https(value: string, base?: string) {
    try {
      const url = new URL(value, base)
      if (url.protocol === 'https:' && !url.port && !url.username && !url.password) return url
    } catch { /* Report invalid or unsupported links with the same message. */ }
    throw new Error('Gunakan tautan gambar HTTPS.')
  }
  const url = https(input.trim().match(/https:\/\/[^\s<>"']+/i)?.[0] ?? input.trim())
  if (url.hostname === 'drive.google.com') {
    const id = url.pathname.match(/^\/file\/d\/([A-Za-z0-9_-]+)(?:\/|$)/)?.[1] ??
      (['/open', '/uc'].includes(url.pathname) ? url.searchParams.get('id') : null)
    if (!id || !/^[A-Za-z0-9_-]+$/.test(id)) throw new Error('Gunakan tautan file gambar Google Drive.')
    const headers = new Headers({ Authorization: 'Bearer ' + token })
    const resourceKey = url.searchParams.get('resourcekey')
    if (resourceKey && /^[A-Za-z0-9_-]+$/.test(resourceKey)) headers.set('X-Goog-Drive-Resource-Keys', id + '/' + resourceKey)
    const response = await fetch(driveFiles + '/' + id + '?alt=media', { headers, signal: AbortSignal.timeout(12000) })
    if (response.ok) return readLimited(response, maxLogoBytes)
    await response.body?.cancel()
    url.pathname = '/uc'
    url.search = new URLSearchParams({ id, export: 'download', ...(resourceKey ? { resourcekey: resourceKey } : {}) }).toString()
  }
  try {
    const signal = AbortSignal.timeout(12000)
    const response = await fetch(url, { credentials: 'omit', referrerPolicy: 'no-referrer', signal })
    if (!response.ok) throw new Error()
    const type = response.headers.get('content-type') ?? ''
    if (!/^(text\/html|application\/xhtml\+xml)/i.test(type)) return await readLimited(response, maxLogoBytes)
    if (url.hostname === 'drive.google.com') throw new Error()
    const template = document.createElement('template')
    template.innerHTML = await (await readLimited(response, 3 * 1024 * 1024)).text()
    const selectors = ['meta[property="og:image:secure_url"]', 'meta[property="og:image"]',
      'meta[name="twitter:image"], meta[property="twitter:image"]', 'link[rel="image_src"]']
    const image = selectors.map(selector => {
      const field = template.content.querySelector(selector)
      return (field?.getAttribute('content') ?? field?.getAttribute('href'))?.trim()
    }).find(Boolean)
    if (!image) throw new Error()
    const result = await fetch(https(image, response.url), { credentials: 'omit', referrerPolicy: 'no-referrer', signal })
    if (!result.ok) throw new Error()
    return await readLimited(result, maxLogoBytes)
  } catch {
    throw new Error('Browser tidak bisa membaca tautan ini. Unduh gambarnya lalu pilih file.')
  }
}

async function listLogos(owner: string, token: string, signal: AbortSignal) {
  const ownerKey = await logoKey(owner, '')
  const files = new Map<string, DriveLogo>()
  const url = new URL(driveFiles)
  url.searchParams.set('q', "trashed = false and appProperties has { key='appliqOwner' and value='" + ownerKey + "' }")
  url.searchParams.set('spaces', 'drive')
  url.searchParams.set('fields', 'nextPageToken,files(id,md5Checksum,size,appProperties)')
  url.searchParams.set('orderBy', 'modifiedTime desc')
  do {
    const response = await fetch(url, { headers: { Authorization: 'Bearer ' + token }, signal })
    if (!response.ok) throw new DriveAccessError(response.status)
    const page = await response.json() as { nextPageToken?: string; files?: DriveLogo[] }
    for (const file of page.files ?? []) {
      const key = file.appProperties?.company
      if (key && /^[a-f0-9]{64}$/.test(key) && !files.has(key)) files.set(key, file)
    }
    if (!page.nextPageToken) break
    url.searchParams.set('pageToken', page.nextPageToken)
  } while (!signal.aborted)
  const folder = await findFolder('AppliQ', 'root', token, signal)
    .then(root => root && findFolder('Company Logos', root, token, signal))
    .catch(error => {
      if (error instanceof DriveAccessError && [403, 404].includes(error.status)) return undefined
      throw error
    })
  if (!folder) return files

  // Legacy uploads can have a filename but no company metadata. Only use
  // unique names inside the app's own Drive folder and skip removed logos.
  const candidates = new Map<string, DriveLogo | null>()
  url.searchParams.set('q', `trashed = false and '${folder}' in parents and 'me' in owners`)
  url.searchParams.set('fields', 'nextPageToken,files(id,name,md5Checksum,size,appProperties)')
  url.searchParams.delete('pageToken')
  do {
    const response = await fetch(url, { headers: { Authorization: 'Bearer ' + token }, signal })
    if (response.status === 403 || response.status === 404) return files
    if (!response.ok) throw new DriveAccessError(response.status)
    const page = await response.json() as { nextPageToken?: string; files?: DriveLogo[] }
    for (const file of page.files ?? []) {
      const name = file.name?.match(/^(.+)\.(?:png|jpeg|jpg|webp|gif)$/i)?.[1]
      if (!name || name.includes('_') || file.appProperties?.company !== undefined ||
          (file.appProperties?.appliqOwner && file.appProperties.appliqOwner !== ownerKey)) continue
      const key = await logoKey(owner, name)
      candidates.set(key, candidates.has(key) ? null : file)
    }
    if (!page.nextPageToken) break
    url.searchParams.set('pageToken', page.nextPageToken)
  } while (!signal.aborted)
  for (const [key, candidate] of candidates) {
    if (candidate && !files.has(key)) files.set(key, candidate)
  }
  return files
}

async function findFolder(name: string, parent: string, token: string, signal: AbortSignal) {
  const headers = { Authorization: 'Bearer ' + token }
  const url = new URL(driveFiles)
  const type = 'application/vnd.google-apps.folder'
  const escaped = name.replaceAll('\\', '\\\\').replaceAll("'", "\\'")
  url.searchParams.set('q', `trashed = false and mimeType = '${type}' and name = '${escaped}' and '${parent}' in parents and 'me' in owners`)
  url.searchParams.set('orderBy', 'createdTime')
  url.searchParams.set('fields', 'files(id)')
  const response = await fetch(url, { headers, signal })
  if (!response.ok) throw new DriveAccessError(response.status)
  const { files } = await response.json() as { files?: { id: string }[] }
  return files?.[0]?.id
}

export async function ensureFolder(name: string, parent: string, token: string, signal: AbortSignal) {
  const folder = await findFolder(name, parent, token, signal)
  if (folder) return folder
  const created = await fetch(driveFiles + '?fields=id', {
    method: 'POST', headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' }, signal,
    body: JSON.stringify({ name, mimeType: 'application/vnd.google-apps.folder', parents: [parent] }),
  })
  if (!created.ok) throw new DriveAccessError(created.status)
  return (await created.json() as { id: string }).id
}

export async function saveCompanyLogo(owner: string, name: string, source: Blob, token: string) {
  const png = await thumbnail(source)
  const signal = AbortSignal.timeout(30000)
  const company = await logoKey(owner, name)
  const index = await listLogos(owner, token, signal)
  const existing = index.get(company)
  const metadata: { name: string; appProperties: Record<string, string>; parents?: string[] } = {
    name: name.replace(/[\\/:*?"<>|]/g, '_') + '.png',
    appProperties: { appliqOwner: await logoKey(owner, ''), company },
  }
  if (!existing) {
    const root = await ensureFolder('AppliQ', 'root', token, signal)
    metadata.parents = [await ensureFolder('Company Logos', root, token, signal)]
  }
  const boundary = 'appliq-' + crypto.randomUUID()
  const body = new Blob([
    '--' + boundary + '\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n',
    JSON.stringify(metadata),
    '\r\n--' + boundary + '\r\nContent-Type: image/png\r\n\r\n',
    png,
    '\r\n--' + boundary + '--\r\n',
  ])
  const url = 'https://www.googleapis.com/upload/drive/v3/files' +
    (existing ? '/' + encodeURIComponent(existing.id) : '') + '?uploadType=multipart&fields=id,md5Checksum'
  const response = await fetch(url, {
    method: existing ? 'PATCH' : 'POST', signal, body,
    headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'multipart/related; boundary=' + boundary },
  })
  if (!response.ok) {
    throw new Error(response.status === 401 || response.status === 403
      ? 'Izin Drive tidak tersedia. Sambungkan ulang Google Drive.'
      : 'Logo gagal disimpan ke Google Drive.')
  }
  const saved = await response.json() as DriveLogo
  await cacheLogo(owner, company, png, saved.id + ':' + (saved.md5Checksum ?? ''))
}

export async function renameCompanyLogo(owner: string, oldName: string, name: string, token: string | null) {
  const oldKey = await logoKey(owner, oldName)
  const newKey = await logoKey(owner, name)
  if (oldKey === newKey) return
  const cache = await logoCache(owner)
  const cached = await cache?.match(logoCacheUrl(oldKey)).catch(() => undefined)
  if (!token) {
    if (cached) await cacheLogo(owner, newKey, await cached.blob(), cached.headers.get('X-Logo-Version') ?? '')
    return
  }
  const signal = AbortSignal.timeout(30000)
  const index = await listLogos(owner, token, signal)
  const oldFile = index.get(oldKey)
  if (!oldFile) {
    if (cached) await cacheLogo(owner, newKey, await cached.blob(), cached.headers.get('X-Logo-Version') ?? '')
    return
  }
  if (index.has(newKey)) throw new Error('Logo untuk nama baru sudah ada di Drive.')
  const response = await fetch(driveFiles + '/' + encodeURIComponent(oldFile.id) + '?fields=id', {
    method: 'PATCH', signal,
    headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      name: name.replace(/[\\/:*?"<>|]/g, '_') + '.png',
      appProperties: { appliqOwner: await logoKey(owner, ''), company: newKey },
    }),
  })
  if (!response.ok) throw new DriveAccessError(response.status)
  const blob = cached ? await cached.blob() : await loadLogo(owner, oldKey, index, token, signal)
  if (blob) await cacheLogo(owner, newKey, blob, oldFile.id + ':' + (oldFile.md5Checksum ?? ''))
  await cache?.delete(logoCacheUrl(oldKey)).catch(() => {})
}

function logoCache(owner: string) {
  return window.caches?.open('appliq-company-logos-' + owner).catch(() => undefined)
}

function logoCacheUrl(key: string) {
  return new URL('./company-logo-cache/' + key, location.href)
}

async function cacheLogo(owner: string, key: string, blob: Blob, version: string) {
  const cache = await logoCache(owner)
  await cache?.put(logoCacheUrl(key), new Response(blob, {
    headers: { 'Content-Type': blob.type, 'X-Logo-Version': version },
  })).catch(() => {})
}

export function useDriveLogos(owner: string, token: string | null, refreshVersion: number) {
  const [index, setIndex] = useState<Map<string, DriveLogo> | null>(null)
  const [state, setState] = useState<'idle' | 'loading' | 'ready' | 'denied' | 'error'>('idle')

  useEffect(() => {
    if (!token) return
    const controller = new AbortController()
    setState('loading')
    listLogos(owner, token, controller.signal).then(files => {
      if (controller.signal.aborted) return
      setIndex(files)
      setState('ready')
    }).catch((error: unknown) => {
      if (controller.signal.aborted) return
      setIndex(null)
      setState(error instanceof DriveAccessError && [401, 403].includes(error.status) ? 'denied' : 'error')
    })
    return () => controller.abort()
  }, [owner, token, refreshVersion])

  return { index, state }
}

async function loadLogo(owner: string, key: string, index: Map<string, DriveLogo> | null,
  token: string | null, signal: AbortSignal) {
  const cache = await logoCache(owner)
  const cacheKey = logoCacheUrl(key)
  const file = index?.get(key)
  const cached = await cache?.match(cacheKey).catch(() => undefined)
  if (index && !file) return cached?.blob()
  const version = file ? file.id + ':' + (file.md5Checksum ?? '') : ''
  if (cached && (!file || cached.headers.get('X-Logo-Version') === version)) return cached.blob()
  if (!file || !token || Number(file.size) > maxLogoBytes) return

  const response = await fetch(driveFiles + '/' + encodeURIComponent(file.id) + '?alt=media', {
    headers: { Authorization: 'Bearer ' + token }, signal,
  })
  if (!response.ok) return cached?.blob()
  const blob = await readLimited(response, maxLogoBytes).then(imageBlob).catch(() => undefined)
  if (!blob) return cached?.blob()
  if (signal.aborted) return
  await cacheLogo(owner, key, blob, version)
  return blob
}

export function useCompanyLogo(owner: string, company: string, index: Map<string, DriveLogo> | null, token: string | null) {
  const [logo, setLogo] = useState<{ image?: string; state: 'loading' | 'ready' | 'missing' | 'unavailable' }>({
    state: 'loading',
  })
  useEffect(() => {
    const controller = new AbortController()
    let objectUrl: string | undefined
    setLogo({ state: 'loading' })
    async function read() {
      const key = await logoKey(owner, company)
      const blob = await loadLogo(owner, key, index, token, controller.signal)
      if (controller.signal.aborted) return
      if (blob) {
        objectUrl = URL.createObjectURL(blob)
        setLogo({ image: objectUrl, state: 'ready' })
      } else {
        setLogo({ state: index && !index.has(key) ? 'missing' : 'unavailable' })
      }
    }
    void read().catch(() => {
      if (!controller.signal.aborted) setLogo({ state: 'unavailable' })
    })
    return () => {
      controller.abort()
      if (objectUrl) URL.revokeObjectURL(objectUrl)
    }
  }, [owner, company, index, token])
  return logo
}
