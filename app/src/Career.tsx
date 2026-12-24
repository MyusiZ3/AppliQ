import { BriefcaseBusiness, ChevronRight, Plus, Trash2 } from 'lucide-react'
import { useEffect, useRef, useState, type FormEvent } from 'react'
import type { User } from '@supabase/supabase-js'
import { useLanguage, type Locale } from './Language'
import { supabase } from './client'
import { EditConflict, conflictMessage, unchangedMessage, sameValue, versionedPatch } from './editPatch'
import { editedResumeItems, readResumeItems, resumeItemKey, resumeItemsChanged, type ResumeItem } from './resumePatch'
import './career.css'

type Row = Record<string, unknown>
type Notice = 'saved' | 'saveFailed' | 'conflict' | 'unchanged' | 'invalidDates' | 'invalidSalary'
const labels = {
  id: {
    title: 'Riwayat kerja', experience: 'Pengalaman', choose: 'Pilih pengalaman', untitled: 'Pengalaman tanpa judul',
    add: 'Tambah pengalaman', save: 'Simpan riwayat kerja', saving: 'Menyimpan…', remove: 'Hapus entri',
    job: 'Informasi pekerjaan', position: 'Posisi', company: 'Perusahaan atau proyek', location: 'Lokasi',
    employment: 'Status kerja', salary: 'Gaji bulanan', dates: 'Periode dan kompensasi', period: 'Periode (teks resume)',
    start: 'Tanggal mulai', end: 'Tanggal selesai', current: 'Masih bekerja', present: 'Sekarang',
    details: 'Pencapaian dan catatan', achievements: 'Pencapaian, satu per baris', notes: 'Tanggung jawab dan catatan',
    empty: 'Belum ada pengalaman kerja.', emptyHint: 'Tambahkan posisi dan perusahaan untuk mencatat riwayat kerja.',
    loading: 'Memuat riwayat kerja.', loadFailed: 'Riwayat kerja gagal dimuat.', retry: 'Muat ulang',
    dirty: 'Perubahan belum disimpan.', saved: 'Riwayat kerja tersimpan.',
    saveFailed: 'Riwayat kerja gagal disimpan. Jika diedit di perangkat lain, muat ulang sebelum menyimpan lagi.',
    invalidDates: 'Tanggal selesai tidak boleh lebih awal dari tanggal mulai.',
    invalidSalary: 'Gaji bulanan tidak boleh negatif.',
    count: (n: number) => n.toLocaleString('id') + ' pengalaman',
  },
  en: {
    title: 'Work history', experience: 'Experience', choose: 'Choose experience', untitled: 'Untitled experience',
    add: 'Add experience', save: 'Save work history', saving: 'Saving…', remove: 'Remove entry',
    job: 'Job details', position: 'Job title', company: 'Company or project', location: 'Location',
    employment: 'Employment type', salary: 'Monthly salary', dates: 'Period and compensation', period: 'Period (resume text)',
    start: 'Start date', end: 'End date', current: 'Currently employed', present: 'Present',
    details: 'Achievements and notes', achievements: 'Achievements, one per line', notes: 'Responsibilities and notes',
    empty: 'No work experience yet.', emptyHint: 'Add a role and company to record your work history.',
    loading: 'Loading work history.', loadFailed: 'Could not load work history.', retry: 'Reload',
    dirty: 'Unsaved changes.', saved: 'Work history saved.',
    saveFailed: 'Could not save work history. If you edited it on another device, reload before saving again.',
    invalidDates: 'The end date cannot be earlier than the start date.',
    invalidSalary: 'Monthly salary cannot be negative.',
    count: (n: number) => n.toLocaleString('en') + (n === 1 ? ' experience' : ' experiences'),
  },
  ja: {
    title: '\u8077\u6b74', experience: '\u8077\u52d9\u7d4c\u9a13', choose: '\u8077\u6b74\u3092\u9078\u629e', untitled: '\u7121\u984c\u306e\u8077\u6b74',
    add: '\u8077\u6b74\u3092\u8ffd\u52a0', save: '\u8077\u6b74\u3092\u4fdd\u5b58', saving: '\u4fdd\u5b58\u4e2d\u2026', remove: '\u524a\u9664',
    job: '\u8077\u52d9\u60c5\u5831', position: '\u8077\u7a2e', company: '\u4f1a\u793e\u30fb\u30d7\u30ed\u30b8\u30a7\u30af\u30c8', location: '\u52e4\u52d9\u5730',
    employment: '\u96c7\u7528\u5f62\u614b', salary: '\u6708\u7d66', dates: '\u5728\u7c4d\u671f\u9593\u30fb\u7d66\u4e0e', period: '\u671f\u9593\uff08\u5c65\u6b74\u66f8\u306e\u8a18\u8f09\uff09',
    start: '\u958b\u59cb\u65e5', end: '\u7d42\u4e86\u65e5', current: '\u73fe\u5728\u3082\u5728\u7c4d', present: '\u73fe\u5728',
    details: '\u5b9f\u7e3e\u30fb\u30e1\u30e2', achievements: '\u5b9f\u7e3e\uff081\u9805\u76ee\u305a\u30641\u884c\uff09', notes: '\u62c5\u5f53\u696d\u52d9\u30fb\u30e1\u30e2',
    empty: '\u307e\u3060\u8077\u6b74\u304c\u3042\u308a\u307e\u305b\u3093\u3002', emptyHint: '\u8077\u7a2e\u3068\u4f1a\u793e\u3092\u8ffd\u52a0\u3057\u3066\u8077\u6b74\u3092\u8a18\u9332\u3057\u307e\u3057\u3087\u3046\u3002',
    loading: '\u8077\u6b74\u3092\u8aad\u307f\u8fbc\u307f\u4e2d\u3002', loadFailed: '\u8077\u6b74\u3092\u8aad\u307f\u8fbc\u3081\u307e\u305b\u3093\u3002', retry: '\u518d\u8aad\u307f\u8fbc\u307f',
    dirty: '\u672a\u4fdd\u5b58\u306e\u5909\u66f4\u304c\u3042\u308a\u307e\u3059\u3002', saved: '\u8077\u6b74\u3092\u4fdd\u5b58\u3057\u307e\u3057\u305f\u3002',
    saveFailed: '\u8077\u6b74\u3092\u4fdd\u5b58\u3067\u304d\u307e\u305b\u3093\u3002\u5225\u306e\u7aef\u672b\u3067\u7de8\u96c6\u3057\u305f\u5834\u5408\u306f\u518d\u8aad\u307f\u8fbc\u307f\u5f8c\u306b\u4fdd\u5b58\u3057\u3066\u304f\u3060\u3055\u3044\u3002',
    invalidDates: '\u7d42\u4e86\u65e5\u3092\u958b\u59cb\u65e5\u3088\u308a\u524d\u306b\u8a2d\u5b9a\u3067\u304d\u307e\u305b\u3093\u3002',
    invalidSalary: '\u6708\u7d66\u3092\u8ca0\u306e\u5024\u306b\u306f\u3067\u304d\u307e\u305b\u3093\u3002',
    count: (n: number) => n.toLocaleString('ja') + '\u4ef6\u306e\u8077\u6b74',
  },
  ko: {
    title: '\uacbd\ub825 \uc774\ub825', experience: '\uacbd\ub825', choose: '\uacbd\ub825 \uc120\ud0dd', untitled: '\uc81c\ubaa9 \uc5c6\ub294 \uacbd\ub825',
    add: '\uacbd\ub825 \ucd94\uac00', save: '\uacbd\ub825 \uc800\uc7a5', saving: '\uc800\uc7a5 \uc911\u2026', remove: '\ud56d\ubaa9 \uc0ad\uc81c',
    job: '\uc9c1\ubb34 \uc815\ubcf4', position: '\uc9c1\ubb34', company: '\ud68c\uc0ac \ub610\ub294 \ud504\ub85c\uc81d\ud2b8', location: '\uc704\uce58',
    employment: '\uace0\uc6a9 \ud615\ud0dc', salary: '\uc6d4\uae09', dates: '\uadfc\ubb34 \uae30\uac04 \ubc0f \ubcf4\uc0c1', period: '\uae30\uac04 (\uc774\ub825\uc11c \ud45c\uae30)',
    start: '\uc2dc\uc791\uc77c', end: '\uc885\ub8cc\uc77c', current: '\uc7ac\uc9c1 \uc911', present: '\ud604\uc7ac',
    details: '\uc131\uacfc \ubc0f \uba54\ubaa8', achievements: '\uc131\uacfc (\ud55c \uc904\uc5d0 \ud558\ub098)', notes: '\ub2f4\ub2f9 \uc5c5\ubb34 \ubc0f \uba54\ubaa8',
    empty: '\uc544\uc9c1 \uacbd\ub825\uc774 \uc5c6\uc2b5\ub2c8\ub2e4.', emptyHint: '\uc9c1\ubb34\uc640 \ud68c\uc0ac\ub97c \ucd94\uac00\ud574 \uacbd\ub825\uc744 \uae30\ub85d\ud558\uc138\uc694.',
    loading: '\uacbd\ub825\uc744 \ubd88\ub7ec\uc624\ub294 \uc911\uc785\ub2c8\ub2e4.', loadFailed: '\uacbd\ub825\uc744 \ubd88\ub7ec\uc624\uc9c0 \ubabb\ud588\uc2b5\ub2c8\ub2e4.', retry: '\ub2e4\uc2dc \ubd88\ub7ec\uc624\uae30',
    dirty: '\uc800\uc7a5\ud558\uc9c0 \uc54a\uc740 \ubcc0\uacbd \uc0ac\ud56d\uc774 \uc788\uc2b5\ub2c8\ub2e4.', saved: '\uacbd\ub825\uc744 \uc800\uc7a5\ud588\uc2b5\ub2c8\ub2e4.',
    saveFailed: '\uacbd\ub825\uc744 \uc800\uc7a5\ud558\uc9c0 \ubabb\ud588\uc2b5\ub2c8\ub2e4. \ub2e4\ub978 \uae30\uae30\uc5d0\uc11c \uc218\uc815\ud588\ub2e4\uba74 \ub2e4\uc2dc \ubd88\ub7ec\uc628 \ud6c4 \uc800\uc7a5\ud558\uc138\uc694.',
    invalidDates: '\uc885\ub8cc\uc77c\uc740 \uc2dc\uc791\uc77c\ubcf4\ub2e4 \uc774\ub97c \uc218 \uc5c6\uc2b5\ub2c8\ub2e4.',
    invalidSalary: '\uc6d4\uae09\uc740 \uc74c\uc218\uc77c \uc218 \uc5c6\uc2b5\ub2c8\ub2e4.',
    count: (n: number) => n.toLocaleString('ko') + '\uac74\uc758 \uacbd\ub825',
  },
} as const

