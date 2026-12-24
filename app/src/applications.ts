import { supabase } from './client'
import { EditConflict, WriteUnverified, normalizedText, sameValue, versionedPatch, type ServerRow } from './editPatch'
export { EditConflict } from './editPatch'
export class ApplicationWriteRejected extends Error {}

export const statuses = ['Applied', 'Interview', 'Offering', 'Accepted', 'Rejected', 'No Response'] as const
export type Status = typeof statuses[number]
export const employmentTypes = ['Full Time', 'Internship', 'Contract', 'Part Time', 'Freelance']
export const workSystems = ['On-site', 'Hybrid', 'WFH', 'Remote Global', 'Fleksibel']
export const portals = {
  linkedIn: 'Linked In', jobStreet: 'JobStreet', glints: 'Glints', kalibrr: 'Kalibrr',
  dealls: 'Dealls', magangHub: 'MagangHub', jobFair: 'Job Fair', techInAsia: 'Tech in Asia',
  referral: 'Referral / Teman', directEmail: 'Email / HR Outreach', kitaLulus: 'KitaLulus',
  website: 'Website Perusahaan', instagram: 'Instagram / Sosmed', komunitas: 'Komunitas / Grup',
  freelance: 'Freelance Platform', lainnya: 'Lainnya',
}

export interface Fields {
  company_name: string
  position_title: string
  status: Status
  applied_date: string
  location: string
  employment_type: string
  work_system: string
  job_portal: string
  job_portal_custom: string
  job_url: string
  salary_expectation: string
  salary_offered: string
  notes: string
}

export interface Application extends Fields {
  // Exact database values behind UI aliases/defaults; never used as a write payload.
  source: ServerRow
  id: string
  created_at: string
  updated_at: string | null
  reached_stages: string[]
  follow_up_read: boolean
  cv_file_url: string | null
  cv_file_name: string | null
  is_favorite: boolean
}

type Payload = Record<string, string | string[] | boolean | null>

export function localDate() {
  const now = new Date()
  return new Date(now.getTime() - now.getTimezoneOffset() * 60000).toISOString().slice(0, 10)
}

export function newFields(): Fields {
  return {
    company_name: '', position_title: '', status: 'Applied', applied_date: localDate(),
    location: '', employment_type: 'Full Time', work_system: 'On-site',
    job_portal: 'Linked In', job_portal_custom: '', job_url: '',
    salary_expectation: '', salary_offered: '', notes: '',
  }
}

const fieldNames = Object.keys(newFields()) as (keyof Fields)[]
const stage = (status: string) => status.toLowerCase().replace(/[\s_-]/g, '')

export function decodeApplication(row: ServerRow): Application {
  const fields = newFields()
  for (const key of fieldNames) {
    if (row[key] != null) Object.assign(fields, { [key]: String(row[key]) })
  }
  fields.status = statuses.find(s => stage(s) === stage(fields.status)) ?? fields.status
  fields.applied_date = fields.applied_date.slice(0, 10)

  // Android encodes newer portals in the custom note on older Postgres enums.
  const encoded = /^__portal:([^|]+)(?:\|(.*))?$/s.exec(fields.job_portal_custom)
  const portalName = encoded?.[1] ?? fields.job_portal
  const match = Object.entries(portals).find(([name, label]) =>
    stage(name) === stage(portalName) || stage(label) === stage(portalName))
  if (match) {
    fields.job_portal = match[1]
    if (encoded) fields.job_portal_custom = encoded[2] ?? ''
  }
  return {
    ...fields, source: row, id: String(row.id), created_at: String(row.created_at),
    updated_at: row.updated_at ? String(row.updated_at) : null,
    follow_up_read: row.follow_up_read === true,
    cv_file_url: typeof row.cv_file_url === 'string' ? row.cv_file_url : null,
    cv_file_name: typeof row.cv_file_name === 'string' ? row.cv_file_name : null,
    is_favorite: row.is_favorite === true,
    reached_stages: Array.isArray(row.reached_stages)
      ? row.reached_stages.map(String) : ['applied', stage(fields.status)],
  }
}

export async function listApplications(owner: string, signal: AbortSignal) {
  const rows: Application[] = []
  const pageSize = 500
  for (;;) {
    const { data, error } = await supabase.from('job_applications').select('*')
      .eq('user_id', owner).order('applied_date', { ascending: false })
      .order('created_at', { ascending: false }).order('id')
      .range(rows.length, rows.length + pageSize - 1).abortSignal(signal)
    if (error) throw error
    rows.push(...data.map(decodeApplication))
    if (data.length < pageSize) return rows
  }
}

function makePayload(fields: Fields, original: Application | null): Payload {
  const patch: Payload = {}
  for (const key of fieldNames) {
    const value = normalizedText(fields[key])
    const before = original && normalizedText(original[key])
    const numeric = key === 'salary_expectation' || key === 'salary_offered'
    const equivalent = before === value || (numeric && !!before && !!value &&
      Number.isFinite(Number(before)) && Number.isFinite(Number(value)) && Number(before) === Number(value))
    if (!original || !equivalent) patch[key] = value || null
  }
  if ('job_portal' in patch || 'job_portal_custom' in patch) {
    patch.job_portal = fields.job_portal
    patch.job_portal_custom = fields.job_portal_custom.trim() || null
  }
  if ('status' in patch) {
    patch.reached_stages = [...new Set([...(original?.reached_stages ?? []), 'applied', stage(fields.status)])]
  }
  return patch
}

