import { supabase } from './client'

export type ServerRow = Record<string, unknown>
export const conflictMessage = 'Data berubah di perangkat lain atau sudah tidak tersedia. Muat ulang versi terbaru sebelum menyimpan lagi.'
export const unchangedMessage = 'Tidak ada perubahan untuk disimpan.'
export class EditConflict extends Error {
  constructor(message = conflictMessage) { super(message) }
}
export const writeUnverifiedMessage = 'Hasil penyimpanan belum terkonfirmasi. Muat ulang versi terbaru sebelum mencoba lagi.'
export const cvUnverifiedMessage = 'Hasil penyimpanan belum terkonfirmasi. CV yang diunggah tetap disimpan di Drive. Muat ulang versi terbaru sebelum mencoba lagi.'
export class WriteUnverified extends EditConflict {
  constructor(message = writeUnverifiedMessage) { super(message) }
}

export function normalizedText(value: unknown) {
  return typeof value === 'string' ? value.trim() : value == null ? '' : String(value).trim()
}

// JSON object property order is immaterial; array order and explicit null/false/0 are not.
export function sameValue(a: unknown, b: unknown): boolean {
  if (Object.is(a, b)) return true
  if (Array.isArray(a) || Array.isArray(b)) {
    return Array.isArray(a) && Array.isArray(b) && a.length === b.length && a.every((v, i) => sameValue(v, b[i]))
  }
  if (a && b && typeof a === 'object' && typeof b === 'object') {
    const left = a as ServerRow, right = b as ServerRow
    const keys = Object.keys(left)
    return keys.length === Object.keys(right).length && keys.every(key => Object.hasOwn(right, key) && sameValue(left[key], right[key]))
  }
  return false
}

export function changedFields<T extends ServerRow>(before: ServerRow, after: T, compare = sameValue): Partial<T> {
  return Object.fromEntries(Object.entries(after).filter(([key, value]) => !compare(before[key], value))) as Partial<T>
}

type Scope = { table: 'job_applications' | 'profiles' | 'user_resumes'; owner: string; id: string; columns?: string }

function rowQuery(scope: Scope) {
  return supabase.from(scope.table).select(scope.columns ?? '*').eq('id', scope.id)
}

// The documented server triggers maintain updated_at for all three tables.
// Re-read only the owner's row, check the ORIGINAL changed columns, and CAS the
// fresh row version. A concurrent disjoint edit can safely pass on a retry;
// differing edited columns (including JSONB) cannot. No PII/JSON in URL filters.
export async function versionedPatch(scope: Scope, original: ServerRow, guarded: string[],
  prepare: (latest: ServerRow) => ServerRow) {
  for (let attempt = 0; attempt < 3; attempt++) {
    const read = rowQuery(scope)
    const { data: fresh, error: readError, status: readStatus } = await
      (scope.table === 'profiles' ? read : read.eq('user_id', scope.owner)).maybeSingle()
    if (readError) return { data: null, error: readError, status: readStatus }
    if (!fresh) throw new EditConflict()
    const latest = fresh as unknown as ServerRow
    if (latest.id !== scope.id ||
        (scope.table !== 'profiles' && latest.user_id !== scope.owner) ||
        (scope.table === 'profiles' && scope.id !== scope.owner)) throw new EditConflict()
    if (!guarded.every(key => Object.hasOwn(original, key) && Object.hasOwn(latest, key) &&
        sameValue(original[key], latest[key]))) throw new EditConflict()
    const version = latest.updated_at
    if (typeof version !== 'string' && version !== null) throw new EditConflict()
    const changes = prepare(latest)
    if (!Object.keys(changes).length) return { data: latest, error: null, status: 200 }
    let request = supabase.from(scope.table).update(changes).eq('id', scope.id)
    if (scope.table !== 'profiles') request = request.eq('user_id', scope.owner)
    request = version === null ? request.is('updated_at', null) : request.eq('updated_at', version)
    // Keep the raw representation array instead of maybeSingle's null
    // conversion. Only an explicit HTTP 200 + [] proves no matching rows.
    const { data, error, status } = await request.select(scope.columns ?? '*')
    if (error) return { data: null, error, status }
    if (status !== 200 || !Array.isArray(data) || data.length > 1) throw new WriteUnverified()
    if (data.length === 1) {
      const saved = data[0] as unknown as ServerRow
      if (saved.id !== scope.id ||
          (scope.table !== 'profiles' && saved.user_id !== scope.owner)) throw new WriteUnverified()
      return { data: saved, error: null, status }
    }
    // A zero-row response can be a version race, deletion or RLS; only retry
    // after another owner-scoped read + the same original field checks.
  }
  throw new EditConflict()
}