function display(value: unknown) {
  if (Array.isArray(value)) return value.filter(item => typeof item === 'string').join('\n')
  return typeof value === 'string' ? value : ''
}

function dateValue(value: unknown) {
  return display(value).slice(0, 10)
}

function validDate(value: unknown) {
  const key = dateValue(value)
  if (!/^\d{4}-\d{2}-\d{2}$/.test(key)) return null
  const date = new Date(key + 'T00:00:00Z')
  return Number.isFinite(+date) && date.toISOString().slice(0, 10) === key ? date : null
}

function experiencePeriod(item: Row, locale: Locale, present: string) {
  const start = validDate(item.start_date)
  const end = validDate(item.end_date)
  if (!start && !end) return display(item.period)
  const format = new Intl.DateTimeFormat(locale, { month: 'short', year: 'numeric', timeZone: 'UTC' })
  const range = [start && format.format(start), item.is_currently_working === true ? present : end && format.format(end)]
  return range.filter(Boolean).join(' – ')
}

function invalidExperience(item: Row): 'invalidDates' | 'invalidSalary' | undefined {
  const start = validDate(item.start_date)
  const end = validDate(item.end_date)
  if (item.is_currently_working !== true && start && end && +end < +start) return 'invalidDates'
  if (typeof item.monthly_salary === 'number' && (!Number.isFinite(item.monthly_salary) || item.monthly_salary < 0)) return 'invalidSalary'
}