function useLegacyPortal(payload: Payload, fields: Fields) {
  const entry = Object.entries(portals).find(([, label]) => label === fields.job_portal)
  if (!entry) return false
  const [name] = entry
  if (name === 'website' || name === 'instagram') {
    payload.job_portal = name === 'website' ? 'Website' : 'Instagram'
  } else {
    const note = fields.job_portal_custom.trim()
    payload.job_portal = 'Lainnya'
    payload.job_portal_custom = '__portal:' + name + (note ? '|' + note : '')
  }
  return true
}

export async function saveApplication(owner: string, id: string, fields: Fields, original: Application | null,
  cv?: { name: string | null; url: string | null }, favorite?: boolean): Promise<Application> {
  const payload = makePayload(fields, original)
  if (favorite !== undefined && (!original || original.is_favorite !== favorite)) {
    payload.is_favorite = favorite
  }
  if (cv) {
    if (!original || original.cv_file_name !== cv.name) payload.cv_file_name = cv.name
    if (!original || original.cv_file_url !== cv.url) payload.cv_file_url = cv.url
  }
  if (original && (original.id !== id || original.source.user_id !== owner)) throw new EditConflict()
  if (original && !Object.keys(payload).length) return original
  // Pair guards protect the legacy portal encoding and CV link/name relationship.
  // Status history is derived from the latest row, not from the stale form.
  const guarded = Object.keys(payload).filter(key => key !== 'reached_stages')
  if (original && ('cv_file_url' in payload || 'cv_file_name' in payload)) {
    for (const key of ['cv_file_url', 'cv_file_name']) if (!guarded.includes(key)) guarded.push(key)
  }
  if (original && 'job_portal_custom' in payload && fields.job_portal === original.job_portal) {
    // Keep the exact stored portal alias when only its note is edited.
    delete payload.job_portal
    const encoded = typeof original.source.job_portal_custom === 'string'
      ? /^__portal:([^|]+)(?:\|(.*))?$/s.exec(original.source.job_portal_custom) : null
    if (encoded) {
      const note = fields.job_portal_custom.trim()
      payload.job_portal_custom = '__portal:' + encoded[1] + (note ? '|' + note : '')
    }
  }
  const legacyStatuses = ['No response', 'no_response', 'noresponse']

  // Retry only a schema rejection, never a write with an unknown outcome.
  for (;;) {
    let result
    try {
      if (original) result = await versionedPatch({ table: 'job_applications', owner, id: original.id }, original.source, guarded,
        latest => {
          const changes: ServerRow = { ...payload }
          if ('reached_stages' in changes) {
            if (!Object.hasOwn(latest, 'reached_stages')) delete changes.reached_stages
            else {
              const history = Array.isArray(latest.reached_stages) ? latest.reached_stages : ['applied', stage(String(latest.status))]
              changes.reached_stages = [...new Set([...history, 'applied', stage(fields.status)])]
            }
          }
          // Coupled schema representations may include an unchanged field; omit it.
          return Object.fromEntries(Object.entries(changes).filter(([key, value]) =>
            !sameValue(latest[key], value) &&
            !(key === 'job_portal_custom' &&
              normalizedText(latest[key]) === normalizedText(value))))
        })
      else {
        const inserted = await supabase.from('job_applications').insert({ ...payload, id, user_id: owner }).select()
        if (!inserted.error && (![200, 201].includes(inserted.status) ||
            !Array.isArray(inserted.data) || inserted.data.length !== 1)) throw new WriteUnverified()
        result = { ...inserted, data: inserted.data?.[0] ?? null }
      }
    } catch (cause) {
      if (cause instanceof EditConflict) throw cause
      throw new WriteUnverified()
    }
    const { data, error, status } = result
    if (!error) {
      // A successful HTTP response with a malformed/missing insert
      // representation does not prove the row was never committed.
      if (!data || data.id !== id || data.user_id !== owner) throw new WriteUnverified()
      return decodeApplication(data)
    }
    // An upstream/transport failure may arrive after the transaction commits.
    // Never retry schema conversions or delete an uploaded CV in this case.
    if (status < 400 || status >= 500 || [408, 425, 429, 499].includes(status) ||
        !/^(?:[0-9A-Z]{5}|PGRST\d{3})$/.test(error.code ?? '')) throw new WriteUnverified()
    const message = error.message.toLowerCase()
    if (error.code === '22P02') {
      if (message.includes('application_status_type') && fields.status === 'No Response'
          && payload.status && legacyStatuses.length) {
        payload.status = legacyStatuses.shift()!
        continue
      }
      if (message.includes('work_system_type') && ['Remote Global', 'Fleksibel'].includes(String(payload.work_system))) {
        payload.work_system = fields.work_system === 'Fleksibel' ? 'Hybrid' : 'WFH'
        continue
      }
      if (message.includes('job_portal_type') && payload.job_portal === fields.job_portal
          && fields.job_portal !== 'Lainnya' && useLegacyPortal(payload, fields)) continue
    }
    if (error.code === 'PGRST204' || error.code === '42703') {
      if ('reached_stages' in payload && message.includes('reached_stages')) {
        delete payload.reached_stages
        continue
      }
      if (!original && payload.employment_type === 'Full Time' && message.includes('employment_type')) {
        delete payload.employment_type
        continue
      }
    }
    if (error.code === '23505') {
      throw new EditConflict('Data sudah tersimpan atau duplikat. Muat ulang daftar untuk memeriksanya.')
    }
    throw new ApplicationWriteRejected('Lamaran gagal disimpan. Periksa koneksi dan coba lagi. (' + (error.code || 'offline') + ')')
  }
}
