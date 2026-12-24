import { EditConflict, normalizedText, sameValue, type ServerRow } from './editPatch'

const originIndex = Symbol('originalResumeItem')
export type ResumeItem = ServerRow & { [originIndex]?: number }

export function asList(value: unknown): unknown[] {
  if (typeof value === 'string') {
    try { value = JSON.parse(value) } catch { return [] }
  }
  return Array.isArray(value) ? value : []
}

const isRow = (value: unknown): value is ServerRow =>
  !!value && typeof value === 'object' && !Array.isArray(value)

export function readResumeItems(raw: unknown): ResumeItem[] {
  // The symbol is UI-only, survives immutable spreads and is never serialized.
  // Do not add IDs to older entries simply because a web editor opened them.
  return asList(raw).flatMap((entry, index) => isRow(entry) ? [{ ...entry, [originIndex]: index }] : [])
}

export function resumeItemKey(item: ResumeItem, index: number) {
  return String(item.id ?? ('legacy:' + (item[originIndex] ?? index))) + ':' + index
}

export const textLines = (value: string) => value.split(/\r?\n/).map(line => line.trim()).filter(Boolean)
function visibleLines(value: unknown) {
  return textLines(Array.isArray(value) ? value.filter(line => typeof line === 'string').join('\n')
    : typeof value === 'string' ? value : '')
}

// When a visible string list is edited, retain any opaque entries from the
// original JSON array. Untouched columns/entries are preserved byte-for-value.
export function replaceVisibleLines(raw: unknown, draft: string) {
  const next = textLines(draft)
  if (sameValue(visibleLines(asList(raw)), next)) return raw
  const old = asList(raw)
  if (raw != null && !Array.isArray(raw)) {
    let parsed: unknown = raw
    if (typeof raw === 'string') { try { parsed = JSON.parse(raw) } catch { /* incompatible */ } }
    if (!Array.isArray(parsed)) throw new EditConflict()
  }
  let cursor = 0
  const result: unknown[] = []
  for (const value of old) {
    if (typeof value !== 'string') result.push(value)
    else if (cursor < next.length) result.push(next[cursor++])
  }
  return [...result, ...next.slice(cursor)]
}

function entryField(before: unknown, after: unknown, field: string) {
  if (sameValue(before, after)) return before
  if (field === 'bullet_points') {
    const next = visibleLines(after)
    if (sameValue(visibleLines(before), next)) return before
    if (before != null && !Array.isArray(before) && typeof before !== 'string') throw new EditConflict()
    return replaceVisibleLines(Array.isArray(before) ? before : visibleLines(before), next.join('\n'))
  }
  if (field === 'is_currently_working') return (before === true) === (after === true) ? before : after
  if (field === 'start_date' || field === 'end_date') {
    return normalizedText(before).slice(0, 10) === normalizedText(after).slice(0, 10) ? before : after
  }
  if (field === 'monthly_salary') return before == null && after == null ? before : after
  return normalizedText(before) === normalizedText(after) ? before : typeof after === 'string' ? after.trim() : after
}

// Each existing visible row retains every untouched raw field (including
// mobile-only metadata), and unrenderable array values survive other edits.
// Deletion of a visible row is deliberate; new rows retain their real new ID.
export function editedResumeItems(raw: unknown, items: ResumeItem[]) {
  const previous = asList(raw)
  const byIndex = new Map(items.filter(item => item[originIndex] !== undefined)
    .map(item => [item[originIndex], item]))
  const result: unknown[] = []
  for (let i = 0; i < previous.length; i++) {
    const entry = previous[i]
    if (!isRow(entry)) { result.push(entry); continue }
    const next = byIndex.get(i)
    if (!next) continue
    const merged: ServerRow = { ...entry }
    for (const [field, value] of Object.entries(next)) {
      const changed = entryField(entry[field], value, field)
      if (changed !== undefined || Object.hasOwn(entry, field)) merged[field] = changed
    }
    result.push(merged)
  }
  for (const item of items) if (item[originIndex] === undefined) result.push(Object.fromEntries(Object.entries(item)))
  if (sameValue(previous, result)) return raw
  // Do not destroy an unrecognized non-array column representation on edit.
  if (raw != null && !Array.isArray(raw)) {
    let parsed: unknown = raw
    if (typeof raw === 'string') { try { parsed = JSON.parse(raw) } catch { /* incompatible */ } }
    if (!Array.isArray(parsed)) throw new EditConflict()
  }
  return result
}

export function resumeItemsChanged(raw: unknown, items: ResumeItem[]) {
  try { return !sameValue(raw, editedResumeItems(raw, items)) } catch { return true }
}
