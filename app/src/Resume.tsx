import { useEffect, useRef, useState, type FormEvent } from 'react'
import { ArrowUpRight, Check, Mail, MapPin, Pencil, Phone, Plus, Save, Trash2 } from 'lucide-react'
import type { User } from '@supabase/supabase-js'
import { useLanguage, type Locale } from './Language'
import { supabase } from './client'
import { EditConflict, conflictMessage, unchangedMessage, normalizedText, sameValue, versionedPatch } from './editPatch'
import { asList, editedResumeItems, readResumeItems, resumeItemKey, replaceVisibleLines, textLines, type ResumeItem } from './resumePatch'
import './resume-workspace.css'

type Row = Record<string, unknown>
const identity = [
  ['full_name', 'Nama lengkap'], ['target_job_position', 'Posisi yang dituju'],
  ['city_country', 'Domisili'], ['email', 'Email'], ['phone_number', 'Telepon'],
  ['linkedin_url', 'LinkedIn'], ['portfolio_url', 'Portofolio'],
] as const
const fields = {
  experiences: [['position', 'Posisi'], ['company_or_project', 'Perusahaan atau proyek'], ['period', 'Periode'], ['city_country', 'Lokasi'], ['bullet_points', 'Pencapaian, satu per baris']],
  educations: [['institution', 'Institusi'], ['degree_and_major', 'Gelar dan jurusan'], ['period', 'Periode'], ['city_country', 'Lokasi'], ['gpa', 'IPK'], ['bullet_points', 'Pencapaian, satu per baris']],
  certifications: [['title', 'Nama sertifikasi'], ['organization', 'Organisasi'], ['year', 'Tahun']],
} as const
type ListKey = keyof typeof fields
type Section = 'identity' | 'summary' | ListKey | 'skills'
const order: Section[] = ['identity', 'summary', 'experiences', 'educations', 'certifications', 'skills']
const listKeys: ListKey[] = ['experiences', 'educations', 'certifications']
type FormKey = typeof identity[number][0] | 'summary' | 'technical_skills' | 'soft_skills'
type Draft = Record<FormKey, string>
type Items = Record<ListKey, ResumeItem[]>
type Editor = { section: Section; index?: number } | null
const copy = {
  id: { outline: 'Isi resume', identity: 'Profil & kontak', summary: 'Ringkasan profesional', skills: 'Keahlian', edit: 'Edit', done: 'Selesai', add: 'Tambah entri', draft: 'Perubahan belum disimpan', emptyIdentity: 'Lengkapi profil', emptySummary: 'Tambahkan ringkasan profesional.', emptyItems: 'Belum ada entri.', emptySkills: 'Tambahkan keahlian.', untitled: 'Entri tanpa judul', soft: 'Keahlian interpersonal', required: 'Isi nama lengkap sebelum menyimpan.', discard: 'Muat versi terbaru? Perubahan yang belum disimpan akan hilang.', reloadError: 'Versi terbaru gagal dimuat. Draf Anda tetap ada.', saved: 'Resume tersimpan.', saving: 'Menyimpan…', contact: 'Kontak', region: 'Dokumen resume' },
  en: { outline: 'Contents', identity: 'Profile & contact', summary: 'Professional summary', skills: 'Skills', edit: 'Edit', done: 'Done', add: 'Add entry', draft: 'Unsaved changes', emptyIdentity: 'Complete your profile', emptySummary: 'Add a professional summary.', emptyItems: 'No entries yet.', emptySkills: 'Add your skills.', untitled: 'Untitled entry', soft: 'Soft skills', required: 'Enter your full name before saving.', discard: 'Reload the latest version? Unsaved changes will be lost.', reloadError: 'Could not load the latest version. Your draft is still here.', saved: 'Resume saved.', saving: 'Saving…', contact: 'Contact', region: 'Resume document' },
  ja: { outline: '目次', identity: 'プロフィール・連絡先', summary: '職務要約', skills: 'スキル', edit: '編集', done: '完了', add: '項目を追加', draft: '未保存の変更', emptyIdentity: 'プロフィールを入力', emptySummary: '職務要約を追加してください。', emptyItems: 'まだ登録されていません。', emptySkills: 'スキルを追加してください。', untitled: '無題の項目', soft: 'ソフトスキル', required: '保存する前に氏名を入力してください。', discard: '最新版を読み込みますか？未保存の変更は失われます。', reloadError: '最新版を読み込めませんでした。下書きは保持されています。', saved: '履歴書を保存しました。', saving: '保存中…', contact: '連絡先', region: '履歴書' },
  ko: { outline: '목차', identity: '프로필 및 연락처', summary: '경력 요약', skills: '역량', edit: '편집', done: '완료', add: '항목 추가', draft: '저장하지 않은 변경 사항', emptyIdentity: '프로필을 입력하세요', emptySummary: '경력 요약을 추가하세요.', emptyItems: '등록된 항목이 없습니다.', emptySkills: '역량을 추가하세요.', untitled: '제목 없는 항목', soft: '대인 관계 역량', required: '저장하기 전에 성명을 입력하세요.', discard: '최신 버전을 불러올까요? 저장하지 않은 변경 사항은 사라집니다.', reloadError: '최신 버전을 불러오지 못했습니다. 초안은 그대로 유지됩니다.', saved: '이력서를 저장했습니다.', saving: '저장 중…', contact: '연락처', region: '이력서' },
} satisfies Record<Locale, Record<string, string>>
const lines = textLines
const text = (v: unknown) => Array.isArray(v) ? v.filter(x => typeof x === 'string').join('\n') : typeof v === 'string' ? v : ''
const safeLink = (v: string) => { try { const u = new URL(v); return /^(https?):$/.test(u.protocol) ? u.href : undefined } catch { return undefined } }
function createDraft(row: Row): Draft {
  return { ...Object.fromEntries(identity.map(([key]) => [key, text(row[key])])), summary: text(row.summary),
    technical_skills: text(asList(row.technical_skills)), soft_skills: text(asList(row.soft_skills)) } as Draft
}
function createItems(row: Row): Items {
  const read = (key: ListKey) => readResumeItems(row[key])
  return { experiences: read('experiences'), educations: read('educations'), certifications: read('certifications') }
}
function ResumeDocument({ user }: { user: User }) {
  const { locale, label } = useLanguage(), t = copy[locale]
  const [record, setRecord] = useState<Row | null>(null)
  const [draft, setDraft] = useState<Draft>(() => createDraft({}))
  const [items, setItems] = useState<Items>(() => createItems({}))
  const [editor, setEditor] = useState<Editor>(null), [active, setActive] = useState<Section>('identity')
  const [dirty, setDirty] = useState(false), [busy, setBusy] = useState(false), [loading, setLoading] = useState(true)
  const [notice, setNotice] = useState<'' | 'loadError' | 'reloadError' | 'saveError' | 'conflict' | 'unchanged' | 'required' | 'saved'>('')
  const [revision, setRevision] = useState(0)
  const lock = useRef(false), shell = useRef<HTMLFormElement>(null)
  const alive = useRef(true), hasDraft = useRef(false), userRef = useRef(user)
  userRef.current = user
  useEffect(() => { alive.current = true; return () => { alive.current = false } }, [])
  useEffect(() => {
    const abort = new AbortController()
    setLoading(true)
    void (async () => {
      try {
        const { data, error } = await supabase.from('user_resumes').select('*').eq('user_id', user.id).abortSignal(abort.signal).maybeSingle()
        if (abort.signal.aborted) return
        if (error) throw error
        const row = data ?? { full_name: String(userRef.current.user_metadata?.full_name || ''), email: userRef.current.email ?? '' }
        setRecord(row); setDraft(createDraft(row)); setItems(createItems(row)); hasDraft.current = true
        setEditor(null); setDirty(false); setNotice('')
      } catch { if (!abort.signal.aborted) setNotice(hasDraft.current ? 'reloadError' : 'loadError') }
      finally { if (!abort.signal.aborted) setLoading(false) }
    })()
    return () => abort.abort()
  }, [user.id, revision])
  const title = (s: Section) => s === 'identity' || s === 'summary' || s === 'skills' ? t[s] : label({ experiences: 'Pengalaman', educations: 'Pendidikan', certifications: 'Sertifikasi' }[s])
  function mark() { setDirty(true); setNotice('') }
  function update(key: FormKey, value: string) { mark(); setDraft(d => ({ ...d, [key]: value })) }
  function open(section: Section, index?: number) {
    setEditor({ section, index }); setActive(section)
    requestAnimationFrame(() => shell.current?.querySelector<HTMLElement>('[data-resume-editor] input, [data-resume-editor] textarea')?.focus())
  }
  function jump(section: Section) {
    setActive(section)
    const target = shell.current?.querySelector<HTMLElement>('#resume-title-' + section)
    target?.focus({ preventScroll: true }); target?.scrollIntoView({ block: 'start' })
  }
  function done(section: Section, index?: number) {
    setEditor(null)
    requestAnimationFrame(() => shell.current?.querySelector<HTMLButtonElement>('[data-open="' + section + (index == null ? '' : '-' + index) + '"]')?.focus())
  }
  async function save(event: FormEvent) {
    event.preventDefault()
    if (!record || lock.current || loading) return
    if (!draft.full_name.trim()) { setNotice('required'); open('identity'); return }
    lock.current = true; setBusy(true); setNotice('')
    try {
      const exists = typeof record.id === 'string'
      const values: Row = { ...Object.fromEntries(identity.map(([key]) => [key, draft[key].trim()])), summary: draft.summary.trim() }
      const changes: Row = {}
      for (const [key, value] of Object.entries(values)) {
        if (!exists || normalizedText(record[key]) !== value) changes[key] = value
      }
      for (const key of ['technical_skills', 'soft_skills'] as const) {
        const value = exists ? replaceVisibleLines(record[key], draft[key]) : lines(draft[key])
        if (!exists || !sameValue(record[key], value)) changes[key] = value
      }
      for (const key of listKeys) {
        const value = editedResumeItems(record[key], items[key])
        if (!exists || !sameValue(record[key], value)) changes[key] = value ?? []
      }
      if (exists && !Object.keys(changes).length) {
        setDirty(false); setNotice('unchanged'); return
      }
      const { data, error } = exists
        ? await versionedPatch({ table: 'user_resumes', owner: user.id, id: String(record.id) },
          record, Object.keys(changes), () => changes)
        : await supabase.from('user_resumes').insert({ ...changes, updated_at: new Date().toISOString(), user_id: user.id })
          .select('*').maybeSingle()
      if (error || !data) throw error ?? new Error()
      if (!alive.current) return
      setRecord(data); setDraft(createDraft(data)); setItems(createItems(data)); setEditor(null); setDirty(false); setNotice('saved')
    } catch (cause) { if (alive.current) setNotice(cause instanceof EditConflict ? 'conflict' : 'saveError') }
    finally { lock.current = false; if (alive.current) setBusy(false) }
  }
  const disabled = busy || loading
  function reload() { if (!dirty || window.confirm(t.discard)) setRevision(v => v + 1) }
  if (!record) return <section className="feature-panel cv-load">
    <p role={notice === 'loadError' ? 'alert' : 'status'}>{label(notice === 'loadError' ? 'Resume gagal dimuat.' : 'Memuat resume.')}</p>
    {notice === 'loadError' && <button type="button" className="secondary" onClick={reload}>{label('Muat ulang')}</button>}
  </section>
  function editButton(s: Section, i?: number) {
    return <button type="button" className="cv-edit" disabled={disabled} data-open={s + (i == null ? '' : '-' + i)}
      aria-label={t.edit + ': ' + title(s) + (i == null ? '' : ' ' + (i + 1))} onClick={() => open(s, i)}>
      <Pencil size={14} aria-hidden="true" /><span>{t.edit}</span></button>
  }
  const doneButton = (s: Section, i?: number) => <button type="button" className="cv-done" disabled={disabled} onClick={() => done(s, i)}><Check size={15} aria-hidden="true" />{t.done}</button>
  function sectionHeading(s: Section, action?: React.ReactNode) {
    return <header className="cv-section-head"><h2 id={'resume-title-' + s} tabIndex={-1}>{title(s)}</h2>{action}</header>
  }
  const editing = (s: Section, i?: number) => editor?.section === s && editor.index === i
  function add(key: ListKey) {
    const i = items[key].length
    setItems(prev => ({ ...prev, [key]: [...prev[key], { id: crypto.randomUUID() }] })); mark(); open(key, i)
  }
  const feedback = notice === 'saved' ? t.saved : notice === 'unchanged' ? label(unchangedMessage)
    : notice === 'conflict' ? label(conflictMessage) : notice === 'required' ? t.required : notice === 'saveError'
    ? label('Resume gagal disimpan. Jika diedit di perangkat lain, muat ulang sebelum menyimpan lagi.') : notice === 'reloadError' ? t.reloadError : ''
  return <form onSubmit={save} noValidate className="cv-workspace" ref={shell} aria-label={t.region} aria-busy={disabled}>
    <aside className="cv-rail">
      <h2 className="cv-outline-label">{t.outline}</h2>
      <nav className="cv-outline" aria-label={t.outline}>{order.map((s, i) =>
        <button key={s} type="button" aria-current={active === s ? 'location' : undefined} onClick={() => jump(s)}>
          <span aria-hidden="true">{String(i + 1).padStart(2, '0')}</span>{title(s)}</button>)}</nav>
      <label className="cv-jump">{t.outline}<select value={active} onChange={e => jump(e.target.value as Section)}>{order.map(s => <option key={s} value={s}>{title(s)}</option>)}</select></label>
      <div className="cv-save"><button type="submit" className="primary" disabled={disabled} aria-label={busy ? t.saving : label('Simpan resume')}><Save size={16} aria-hidden="true" />{busy ? t.saving : label('Simpan')}</button>
        {dirty && !feedback && <small>{t.draft}</small>}
        {feedback && <p role={notice === 'saved' || notice === 'unchanged' ? 'status' : 'alert'}>{feedback}</p>}
        {(notice === 'saveError' || notice === 'conflict' || notice === 'reloadError') && <button type="button" disabled={disabled} onClick={reload}>{label('Muat versi terbaru')}</button>}
      </div>
    </aside>
    <article className="cv-document">
      <section className="cv-identity" onFocus={() => setActive('identity')}>
        {sectionHeading('identity', editing('identity') ? doneButton('identity') : editButton('identity'))}
        {editing('identity') ? <fieldset className="cv-fields" data-resume-editor disabled={disabled}><legend>{t.identity}</legend>
          {identity.map(([key, name]) => <label key={key}>{label(name)}{key === 'full_name' && <span aria-hidden="true"> *</span>}
            <input name={key} required={key === 'full_name'} value={draft[key]} onChange={e => update(key, e.target.value)} /></label>)}</fieldset>
          : <div className="cv-heading"><h3>{draft.full_name.trim() || t.emptyIdentity}</h3>
            {draft.target_job_position && <p className="cv-role">{draft.target_job_position}</p>}
            <ul className="cv-contact" aria-label={t.contact}>{([
              ['city_country', MapPin], ['email', Mail], ['phone_number', Phone],
            ] as const).map(([key, Icon]) => draft[key] && <li key={key}><Icon size={14} aria-hidden="true" />{draft[key]}</li>)}
            {(['linkedin_url', 'portfolio_url'] as const).map(key => draft[key] && <li key={key}>{safeLink(draft[key]) ? <a href={safeLink(draft[key])} target="_blank" rel="noopener noreferrer">{label(key === 'linkedin_url' ? 'LinkedIn' : 'Portofolio')}<ArrowUpRight size={13} aria-hidden="true" /></a> : draft[key]}</li>)}</ul>
          </div>}
      </section>
      <section className="cv-section" onFocus={() => setActive('summary')}>
        {sectionHeading('summary', editing('summary') ? doneButton('summary') : editButton('summary'))}
        {editing('summary') ? <fieldset className="cv-fields" disabled={disabled} data-resume-editor><legend>{t.summary}</legend><label className="cv-wide">{label('Ringkasan')}<textarea name="summary" rows={5} value={draft.summary} onChange={e => update('summary', e.target.value)} /></label></fieldset>
          : <p className={draft.summary ? 'cv-prose' : 'cv-empty'}>{draft.summary || t.emptySummary}</p>}
      </section>
      {listKeys.map(key => <section className="cv-section" key={key} onFocus={() => setActive(key)}>
        {sectionHeading(key, <button type="button" className="cv-add" disabled={disabled} onClick={() => add(key)} aria-label={t.add + ': ' + title(key)}><Plus size={15} aria-hidden="true" />{label('Tambah')}</button>)}
        {items[key].length === 0 ? <p className="cv-empty">{t.emptyItems}</p> : <ol className="cv-entries">{items[key].map((item, i) => {
          const [a, b, period] = fields[key], name = text(item[a[0]]) || t.untitled
          const details = [text(item[b[0]]), text(item.city_country), key === 'educations' && text(item.gpa) && label('IPK') + ' ' + text(item.gpa)].filter(Boolean)
          return <li key={resumeItemKey(item, i)}>{editing(key, i) ? <div className="cv-entry-edit">
            <fieldset className="cv-fields" disabled={disabled} data-resume-editor><legend>{title(key)} {i + 1}</legend>{fields[key].map(([field, name]) => {
              const set = (value: string) => { mark(); setItems(prev => ({ ...prev, [key]: prev[key].map((entry, index) => index === i ? { ...entry, [field]: field === 'bullet_points' ? value.split('\n') : value } : entry) })) }
              return <label key={field} className={field === 'bullet_points' ? 'cv-wide' : undefined}>{label(name)}{field === 'bullet_points'
                ? <textarea rows={3} value={text(item[field])} onChange={e => set(e.target.value)} /> : <input value={text(item[field])} onChange={e => set(e.target.value)} />}</label>
            })}</fieldset>
            <div className="cv-entry-actions"><button type="button" className="cv-remove" disabled={disabled} onClick={() => { mark(); setItems(prev => ({ ...prev, [key]: prev[key].filter((_, n) => n !== i) })); setEditor(null); requestAnimationFrame(() => jump(key)) }}><Trash2 size={15} aria-hidden="true" />{label('Hapus entri')}</button>{doneButton(key, i)}</div>
          </div> : <><div className="cv-entry-head"><div><h3>{name}</h3>{details.length > 0 && <p>{details.join(' · ')}</p>}</div>
            <div className="cv-entry-meta">{text(item[period[0]]) && <span>{text(item[period[0]])}</span>}{editButton(key, i)}</div></div>
            {key !== 'certifications' && lines(text(item.bullet_points)).length > 0 && <ul className="cv-bullets">{lines(text(item.bullet_points)).map((line, n) => <li key={n}>{line}</li>)}</ul>}</>}</li>
        })}</ol>}
      </section>)}
      <section className="cv-section" onFocus={() => setActive('skills')}>
        {sectionHeading('skills', editing('skills') ? doneButton('skills') : editButton('skills'))}
        {editing('skills') ? <fieldset className="cv-fields" disabled={disabled} data-resume-editor><legend>{t.skills}</legend>
          {(['technical_skills', 'soft_skills'] as const).map(key => <label key={key}>{key === 'technical_skills' ? label('Keahlian teknis') : t.soft}
            <textarea rows={4} name={key} value={draft[key]} placeholder={label('Satu keahlian per baris')} onChange={e => update(key, e.target.value)} /></label>)}</fieldset>
          : !lines(draft.technical_skills).length && !lines(draft.soft_skills).length ? <p className="cv-empty">{t.emptySkills}</p> :
          <dl className="cv-skill-list">{(['technical_skills', 'soft_skills'] as const).map(key => lines(draft[key]).length > 0 && <div key={key}><dt>{key === 'technical_skills' ? label('Keahlian teknis') : t.soft}</dt><dd>{lines(draft[key]).join(' · ')}</dd></div>)}</dl>}
      </section>
    </article>
  </form>
}
export default function Resume({ user }: { user: User }) { return <ResumeDocument key={user.id} user={user} /> }
