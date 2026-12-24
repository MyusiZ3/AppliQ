import { useLanguage, type Locale } from './Language'
import { useEffect, useRef, useState, type FormEvent } from 'react'
import { CalendarDays, CalendarPlus, ChevronDown, ChevronLeft, ChevronRight, Download, Pencil, Plus, Search, Trash2, UserRound, Video, X } from 'lucide-react'
import type { Application } from './applications'
import { supabase } from './client'
import { EditConflict, conflictMessage, changedFields, normalizedText, sameValue } from './editPatch'
import { publicLink } from './jobImport'

export type Stage = {
  id: string
  application_id: string
  stage_name: string
  scheduled_at: string | null
  interviewer_name: string | null
  meeting_link: string | null
  notes: string | null
  result: string | null
}

const results = ['Waiting', 'Lolos', 'Gagal', 'Diterima']
type Period = 'all' | 'late' | 'week' | 'later' | 'history'
const agendaLabels = {
  "id": {
    "filter": "Periode agenda",
    "all": "Semua",
    "late": "Terlambat",
    "week": "Minggu ini",
    "later": "Berikutnya",
    "history": "Riwayat",
    "search": "Cari agenda",
    "clearSearch": "Hapus pencarian",
    "addStage": "Tambah tahapan",
    "editStage": "Edit tahapan",
    "close": "Tutup",
    "save": "Simpan",
    "cancel": "Batal",
    "calendar": "Kalender",
    "prevMonth": "Bulan sebelumnya",
    "nextMonth": "Bulan berikutnya",
    "today": "Hari ini",
    "clearDate": "Semua tanggal",
    "onDate": "Tahapan pada",
    "noStages": "Belum ada agenda.",
    "emptyHint": "Jadwalkan wawancara atau tahapan lain untuk lamaranmu.",
    "noAppsHint": "Tambahkan lamaran terlebih dahulu untuk membuat jadwal.",
    "addApplication": "Tambah lamaran",
    "noMatches": "Tidak ada tahapan yang cocok.",
    "dayEmpty": "Tidak ada tahapan pada tanggal ini.",
    "reset": "Reset pencarian dan filter",
    "loading": "Memuat agenda.",
    "unavailable": "Agenda belum tersedia.",
    "retry": "Muat ulang",
    "unscheduled": "Tanpa jadwal",
    "meeting": "Rapat",
    "googleCalendar": "Buka di Google Calendar",
    "ics": "Unduh file kalender (.ics)",
    "edit": "Edit",
    "remove": "Hapus",
    "notes": "Catatan",
    "interviewer": "Pewawancara"
  },
  "en": {
    "filter": "Schedule period",
    "all": "All",
    "late": "Overdue",
    "week": "This week",
    "later": "Upcoming",
    "history": "History",
    "search": "Search schedule",
    "clearSearch": "Clear search",
    "addStage": "Add stage",
    "editStage": "Edit stage",
    "close": "Close",
    "save": "Save",
    "cancel": "Cancel",
    "calendar": "Calendar",
    "prevMonth": "Previous month",
    "nextMonth": "Next month",
    "today": "Today",
    "clearDate": "All dates",
    "onDate": "Stages on",
    "noStages": "No scheduled stages yet.",
    "emptyHint": "Schedule interviews or other stages for your applications.",
    "noAppsHint": "Add an application before creating a schedule.",
    "addApplication": "Add application",
    "noMatches": "No matching stages.",
    "dayEmpty": "No stages on this date.",
    "reset": "Reset search and filters",
    "loading": "Loading schedule.",
    "unavailable": "Schedule unavailable.",
    "retry": "Reload",
    "unscheduled": "Unscheduled",
    "meeting": "Meeting",
    "googleCalendar": "Open in Google Calendar",
    "ics": "Download calendar file (.ics)",
    "edit": "Edit",
    "remove": "Delete",
    "notes": "Notes",
    "interviewer": "Interviewer"
  },
  "ja": {
    "filter": "\u65e5\u7a0b\u306e\u671f\u9593",
    "all": "\u3059\u3079\u3066",
    "late": "\u671f\u9650\u8d85\u904e",
    "week": "\u4eca\u9031",
    "later": "\u4eca\u5f8c",
    "history": "\u5c65\u6b74",
    "search": "\u65e5\u7a0b\u3092\u691c\u7d22",
    "clearSearch": "\u691c\u7d22\u3092\u30af\u30ea\u30a2",
    "addStage": "\u9078\u8003\u3092\u8ffd\u52a0",
    "editStage": "\u9078\u8003\u3092\u7de8\u96c6",
    "close": "\u9589\u3058\u308b",
    "save": "\u4fdd\u5b58",
    "cancel": "\u30ad\u30e3\u30f3\u30bb\u30eb",
    "calendar": "\u30ab\u30ec\u30f3\u30c0\u30fc",
    "prevMonth": "\u524d\u306e\u6708",
    "nextMonth": "\u6b21\u306e\u6708",
    "today": "\u4eca\u65e5",
    "clearDate": "\u3059\u3079\u3066\u306e\u65e5\u4ed8",
    "onDate": "\u9078\u629e\u65e5",
    "noStages": "\u307e\u3060\u65e5\u7a0b\u304c\u3042\u308a\u307e\u305b\u3093\u3002",
    "emptyHint": "\u5fdc\u52df\u306b\u9762\u63a5\u3084\u9078\u8003\u306e\u65e5\u7a0b\u3092\u8ffd\u52a0\u3057\u307e\u3057\u3087\u3046\u3002",
    "noAppsHint": "\u65e5\u7a0b\u3092\u4f5c\u6210\u3059\u308b\u524d\u306b\u5fdc\u52df\u3092\u8ffd\u52a0\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "addApplication": "\u5fdc\u52df\u3092\u8ffd\u52a0",
    "noMatches": "\u8a72\u5f53\u3059\u308b\u9078\u8003\u304c\u3042\u308a\u307e\u305b\u3093\u3002",
    "dayEmpty": "\u3053\u306e\u65e5\u4ed8\u306b\u9078\u8003\u306f\u3042\u308a\u307e\u305b\u3093\u3002",
    "reset": "\u691c\u7d22\u3068\u7d5e\u308a\u8fbc\u307f\u3092\u30ea\u30bb\u30c3\u30c8",
    "loading": "\u65e5\u7a0b\u3092\u8aad\u307f\u8fbc\u3093\u3067\u3044\u307e\u3059\u3002",
    "unavailable": "\u65e5\u7a0b\u3092\u8868\u793a\u3067\u304d\u307e\u305b\u3093\u3002",
    "retry": "\u518d\u8aad\u307f\u8fbc\u307f",
    "unscheduled": "\u65e5\u7a0b\u672a\u5b9a",
    "meeting": "\u4f1a\u8b70",
    "googleCalendar": "Google \u30ab\u30ec\u30f3\u30c0\u30fc\u3067\u958b\u304f",
    "ics": "\u30ab\u30ec\u30f3\u30c0\u30fc\u30d5\u30a1\u30a4\u30eb (.ics) \u3092\u30c0\u30a6\u30f3\u30ed\u30fc\u30c9",
    "edit": "\u7de8\u96c6",
    "remove": "\u524a\u9664",
    "notes": "\u30e1\u30e2",
    "interviewer": "\u9762\u63a5\u5b98"
  },
  "ko": {
    "filter": "\uc77c\uc815 \uae30\uac04",
    "all": "\ubaa8\ub450",
    "late": "\uc9c0\uc5f0",
    "week": "\uc774\ubc88 \uc8fc",
    "later": "\uc608\uc815",
    "history": "\uae30\ub85d",
    "search": "\uc77c\uc815 \uac80\uc0c9",
    "clearSearch": "\uac80\uc0c9 \uc9c0\uc6b0\uae30",
    "addStage": "\ub2e8\uacc4 \ucd94\uac00",
    "editStage": "\ub2e8\uacc4 \ud3b8\uc9d1",
    "close": "\ub2eb\uae30",
    "save": "\uc800\uc7a5",
    "cancel": "\ucde8\uc18c",
    "calendar": "\uce98\ub9b0\ub354",
    "prevMonth": "\uc774\uc804 \ub2ec",
    "nextMonth": "\ub2e4\uc74c \ub2ec",
    "today": "\uc624\ub298",
    "clearDate": "\ubaa8\ub4e0 \ub0a0\uc9dc",
    "onDate": "\uc120\ud0dd \ub0a0\uc9dc",
    "noStages": "\uc544\uc9c1 \uc77c\uc815\uc774 \uc5c6\uc2b5\ub2c8\ub2e4.",
    "emptyHint": "\uc9c0\uc6d0\uc5d0 \uba74\uc811\uc774\ub098 \ub2e4\ub978 \uc804\ud615 \uc77c\uc815\uc744 \ucd94\uac00\ud558\uc138\uc694.",
    "noAppsHint": "\uc77c\uc815\uc744 \ub9cc\ub4e4\ub824\uba74 \uba3c\uc800 \uc9c0\uc6d0\uc744 \ucd94\uac00\ud558\uc138\uc694.",
    "addApplication": "\uc9c0\uc6d0 \ucd94\uac00",
    "noMatches": "\uc870\uac74\uc5d0 \ub9de\ub294 \ub2e8\uacc4\uac00 \uc5c6\uc2b5\ub2c8\ub2e4.",
    "dayEmpty": "\uc774 \ub0a0\uc9dc\uc5d0 \uc77c\uc815\uc774 \uc5c6\uc2b5\ub2c8\ub2e4.",
    "reset": "\uac80\uc0c9 \ubc0f \ud544\ud130 \ucd08\uae30\ud654",
    "loading": "\uc77c\uc815\uc744 \ubd88\ub7ec\uc624\ub294 \uc911\uc785\ub2c8\ub2e4.",
    "unavailable": "\uc77c\uc815\uc744 \ud45c\uc2dc\ud560 \uc218 \uc5c6\uc2b5\ub2c8\ub2e4.",
    "retry": "\uc0c8\ub85c\uace0\uce68",
    "unscheduled": "\uc77c\uc815 \ubbf8\uc815",
    "meeting": "\ubbf8\ud305",
    "googleCalendar": "Google \uce98\ub9b0\ub354\uc5d0\uc11c \uc5f4\uae30",
    "ics": "\uce98\ub9b0\ub354 \ud30c\uc77c (.ics) \ub2e4\uc6b4\ub85c\ub4dc",
    "edit": "\ud3b8\uc9d1",
    "remove": "\uc0ad\uc81c",
    "notes": "\uba54\ubaa8",
    "interviewer": "\uba74\uc811\uad00"
  }
} as const
type AgendaLabels = typeof agendaLabels[Locale]

