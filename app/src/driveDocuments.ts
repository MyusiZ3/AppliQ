import { ensureFolder } from './companyLogos'

const allowed = new Set(['pdf', 'doc', 'docx', 'png', 'jpg', 'jpeg'])
const mimeTypes: Record<string, string> = {
  pdf: 'application/pdf',
  doc: 'application/msword',
  docx: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  png: 'image/png',
  jpg: 'image/jpeg',
  jpeg: 'image/jpeg',
}

export async function uploadCv(file: File, company: string, position: string, token: string) {
  const extension = file.name.split('.').at(-1)?.toLowerCase() ?? ''
  if (!allowed.has(extension)) throw new Error('Pilih PDF, DOC, DOCX, PNG, atau JPG.')
  if (!file.size || file.size > 25 * 1024 * 1024) throw new Error('Ukuran dokumen maksimal 25 MB.')

  const signal = AbortSignal.timeout(5 * 60 * 1000)
  const root = await ensureFolder('AppliQ', 'root', token, signal)
  const folderName = `${company.trim() || 'Company'}_${position.trim() || 'Job'}`
    .replace(/['"/\\?%*:|<> ]/g, '_')
  const folder = await ensureFolder(folderName, root, token, signal)
  const boundary = 'appliq-' + crypto.randomUUID()
  const body = new Blob([
    '--' + boundary + '\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n',
    JSON.stringify({ name: file.name, parents: [folder] }),
    '\r\n--' + boundary + '\r\nContent-Type: ' + mimeTypes[extension] + '\r\n\r\n',
    file,
    '\r\n--' + boundary + '--\r\n',
  ])
  const response = await fetch('https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart&fields=id', {
    method: 'POST',
    headers: { Authorization: 'Bearer ' + token, 'Content-Type': 'multipart/related; boundary=' + boundary },
    body,
    signal,
  })
  if (!response.ok) {
    throw new Error([401, 403].includes(response.status)
      ? 'Akses Google Drive sudah habis. Buka menu Google Drive dan sambungkan ulang.'
      : 'Dokumen gagal diunggah ke Google Drive.')
  }
  const result = await response.json() as { id?: string }
  if (!result.id) throw new Error('Google Drive tidak mengembalikan ID dokumen.')
  return { name: file.name, url: `https://drive.google.com/file/d/${result.id}/view`, id: result.id }
}

export function driveDocumentId(input: string | null | undefined) {
  if (!input) return null
  try {
    const url = new URL(input)
    if (url.protocol !== 'https:' || url.hostname !== 'drive.google.com') return null
    const id = url.pathname.match(/^\/file\/d\/([A-Za-z0-9_-]+)(?:\/|$)/)?.[1] ??
      (url.pathname === '/open' ? url.searchParams.get('id') : null)
    return id && /^[A-Za-z0-9_-]+$/.test(id) ? id : null
  } catch { return null }
}

export async function discardUploadedCv(id: string, token: string) {
  const response = await fetch('https://www.googleapis.com/drive/v3/files/' + encodeURIComponent(id), {
    method: 'DELETE',
    headers: { Authorization: 'Bearer ' + token },
  })
  if (!response.ok && response.status !== 404) throw new Error('Dokumen belum terhapus dari Google Drive.')
}
