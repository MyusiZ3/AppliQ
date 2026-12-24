import { supabase } from './client'
import { EditConflict, normalizedText } from './editPatch'

export type Company = { id: string; name: string; about: string | null }
export const companyNameKey = (value: string) => value.trim().replace(/\s+/g, ' ').toLowerCase()
export const renameUnverifiedMessage = 'Permintaan ganti nama dikirim, tetapi hasilnya belum dapat dipastikan. Muat ulang sebelum mencoba lagi.'
export class RenameUnverified extends Error {
  constructor() { super(renameUnverifiedMessage) }
}

function checkedCompany(row: unknown): Company {
  if (!row || typeof row !== 'object' || !('id' in row) || typeof row.id !== 'string' ||
      !('name' in row) || typeof row.name !== 'string' ||
      !('about' in row) || (row.about !== null && typeof row.about !== 'string')) throw new EditConflict()
  return { id: row.id, name: row.name, about: row.about }
}

export async function readCompany(owner: string, id: string) {
  const { data, error } = await supabase.from('company_profiles').select('id,name,about')
    .eq('user_id', owner).eq('id', id).maybeSingle()
  if (error) throw error
  if (!data || data.id !== id) throw new EditConflict()
  return checkedCompany(data)
}

export async function findCompany(owner: string, nameKey: string, signal: AbortSignal) {
  const { data, error } = await supabase.from('company_profiles').select('id,name,about')
    .eq('user_id', owner).eq('name_key', nameKey).abortSignal(signal).maybeSingle()
  if (error) throw error
  if (!data) return null
  const row = checkedCompany(data)
  if (companyNameKey(row.name) !== nameKey) throw new EditConflict()
  return row
}

// company_profiles has no version column. Compare only the exact baseline
// about text under its immutable owner/id; this does not rewrite the name.
export async function changeCompanyAbout(owner: string, original: Company, about: string) {
  if (normalizedText(original.about) === normalizedText(about)) return original
  let query = supabase.from('company_profiles').update({ about: about.trim() || null })
    .eq('user_id', owner).eq('id', original.id)
  query = original.about === null ? query.is('about', null) : query.eq('about', original.about)
  const { data, error } = await query.select('id,name,about').maybeSingle()
  if (error) throw error
  if (!data || data.id !== original.id) throw new EditConflict()
  const saved = checkedCompany(data)
  if (normalizedText(saved.about) !== normalizedText(about)) throw new EditConflict()
  return saved
}

// Preserve the existing transactional rename-and-linked-applications RPC.
// Its current signature lacks expected id/name/version checks; a concurrent
// rename between this preflight and the RPC cannot be fully guarded client-side.
// Never send a stale description to this RPC or retry an uncertain rename.
export async function renameCompanyProfile(owner: string, original: Company, name: string) {
  if (normalizedText(original.name) === normalizedText(name)) return original
  const active = await supabase.auth.getSession()
  const session = active.data.session
  if (active.error || session?.user.id !== owner || !session.access_token) throw new EditConflict()
  const latest = await readCompany(owner, original.id)
  if (latest.name !== original.name) throw new EditConflict()
  const { error, status } = await supabase.rpc('edit_company_profile', {
    old_name: original.name, new_name: name, new_about: null, update_about: false,
  }).setHeader('Authorization', 'Bearer ' + session.access_token)
  if (error) {
    if (status === 0 || status >= 500) throw new RenameUnverified()
    throw error
  }
  try {
    const saved = await readCompany(owner, original.id)
    if (saved.name !== name) throw new RenameUnverified()
    return saved
  } catch { throw new RenameUnverified() }
}