function stageDate(value?: string | null) {
  if (!value) return null
  const date = new Date(value)
  return Number.isFinite(+date) ? date : null
}

// Local calendar keys intentionally use local date components, not UTC string slices.
function localDay(date: Date) {
  return [String(date.getFullYear()).padStart(4, '0'), String(date.getMonth() + 1).padStart(2, '0'),
    String(date.getDate()).padStart(2, '0')].join('-')
}

function scheduleCount(count: number, locale: Locale) {
  const n = count.toLocaleString(locale)
  if (locale === 'ja') return n + '\u4ef6\u306e\u65e5\u7a0b'
  if (locale === 'ko') return n + '\uac74\uc758 \uc77c\uc815'
  if (locale === 'en') return n + (count === 1 ? ' stage' : ' stages')
  return n + ' tahapan'
}

export function isWaitingStageResult(result?: string | null) {
  return ['waiting', 'pending', 'menunggu'].includes((result ?? '').trim().toLowerCase())
}

function stageTone(result: string | null) {
  const key = (result ?? '').trim().toLowerCase()
  if (isWaitingStageResult(result)) return 'waiting'
  if (['lolos', 'selesai', 'passed', 'done', 'diterima', 'offering', 'accepted'].includes(key)) return 'positive'
  if (['gagal', 'ditolak', 'failed', 'rejected', 'tidak lolos'].includes(key)) return 'negative'
  return 'neutral'
}

