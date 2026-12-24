import { FunctionsHttpError } from '@supabase/supabase-js'
import { portals, type Fields } from './applications'
import { supabase } from './client'

type Posting = Record<string, unknown>
type ImportedFields = Partial<Fields>

export function publicLink(value?: string | null) {
  try {
    const url = new URL(value ?? '')
    if (url.protocol === 'https:' || url.protocol === 'http:') return url.href
  } catch { /* Invalid URLs are displayed without a link. */ }
}

const portalHosts = [
  ['linkedin.com', portals.linkedIn], ['glints.com', portals.glints],
  ['jobstreet.com', portals.jobStreet], ['jobstreet.co.id', portals.jobStreet],
  ['dealls.com', portals.dealls], ['kalibrr.com', portals.kalibrr],
] as const

export function linkFields(value: string): ImportedFields {
  const url = new URL(value)
  if (!['https:', 'http:'].includes(url.protocol) || url.username || url.password) throw new Error('Masukkan tautan HTTP atau HTTPS yang valid.')
  const portal = portalHosts.find(([host]) => url.hostname === host || url.hostname.endsWith('.' + host))
  return { job_url: url.href, job_portal: portal?.[1] ?? portals.website }
}

function first(value: unknown) {
  return Array.isArray(value) ? value[0] as unknown : value
}

function record(value: unknown): Posting {
  return value && typeof value === 'object' && !Array.isArray(value) ? value as Posting : {}
}

function findPosting(value: unknown, depth = 0): Posting | undefined {
  if (depth > 16) return
  if (Array.isArray(value)) {
    for (const entry of value) {
      const match = findPosting(entry, depth + 1)
      if (match) return match
    }
  }
  const node = record(value)
  if ([node['@type']].flat().includes('JobPosting')) return node
  for (const key of ['@graph', 'mainEntity', 'itemListElement', 'item']) {
    if (node[key] != null) {
      const match = findPosting(node[key], depth + 1)
      if (match) return match
    }
  }
}

function text(value: unknown, limit = 300) {
  return typeof value === 'string' ? value.trim().slice(0, limit) : undefined
}

function fragment(html: string) {
  const template = document.createElement('template')
  template.innerHTML = html
  return template.content
}

function description(html: string) {
  const body = fragment(html)
  body.querySelectorAll('script, style, noscript').forEach(node => node.remove())
  body.querySelectorAll('p, li, br, div, h2, h3, h4').forEach(node => node.after('\n'))
  return text(body.textContent, 16000)
}

function employment(value: string): string | undefined {
  if (/full[\s_-]*time|penuh waktu/i.test(value)) return 'Full Time'
  if (/part[\s_-]*time|paruh waktu/i.test(value)) return 'Part Time'
  if (/intern|magang/i.test(value)) return 'Internship'
  if (/freelance|pekerja lepas/i.test(value)) return 'Freelance'
  if (/contract|kontrak/i.test(value)) return 'Contract'
}

function workMode(value: string): string | undefined {
  if (/hybrid|hibrida/i.test(value)) return 'Hybrid'
  if (/remote|wfh|telecommute|jarak jauh/i.test(value)) return 'WFH'
  if (/on[\s_-]*site|wfo/i.test(value)) return 'On-site'
}

export function importText(value: string): ImportedFields {
  const lines = value.split(/\r?\n/).map(line => line.trim()).filter(Boolean)
  const field = (label: RegExp) => lines.find(line => label.test(line))?.replace(label, '').trim()
  const title = field(/^(?:posisi|jabatan|position|job title|role)\s*:\s*/i)
  const company = field(/^(?:perusahaan|nama perusahaan|company|employer)\s*:\s*/i)
  const heading = lines[0]?.match(/^(.{3,100}?)\s+(?:at|di|@)\s+(.{2,100})$/i)
  const location = field(/^(?:lokasi|location|domisili)\s*:\s*/i)
  const type = field(/^(?:jenis pekerjaan|tipe pekerjaan|employment type|job type)\s*:\s*/i)
  const mode = field(/^(?:sistem kerja|work mode|work system|work arrangement)\s*:\s*/i)
  const link = value.match(/https?:\/\/[^\s<>"']+/i)?.[0]?.replace(/[),.;]+$/, '')
  let url: ImportedFields = {}
  if (link) {
    try { url = linkFields(link) } catch { /* Keep the pasted text usable. */ }
  }
  return {
    ...url,
    company_name: text(company ?? heading?.[2]),
    position_title: text(title ?? heading?.[1]),
    location: text(location),
    employment_type: type && employment(type),
    work_system: mode && workMode(mode),
    notes: text(value, 16000),
  }
}

function importHtml(html: string, url: string): ImportedFields {
  const page = fragment(html)
  let job: Posting | undefined
  for (const script of page.querySelectorAll('script[type="application/ld+json"]')) {
    try {
      job = findPosting(JSON.parse(script.textContent ?? ''))
      if (job) break
    } catch { /* Some portals ship malformed structured data alongside valid data. */ }
  }
  const content = (selector: string) => {
    const node = page.querySelector(selector)
    return text(node?.getAttribute('content') ?? node?.textContent)
  }
  const company = first(job?.hiringOrganization)
  const title = text(job?.title) ?? content('[itemprop="title"], .top-card-layout__title')
  const employer = text(record(company).name) ?? text(company) ??
    content('[itemprop="hiringOrganization"] [itemprop="name"], .topcard__org-name-link')
  if (!title && !employer) throw new Error('Detail lowongan tidak ditemukan. Coba tempel deskripsinya.')
  const place = record(first(job?.jobLocation))
  const address = record(place.address)
  const location = [...new Set([address.streetAddress, address.addressLocality, address.addressRegion, address.addressCountry]
    .map(value => text(value) ?? text(record(value).name)).filter(Boolean))].join(', ')
  const salary = record(job?.baseSalary)
  const amount = record(salary.value)
  const raw = amount.minValue ?? amount.value ?? salary.value
  const monthly = salary.currency === 'IDR' && /^(month|monthly)$/i.test(String(amount.unitText)) && Number(raw) > 0 &&
    Number(raw) <= 9999999999.99
  const body = text(job?.description, 60000) ??
    page.querySelector('[itemprop="description"], .show-more-less-html__markup')?.innerHTML
  return {
    ...linkFields(url),
    position_title: title,
    company_name: employer,
    location: text(location) || text(place.address) || content('.topcard__flavor--bullet'),
    employment_type: employment(String(first(job?.employmentType) ?? '')),
    work_system: workMode(String(job?.jobLocationType ?? '')),
    salary_expectation: monthly ? String(Number(raw)) : undefined,
    notes: body ? description(body) : content('meta[name="description"]'),
  }
}

export async function importLink(value: string, signal: AbortSignal): Promise<ImportedFields> {
  const { job_url: url } = linkFields(value)
  if (!url?.startsWith('https://')) throw new Error('Gunakan tautan HTTPS untuk mengambil detail.')
  const { data, error } = await supabase.functions.invoke<{ html?: string }>('job-import', { body: { url }, signal })
  if (error instanceof FunctionsHttpError) {
    const body = await error.context.json().catch(() => null) as { error?: string } | null
    throw new Error(body?.error ?? 'Layanan impor belum bisa diakses. Coba tempel deskripsi.')
  }
  if (error || !data?.html) throw new Error('Layanan impor belum bisa diakses. Coba tempel deskripsi.')
  return importHtml(data.html, url)
}