export default function Career({ user }: { user: User }) {
  const { locale, label } = useLanguage()
  const text = labels[locale]
  const [resume, setResume] = useState<Row>()
  const [items, setItems] = useState<ResumeItem[]>([])
  const hasDraft = useRef(false)
  const [selected, setSelected] = useState(0)
  const [loading, setLoading] = useState(true)
  const [loadError, setLoadError] = useState(false)
  const [notice, setNotice] = useState<Notice>()
  const [busy, setBusy] = useState(false)
  const [revision, setRevision] = useState(0)
  const lock = useRef(false)
  const addButton = useRef<HTMLButtonElement>(null)
  const positionField = useRef<HTMLInputElement>(null)
  const endField = useRef<HTMLInputElement>(null)
  const salaryField = useRef<HTMLInputElement>(null)
  const pendingFocus = useRef<'position' | 'end' | 'salary' | 'add' | null>(null)

  useEffect(() => {
    const abort = new AbortController()
    setLoading(true); setLoadError(false); setNotice(undefined)
    async function load() {
      try {
        const { data, error } = await supabase.from('user_resumes').select('*').eq('user_id', user.id)
          .abortSignal(abort.signal).maybeSingle()
        if (abort.signal.aborted) return
        if (error) throw error
        const list = readResumeItems(data?.experiences)
        setResume(data ?? { full_name: String(user.user_metadata.full_name || ''), email: user.email ?? '' })
        setItems(list)
        hasDraft.current = true
        setSelected(0)
      } catch {
        if (!abort.signal.aborted) {
          if (!hasDraft.current) setResume(undefined)
          setLoadError(true)
        }
      } finally { if (!abort.signal.aborted) setLoading(false) }
    }
    void load()
    return () => abort.abort()
  }, [user.id, revision])

  const activeIndex = Math.min(selected, Math.max(0, items.length - 1))
  const active = items[activeIndex]
  const dirty = resumeItemsChanged(resume?.experiences, items)

  useEffect(() => {
    const target = pendingFocus.current
    if (!target) return
    pendingFocus.current = null
    const field = target === 'add' ? addButton : target === 'position' ? positionField : target === 'end' ? endField : salaryField
    field.current?.focus()
  }, [activeIndex, items.length, notice])

  function change(index: number, patch: Row) {
    if (lock.current) return
    setItems(previous => previous.map((item, i) => i === index ? { ...item, ...patch } : item))
    setNotice(undefined)
  }

  function add() {
    if (lock.current) return
    pendingFocus.current = 'position'
    setSelected(items.length)
    setItems(previous => [...previous, { id: crypto.randomUUID() }])
    setNotice(undefined)
  }

  function remove() {
    if (lock.current || !active) return
    pendingFocus.current = items.length === 1 ? 'add' : 'position'
    setItems(previous => previous.filter((_, i) => i !== activeIndex))
    setSelected(Math.max(0, Math.min(activeIndex, items.length - 2)))
    setNotice(undefined)
  }

  async function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!resume || loading || lock.current) return
    // The directory shows one editor at a time. Enforce the original input
    // constraints on every draft entry, including currently hidden ones.
    const invalid = items.findIndex(item => !!invalidExperience(item))
    if (invalid !== -1) {
      const issue = invalidExperience(items[invalid])!
      pendingFocus.current = issue === 'invalidDates' ? 'end' : 'salary'
      setSelected(invalid)
      setNotice(issue)
      return
    }
    lock.current = true
    setBusy(true)
    setNotice(undefined)
    try {
      const exists = typeof resume.id === 'string'
      const experiences = editedResumeItems(resume.experiences, items)
      if (exists && sameValue(resume.experiences, experiences)) { setLoadError(false); setNotice('unchanged'); return }
      const changes = { experiences: experiences ?? [] }
      const { data: next, error } = exists
        ? await versionedPatch({ table: 'user_resumes', owner: user.id, id: String(resume.id) },
          resume, ['experiences'], () => changes)
        : await supabase.from('user_resumes').insert({ ...changes, updated_at: new Date().toISOString(), user_id: user.id })
          .select('*').maybeSingle()
      if (error || !next) throw error ?? new Error()
      setResume(next)
      setLoadError(false)
      setItems(readResumeItems(next.experiences))
      setNotice('saved')
    } catch (cause) {
      setNotice(cause instanceof EditConflict ? 'conflict' : 'saveFailed')
    } finally {
      lock.current = false
      setBusy(false)
    }
  }

  if (loading || !resume) return <section className="feature-panel career-loading" aria-busy={loading}>
    <p role="status">{loadError ? text.loadFailed : text.loading}</p>
    {loadError && <button type="button" className="secondary" onClick={() => setRevision(value => value + 1)}>{text.retry}</button>}
  </section>

  return <form className="career-workspace" onSubmit={save} aria-busy={busy}>
    <header className="feature-panel career-toolbar">
      <div className="career-toolbar-heading">
        <h2>{text.title}</h2>
        <small>{text.count(items.length)}</small>
      </div>
      <div className="career-toolbar-actions">
        <button type="button" className="secondary career-add" ref={addButton} disabled={busy} onClick={add}><Plus aria-hidden="true" />{text.add}</button>
        <button type="submit" className="primary career-save" disabled={busy}>{busy ? text.saving : text.save}</button>
      </div>
      <p role="status" className="career-status" data-error={loadError || notice === 'saveFailed' || notice === 'conflict' || notice === 'invalidDates' || notice === 'invalidSalary'}>
        {loadError ? text.loadFailed : notice === 'conflict' ? label(conflictMessage) : notice === 'unchanged' ? label(unchangedMessage)
          : notice ? text[notice] : dirty ? text.dirty : ''}
      </p>
      {(loadError || notice === 'conflict' || notice === 'saveFailed') && <button type="button" className="secondary" disabled={busy}
        onClick={() => { if (!dirty || window.confirm(label('Buang perubahan yang belum disimpan?'))) setRevision(value => value + 1) }}>
        {text.retry}
      </button>}
    </header>

    {active ? <div className="career-composition">
      <section className="feature-panel career-directory" aria-labelledby="career-directory-title">
        <header className="career-directory-header">
          <h2 id="career-directory-title">{text.experience}</h2>
          <span className="career-count">{items.length.toLocaleString(locale)}</span>
        </header>
        <ul className="career-list">
          {items.map((item, index) => {
            const title = display(item.position) || display(item.company_or_project) || text.untitled
            const company = display(item.position) ? display(item.company_or_project) : ''
            const period = experiencePeriod(item, locale, text.present)
            return <li key={resumeItemKey(item, index)}>
              <button type="button" className="career-item" aria-pressed={index === activeIndex} disabled={busy}
                onClick={() => setSelected(index)}>
                <span className="career-item-copy">
                  <strong>{title}</strong>
                  {company && <span>{company}</span>}
                  {period && <small>{period}</small>}
                  {item.is_currently_working === true && <small className="career-current-tag">{text.current}</small>}
                </span>
                <ChevronRight aria-hidden="true" />
              </button>
            </li>
          })}
        </ul>
        <label className="fields career-picker">
          <span>{text.choose}</span>
          <select value={activeIndex} onChange={event => setSelected(Number(event.target.value))} disabled={busy}>
            {items.map((item, index) => <option key={resumeItemKey(item, index)} value={index}>
              {[display(item.position), display(item.company_or_project)].filter(Boolean).join(' · ') || text.untitled}
            </option>)}
          </select>
        </label>
      </section>

      <section className="feature-panel career-editor" aria-labelledby="career-editor-title">
        <header className="career-editor-header">
          <div className="career-editor-heading">
            <small>{text.experience} {activeIndex + 1} / {items.length}</small>
            <h2 id="career-editor-title">{display(active.position) || display(active.company_or_project) || text.untitled}</h2>
          </div>
          <button type="button" className="secondary danger career-remove" disabled={busy} onClick={remove}>
            <Trash2 aria-hidden="true" />{text.remove}
          </button>
        </header>
        <div className="career-editor-groups">
        <fieldset className="career-editor-group career-job-group" disabled={busy}>
          <legend>{text.job}</legend>
          <div className="fields career-fields">
            <label>{text.position}<input name="position" ref={positionField} value={display(active.position)}
              onChange={event => change(activeIndex, { position: event.target.value })} /></label>
            <label>{text.company}<input name="company_or_project" value={display(active.company_or_project)}
              onChange={event => change(activeIndex, { company_or_project: event.target.value })} /></label>
            <label className="wide">{text.location}<input name="city_country" value={display(active.city_country)}
              onChange={event => change(activeIndex, { city_country: event.target.value })} /></label>
            <label className="wide">{text.employment}<input name="employment_type" value={display(active.employment_type)}
              onChange={event => change(activeIndex, { employment_type: event.target.value || null })} /></label>
          </div>
        </fieldset>
        <fieldset className="career-editor-group career-dates-group" disabled={busy}>
          <legend>{text.dates}</legend>
          <div className="fields career-fields">
            <label className="wide">{text.period}<input name="period" value={display(active.period)}
              onChange={event => change(activeIndex, { period: event.target.value })} /></label>
            <label>{text.start}<input name="start_date" type="date" value={dateValue(active.start_date)}
              onChange={event => change(activeIndex, { start_date: event.target.value || null })} /></label>
            <label>{text.end}<input name="end_date" type="date" ref={endField} disabled={active.is_currently_working === true}
              min={dateValue(active.start_date)} value={dateValue(active.end_date)}
              onChange={event => change(activeIndex, { end_date: event.target.value || null })} /></label>
            <label className="wide career-current-field">
              <input name="is_currently_working" type="checkbox" checked={active.is_currently_working === true}
                onChange={event => change(activeIndex, event.target.checked
                  ? { is_currently_working: true, end_date: null } : { is_currently_working: false })} />
              <span>{text.current}</span>
            </label>
            <label className="wide">{text.salary}<input name="monthly_salary" type="number" min="0" step="any" ref={salaryField}
              value={typeof active.monthly_salary === 'number' && Number.isFinite(active.monthly_salary) ? active.monthly_salary : ''}
              onChange={event => change(activeIndex, { monthly_salary: event.target.value === '' ? null : event.target.valueAsNumber })} /></label>
          </div>
        </fieldset>
        <fieldset className="career-editor-group career-details-group" disabled={busy}>
          <legend>{text.details}</legend>
          <div className="fields career-fields career-notes">
            <label>{text.achievements}<textarea name="bullet_points" rows={4} value={display(active.bullet_points)}
              onChange={event => change(activeIndex, { bullet_points: event.target.value.split('\n') })} /></label>
            <label>{text.notes}<textarea name="notes" rows={4} value={display(active.notes)}
              onChange={event => change(activeIndex, { notes: event.target.value })} /></label>
          </div>
        </fieldset>
        </div>
      </section>
    </div> : <section className="feature-panel career-empty">
      <span className="career-empty-icon"><BriefcaseBusiness aria-hidden="true" /></span>
      <div><h2>{text.empty}</h2><p>{text.emptyHint}</p></div>
      <button type="button" className="secondary" disabled={busy} onClick={add}><Plus aria-hidden="true" />{text.add}</button>
    </section>}
  </form>
}