function MonthCalendar({ locale, labels, counts, selected, onSelect, loading, unavailable }: {
  locale: Locale; labels: AgendaLabels; counts: Map<string, number>; selected: string | null
  onSelect: (day: string | null) => void; loading: boolean; unavailable: boolean
}) {
  const today = new Date()
  const todayKey = localDay(today)
  const [month, setMonth] = useState(() => new Date(today.getFullYear(), today.getMonth(), 1, 12))
  const [focusDay, setFocusDay] = useState(today.getDate())
  const monthLabel = new Intl.DateTimeFormat(locale, { month: 'long', year: 'numeric' }).format(month)
  const dayLabel = new Intl.DateTimeFormat(locale, { dateStyle: 'full' })
  const weekday = new Intl.DateTimeFormat(locale, { weekday: 'short' })
  const leading = (month.getDay() + 6) % 7
  const days = new Date(month.getFullYear(), month.getMonth() + 1, 0, 12).getDate()
  const slots = Math.ceil((leading + days) / 7) * 7
  const prefix = localDay(month).slice(0, 7)
  const monthCount = [...counts].reduce((sum, [day, count]) => day.startsWith(prefix) ? sum + count : sum, 0)

  function moveMonth(offset: number) {
    setMonth(new Date(month.getFullYear(), month.getMonth() + offset, 1, 12))
    setFocusDay(1)
    onSelect(null)
  }

  return <aside className="agenda-calendar" aria-label={labels.calendar}>
    <header className="bar agenda-calendar-header">
      <h2 aria-live="polite">{monthLabel}</h2>
      <div className="agenda-calendar-nav">
        <button type="button" className="icon" aria-label={labels.prevMonth} title={labels.prevMonth} onClick={() => moveMonth(-1)}><ChevronLeft aria-hidden="true" /></button>
        <button type="button" className="icon" aria-label={labels.nextMonth} title={labels.nextMonth} onClick={() => moveMonth(1)}><ChevronRight aria-hidden="true" /></button>
      </div>
    </header>
    <div className="agenda-weekdays" aria-hidden="true">
      {Array.from({ length: 7 }, (_, index) => <span key={index}>{weekday.format(new Date(2024, 0, index + 1, 12))}</span>)}
    </div>
    <div className="agenda-days" role="group" aria-label={monthLabel}>
      {Array.from({ length: slots }, (_, index) => {
        const day = index - leading + 1
        if (day < 1 || day > days) return <span key={'blank-' + index} aria-hidden="true" />
        const date = new Date(month.getFullYear(), month.getMonth(), day, 12)
        const key = localDay(date)
        const count = counts.get(key) ?? 0
        return <button type="button" className="agenda-day" data-day={day} key={key}
          tabIndex={day === Math.min(focusDay, days) ? 0 : -1}
          aria-label={dayLabel.format(date) + ', ' + scheduleCount(count, locale)}
          aria-pressed={selected === key} aria-current={key === todayKey ? 'date' : undefined}
          onFocus={() => setFocusDay(day)}
          onKeyDown={event => {
            const steps: Record<string, number> = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7 }
            if (!(event.key in steps)) return
            event.preventDefault()
            const next = Math.max(1, Math.min(days, day + steps[event.key]))
            event.currentTarget.parentElement?.querySelector<HTMLButtonElement>('button[data-day="' + next + '"]')?.focus()
          }}
          onClick={() => onSelect(selected === key ? null : key)}>
          <span>{day}</span>{count > 0 && <small aria-hidden="true">{count > 9 ? '9+' : count}</small>}
        </button>
      })}
    </div>
    <footer className="bar agenda-calendar-footer">
      <span>{loading ? labels.loading : unavailable ? labels.unavailable : scheduleCount(monthCount, locale)}</span>
      <button type="button" className="text-action" onClick={() => {
        setMonth(new Date(today.getFullYear(), today.getMonth(), 1, 12))
        setFocusDay(today.getDate())
        onSelect(todayKey)
      }}>{labels.today}</button>
    </footer>
  </aside>
}

function calendarDate(date: Date) {
  return date.toISOString().replace(/[-:]|\.\d{3}/g, '')
}

function calendarFile(stage: Stage, company: string, start: Date) {
  const escapeText = (text: string) => text.replaceAll('\\', '\\\\').replace(/\r?\n/g, '\\n')
    .replaceAll(',', '\\,').replaceAll(';', '\\;')
  const title = [stage.stage_name, company].filter(Boolean).join(' · ')
  const lines = [
    'BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//AppliQ//Interview//EN', 'BEGIN:VEVENT',
    'UID:' + escapeText(stage.id) + '@appliq', 'DTSTAMP:' + calendarDate(new Date()),
    'DTSTART:' + calendarDate(start), 'DTEND:' + calendarDate(new Date(+start + 3600000)),
    'SUMMARY:' + escapeText(title), 'DESCRIPTION:' + escapeText([stage.meeting_link, stage.notes].filter(Boolean).join('\n')),
    'BEGIN:VALARM', 'TRIGGER:-PT1H', 'ACTION:DISPLAY', 'DESCRIPTION:' + escapeText(title),
    'END:VALARM', 'END:VEVENT', 'END:VCALENDAR',
  ]
  const url = URL.createObjectURL(new Blob([lines.join('\r\n') + '\r\n'], { type: 'text/calendar;charset=utf-8' }))
  const link = document.createElement('a')
  link.href = url
  link.download = 'appliq-agenda.ics'
  link.click()
  window.setTimeout(() => URL.revokeObjectURL(url), 1000)
}

function formTime(value?: string | null) {
  const date = stageDate(value)
  if (!date) return ''
  return new Date(date.getTime() - date.getTimezoneOffset() * 60000).toISOString().slice(0, 16)
}

export async function loadStages(owner: string, signal: AbortSignal, upcoming = false) {
  const list: Stage[] = []
  const pageSize = 500
  // Keep the cutoff stable across pages so events near the boundary cannot shift the offsets.
  const cutoff = upcoming ? new Date().toISOString() : null
  for (;;) {
    let query = supabase.from('application_logs')
      .select('id,application_id,stage_name,scheduled_at,interviewer_name,meeting_link,notes,result')
      .eq('user_id', owner)
    if (cutoff) query = query.gte('scheduled_at', cutoff)
    const { data, error } = await query.order('scheduled_at', { nullsFirst: false }).order('id')
      .range(list.length, list.length + pageSize - 1).abortSignal(signal)
    if (error) throw error
    list.push(...data)
    if (data.length < pageSize) return list
  }
}

export default function Agenda({ owner, rows, onAddApplication }: {
  owner: string; rows: Application[]; onAddApplication: () => void
}) {
  const { locale, label: l10n } = useLanguage()
  const labels = agendaLabels[locale]
  const dateFormatter = new Intl.DateTimeFormat(locale, { dateStyle: 'medium' })
  const timeFormatter = new Intl.DateTimeFormat(locale, { timeStyle: 'short' })
  const [stages, setStages] = useState<Stage[]>([])
  const [editing, setEditing] = useState<Stage | null | undefined>(undefined)
  const [filter, setFilter] = useState<Period>('all')
  const [selectedDay, setSelectedDay] = useState<string | null>(null)
  const searchInput = useRef<HTMLInputElement>(null)
  const editor = useRef<HTMLDialogElement>(null)
  const [search, setSearch] = useState('')
  const [loading, setLoading] = useState(true)
  const [busy, setBusy] = useState(false)
  const saveLock = useRef(false)
  const [error, setError] = useState('')
  const [revision, setRevision] = useState(0)
  useEffect(() => {
    const abort = new AbortController()
    setLoading(true)
    setError('')
    loadStages(owner, abort.signal).then(list => {
      if (!abort.signal.aborted) setStages(list)
    }).catch(() => {
      if (!abort.signal.aborted) setError('Agenda gagal dimuat.')
    }).finally(() => {
      if (!abort.signal.aborted) setLoading(false)
    })
    return () => abort.abort()
  }, [owner, revision])

  useEffect(() => {
    const dialog = editor.current
    if (!dialog) return
    if (editing !== undefined && !dialog.open) dialog.showModal()
    if (editing === undefined && dialog.open) dialog.close()
  }, [editing])

  function closeEditor() {
    if (busy) return
    setEditing(undefined)
    setError('')
  }

  function openEditor(stage: Stage | null) {
    setError('')
    setEditing(stage)
  }

  async function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (busy || saveLock.current) return
    setError('')
    const fields = new FormData(event.currentTarget)
    const value = (name: string) => String(fields.get(name) ?? '').trim()
    const app = value('application')
    const title = value('stage')
    const time = value('time')
    const link = value('link')
    if (!rows.some(row => row.id === app) || !title || (link && !publicLink(link))) {
      setError('Pilih lamaran, isi nama tahapan, dan gunakan tautan rapat HTTP atau HTTPS.')
      return
    }
    saveLock.current = true
    setBusy(true)
    try {
      const changes = {
        stage_name: title, scheduled_at: time ? new Date(time).toISOString() : null,
        meeting_link: link || null, interviewer_name: value('interviewer') || null,
        notes: value('notes') || null, result: value('result') as string | null,
      }
      const table = supabase.from('application_logs')
      let query
      if (editing) {
        // datetime-local is minute precision. Merely opening the form must not
        // truncate seconds/milliseconds or convert an untouched null.
        if (time === formTime(editing.scheduled_at)) changes.scheduled_at = editing.scheduled_at
        // A legacy null result renders the default Waiting option; retain it
        // unless the user actually selects a different result.
        if (changes.result === (editing.result ?? 'Waiting')) changes.result = editing.result
        const patch = changedFields(editing, changes, (before, after) =>
          sameValue(before, after) || normalizedText(before) === normalizedText(after))
        if (!Object.keys(patch).length) { setEditing(undefined); return }
        query = table.update(patch).eq('user_id', owner).eq('id', editing.id)
          .eq('application_id', editing.application_id)
        // application_logs has no updated_at column. Atomic comparisons on
        // changed fields are necessary to prevent a lost edit without a migration.
        for (const field of Object.keys(patch) as (keyof typeof changes)[]) {
          const previous = editing[field]
          query = previous === null ? query.is(field, null) : query.eq(field, previous)
        }
      } else {
        query = table.insert({ ...changes, id: crypto.randomUUID(), application_id: app, user_id: owner })
      }
      const { data, error } = await query.select('id,application_id,stage_name,scheduled_at,interviewer_name,meeting_link,notes,result').maybeSingle()
      if (error) throw error
      if (!data) throw new EditConflict()
      setStages(previous => [data, ...previous.filter(item => item.id !== data.id)])
      setEditing(undefined)
      setRevision(value => value + 1)
      window.dispatchEvent(new Event('appliq-agenda-change'))
    } catch (cause) {
      setError(cause instanceof EditConflict ? cause.message : 'Tahapan gagal disimpan. Periksa koneksi dan coba lagi.')
    } finally {
      saveLock.current = false
      setBusy(false)
    }
  }

  async function remove(stage: Stage) {
    if (busy || !window.confirm(l10n('Hapus tahapan ini?'))) return
    setBusy(true)
    setError('')
    try {
      const { error, data } = await supabase.from('application_logs').delete().eq('user_id', owner)
        .eq('id', stage.id).select('id').maybeSingle()
      if (error || !data) throw error ?? new Error()
      setStages(previous => previous.filter(item => item.id !== stage.id))
      if (editing?.id === stage.id) setEditing(undefined)
      window.dispatchEvent(new Event('appliq-agenda-change'))
    } catch { setError('Tahapan gagal dihapus.') }
    finally { setBusy(false) }
  }

  const applications = new Map(rows.map(row => [row.id, row]))

  const now = Date.now()
  const endOfWeek = new Date(now)
  endOfWeek.setDate(endOfWeek.getDate() + (7 - endOfWeek.getDay()) % 7)
  endOfWeek.setHours(23, 59, 59, 999)
  const groups = [
    { key: 'late', title: labels.late, items: [] as Stage[] },
    { key: 'week', title: labels.week, items: [] as Stage[] },
    { key: 'later', title: labels.later, items: [] as Stage[] },
    { key: 'history', title: labels.history, items: [] as Stage[] },
  ]
  for (const stage of stages) {
    const application = applications.get(stage.application_id)
    const terms = [stage.stage_name, stage.interviewer_name, stage.result, l10n(stage.result ?? ''),
      application?.company_name, application?.position_title]
    if (!terms.some(value => value?.toLocaleLowerCase().includes(search.trim().toLocaleLowerCase()))) continue
    const time = Date.parse(stage.scheduled_at ?? '')
    const waiting = isWaitingStageResult(stage.result)
    const index = !waiting || !Number.isFinite(time) ? 3 : time < now ? 0 : time <= +endOfWeek ? 1 : 2
    groups[index].items.push(stage)
  }

  const activeGroups = groups.filter(group => filter === 'all' || filter === group.key)
  const calendarCounts = new Map<string, number>()
  for (const group of activeGroups) for (const stage of group.items) {
    const date = stageDate(stage.scheduled_at)
    if (date) {
      const key = localDay(date)
      calendarCounts.set(key, (calendarCounts.get(key) ?? 0) + 1)
    }
  }
  const dayGroups = groups.map(group => ({ ...group, items: selectedDay ? group.items.filter(stage => {
    const date = stageDate(stage.scheduled_at)
    return date && localDay(date) === selectedDay
  }) : group.items }))
  const tabs = [{ key: 'all' as Period, title: labels.all, count: dayGroups.reduce((n, group) => n + group.items.length, 0) },
    ...dayGroups.map(group => ({ key: group.key as Period, title: group.title, count: group.items.length }))]
  const visibleGroups = dayGroups.filter(group => group.items.length > 0 && (filter === 'all' || filter === group.key))
  const visibleCount = visibleGroups.reduce((n, group) => n + group.items.length, 0)
  const unavailable = !loading && !!error && !stages.length && editing === undefined
  function resetFilters() {
    setFilter('all')
    setSearch('')
    setSelectedDay(null)
    searchInput.current?.focus()
  }

  return <section className="feature-panel agenda-browser" aria-label={l10n("Agenda lamaran")} aria-busy={loading}>
    <div className="filters" role="group" aria-label={labels.filter}>
      {tabs.map(tab => <button key={tab.key} type="button" aria-pressed={filter === tab.key}
        onClick={() => setFilter(tab.key)}>{tab.title}<span>{tab.count.toLocaleString(locale)}</span></button>)}
    </div>
    <div className="tools agenda-tools">
      <div className="search" role="search">
        <Search aria-hidden="true" />
        <input ref={searchInput} type="search" aria-label={labels.search} placeholder={labels.search}
          value={search} onChange={event => setSearch(event.target.value)} />
        {search && <button type="button" aria-label={labels.clearSearch} onClick={() => {
          setSearch(''); searchInput.current?.focus()
        }}><X aria-hidden="true" /></button>}
      </div>
      <button type="button" className="secondary agenda-add" aria-label={labels.addStage} title={labels.addStage}
        disabled={!rows.length || busy} onClick={() => openEditor(null)}>
        <Plus aria-hidden="true" /><span>{labels.addStage}</span>
      </button>
    </div>
    {error && editing === undefined && <p className="notice" role="alert">{l10n(error)}
      <button type="button" onClick={() => setRevision(value => value + 1)}>{labels.retry}</button>
    </p>}

    <dialog ref={editor} className="agenda-dialog" aria-labelledby="agenda-editor-title" onCancel={event => {
      event.preventDefault()
      closeEditor()
    }}>
      {editing !== undefined && <form key={editing?.id ?? 'new'} onSubmit={save}>
        <header className="bar">
          <h2 id="agenda-editor-title">{editing ? labels.editStage : labels.addStage}</h2>
          <button type="button" className="icon" aria-label={labels.close} disabled={busy} onClick={closeEditor}><X aria-hidden="true" /></button>
        </header>
        <fieldset disabled={busy}>
          <div className="fields">
            <label className="wide">{l10n("Lamaran")}
              <select name="application" defaultValue={editing?.application_id} required>
                {rows.filter(row => !editing || row.id === editing.application_id).map(row =>
                  <option value={row.id} key={row.id}>{row.company_name} {'·'} {row.position_title}</option>
                )}
              </select>
            </label>
            <label>{l10n("Tahapan")}<input name="stage" required defaultValue={editing?.stage_name} placeholder={l10n("Contoh, Wawancara HR")} /></label>
            <label>{l10n("Jadwal")}<input name="time" type="datetime-local" defaultValue={formTime(editing?.scheduled_at)} /></label>
            <label>{l10n("Pewawancara")}<input name="interviewer" defaultValue={editing?.interviewer_name ?? ''} /></label>
            <label>{l10n("Hasil")}<select name="result" defaultValue={editing?.result ?? 'Waiting'}>
              {[...new Set([...results, editing?.result ?? 'Waiting'])].map(result => <option key={result} value={result}>{l10n(result)}</option>)}
            </select></label>
            <label className="wide">{l10n("Tautan rapat")}<input name="link" type="url" defaultValue={editing?.meeting_link ?? ''} /></label>
            <label className="wide">{l10n("Catatan")}<textarea name="notes" rows={3} defaultValue={editing?.notes ?? ''} /></label>
          </div>
        </fieldset>
        {error && <p className="notice" role="alert">{l10n(error)}
          {error === conflictMessage && <button type="button" className="secondary" disabled={busy}
            onClick={() => { if (window.confirm(l10n('Buang perubahan yang belum disimpan?'))) {
              setEditing(undefined); setRevision(value => value + 1)
            } }}>{labels.retry}</button>}
        </p>}
        <footer>
          <button type="button" className="secondary" onClick={closeEditor} disabled={busy}>{labels.cancel}</button>
          <button className="primary" disabled={busy}>{labels.save}</button>
        </footer>
      </form>}
    </dialog>

    <div className="agenda-body">
      <MonthCalendar locale={locale} labels={labels} counts={calendarCounts} selected={selectedDay}
        onSelect={setSelectedDay} loading={loading} unavailable={unavailable} />
      <div className="agenda-results">
        {selectedDay && <div className="bar agenda-date-filter">
          <strong>{labels.onDate}: {dateFormatter.format(new Date(selectedDay + 'T12:00:00'))}</strong>
          <button type="button" className="text-action" onClick={() => setSelectedDay(null)}>{labels.clearDate}<X aria-hidden="true" /></button>
        </div>}
        {loading ? <div className="empty agenda-state" role="status">{labels.loading}</div> : unavailable ?
          <div className="empty agenda-state">{labels.unavailable}</div> : visibleCount ? <>
            <p className="agenda-result-count" aria-live="polite">{scheduleCount(visibleCount, locale)}</p>
            {visibleGroups.map(group => <section className="agenda-group" key={group.key}>
              <header className="agenda-group-header"><h2>{group.title}</h2><span>{group.items.length.toLocaleString(locale)}</span></header>
              <ul className="agenda-list">
                {group.items.map(stage => {
                  const application = applications.get(stage.application_id)
                  const meeting = publicLink(stage.meeting_link)
                  const start = stageDate(stage.scheduled_at)
                  const calendar = start && new URLSearchParams({
                    action: 'TEMPLATE', text: [stage.stage_name, application?.company_name].filter(Boolean).join(' · '),
                    dates: calendarDate(start) + '/' + calendarDate(new Date(+start + 3600000)),
                    details: [meeting, stage.notes].filter(Boolean).join('\n'),
                  })
                  return <li className="agenda-event" key={stage.id}>
                    <div className="agenda-event-date">
                      {start ? <time dateTime={start.toISOString()}>
                        <strong>{dateFormatter.format(start)}</strong><span>{timeFormatter.format(start)}</span>
                      </time> : <span className="agenda-unscheduled"><CalendarDays aria-hidden="true" />{labels.unscheduled}</span>}
                    </div>
                    <div className="agenda-event-copy">
                      <div className="agenda-event-title">
                        <strong>{stage.stage_name}</strong>
                        <span className="agenda-result" data-tone={stageTone(stage.result)}>{l10n(stage.result ?? '')}</span>
                      </div>
                      {application && <p>{application.company_name} {'·'} {application.position_title}</p>}
                      {stage.interviewer_name && <p className="agenda-interviewer"><UserRound aria-hidden="true" />{labels.interviewer}: {stage.interviewer_name}</p>}
                      {stage.notes && <details className="agenda-notes">
                        <summary>{labels.notes}<ChevronDown aria-hidden="true" /></summary><p>{stage.notes}</p>
                      </details>}
                    </div>
                    <div className="agenda-event-actions">
                      {meeting && <a className="agenda-meeting" href={meeting} target="_blank" rel="noreferrer">
                        <Video aria-hidden="true" />{labels.meeting}</a>}
                      {calendar && <a className="icon" href={'https://calendar.google.com/calendar/render?' + calendar}
                        target="_blank" rel="noreferrer" aria-label={labels.googleCalendar} title={labels.googleCalendar}><CalendarPlus aria-hidden="true" /></a>}
                      {start && <button type="button" className="icon" aria-label={labels.ics} title={labels.ics}
                        onClick={() => calendarFile(stage, application?.company_name ?? '', start)}><Download aria-hidden="true" /></button>}
                      <button type="button" className="icon" aria-label={labels.edit + ' ' + stage.stage_name} title={labels.edit}
                        disabled={!application || busy} onClick={() => openEditor(stage)}><Pencil aria-hidden="true" /></button>
                      <button type="button" className="icon danger" aria-label={labels.remove + ' ' + stage.stage_name} title={labels.remove}
                        disabled={busy} onClick={() => void remove(stage)}><Trash2 aria-hidden="true" /></button>
                    </div>
                  </li>
                })}
              </ul>
            </section>)}
          </> : selectedDay || search.trim() || filter !== 'all' ? <div className="empty agenda-state">
            <CalendarDays aria-hidden="true" /><h3>{selectedDay ? labels.dayEmpty : labels.noMatches}</h3>
            <button type="button" className="secondary" onClick={resetFilters}>{labels.reset}</button>
          </div> : <div className="empty agenda-state">
            <CalendarDays aria-hidden="true" /><h3>{labels.noStages}</h3>
            <p>{rows.length ? labels.emptyHint : labels.noAppsHint}</p>
            {rows.length ? <button type="button" className="primary" disabled={busy} onClick={() => openEditor(null)}>
              <Plus aria-hidden="true" />{labels.addStage}
            </button> : <button type="button" className="primary" onClick={onAddApplication}><Plus aria-hidden="true" />{labels.addApplication}</button>}
          </div>}
      </div>
    </div>
  </section>
}
