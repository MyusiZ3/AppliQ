import { useLanguage, type Locale } from './Language'
import { useEffect, useRef, useState, type FormEvent } from 'react'
import { ArrowDownWideNarrow, BriefcaseBusiness, Building2, ChevronDown, ChevronLeft, ChevronRight, LayoutGrid, Link2, List, Pencil, Plus, RotateCcw, Search, Upload, X } from 'lucide-react'
import { CompanyAvatar, type DriveIndex } from './Avatars'
import type { Application } from './applications'
import { supabase } from './client'
import { imageFromLink, renameCompanyLogo, saveCompanyLogo } from './companyLogos'
import { EditConflict, normalizedText } from './editPatch'
import { changeCompanyAbout, readCompany, renameCompanyProfile, RenameUnverified, type Company } from './companyEdits'

type CompanyFilter = 'all' | 'linked' | 'unlinked'
type CompanyOrder = 'name-asc' | 'name-desc' | 'applications'
const companyPageSize = 12
const key = (value: string) => value.trim().replace(/\s+/g, ' ').toLowerCase()
const companyLabels = {
  "id": {
    "filter": "Filter perusahaan",
    "all": "Semua",
    "linked": "Ada lamaran",
    "unlinked": "Tanpa lamaran",
    "sort": "Urutkan perusahaan",
    "az": "Nama A-Z",
    "za": "Nama Z-A",
    "most": "Lamaran terbanyak",
    "layout": "Tampilan perusahaan",
    "cards": "Kartu",
    "list": "Daftar",
    "previous": "Sebelumnya",
    "next": "Berikutnya",
    "emptyHint": "Perusahaan otomatis tercatat ketika kamu menambahkan lamaran.",
    "noMatches": "Perusahaan tidak ditemukan.",
    "reset": "Reset pencarian dan filter",
    "empty": "Belum ada perusahaan.",
    "loading": "Memuat perusahaan.",
    "add": "Tambah lamaran",
    "search": "Cari perusahaan",
    "clear": "Hapus pencarian",
    "about": "Tentang perusahaan",
    "edit": "Edit perusahaan",
    "retry": "Muat ulang"
  },
  "en": {
    "filter": "Company filters",
    "all": "All",
    "linked": "With applications",
    "unlinked": "No applications",
    "sort": "Sort companies",
    "az": "Name A-Z",
    "za": "Name Z-A",
    "most": "Most applications",
    "layout": "Company layout",
    "cards": "Cards",
    "list": "List",
    "previous": "Previous",
    "next": "Next",
    "emptyHint": "Company profiles are created automatically when you add an application.",
    "noMatches": "No matching companies.",
    "reset": "Reset search and filters",
    "empty": "No companies yet.",
    "loading": "Loading companies.",
    "add": "Add application",
    "search": "Search companies",
    "clear": "Clear search",
    "about": "About the company",
    "edit": "Edit company",
    "retry": "Reload"
  },
  "ja": {
    "filter": "\u4f01\u696d\u306e\u7d5e\u308a\u8fbc\u307f",
    "all": "\u3059\u3079\u3066",
    "linked": "\u5fdc\u52df\u3042\u308a",
    "unlinked": "\u5fdc\u52df\u306a\u3057",
    "sort": "\u4f01\u696d\u306e\u4e26\u3079\u66ff\u3048",
    "az": "\u4f01\u696d\u540d A-Z",
    "za": "\u4f01\u696d\u540d Z-A",
    "most": "\u5fdc\u52df\u6570\u304c\u591a\u3044\u9806",
    "layout": "\u4f01\u696d\u4e00\u89a7\u306e\u8868\u793a\u5f62\u5f0f",
    "cards": "\u30ab\u30fc\u30c9",
    "list": "\u4e00\u89a7",
    "previous": "\u524d\u3078",
    "next": "\u6b21\u3078",
    "emptyHint": "\u5fdc\u52df\u3092\u8ffd\u52a0\u3059\u308b\u3068\u4f01\u696d\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u304c\u81ea\u52d5\u3067\u4f5c\u6210\u3055\u308c\u307e\u3059\u3002",
    "noMatches": "\u8a72\u5f53\u3059\u308b\u4f01\u696d\u304c\u3042\u308a\u307e\u305b\u3093\u3002",
    "reset": "\u691c\u7d22\u3068\u7d5e\u308a\u8fbc\u307f\u3092\u30ea\u30bb\u30c3\u30c8",
    "empty": "\u4f01\u696d\u304c\u307e\u3060\u3042\u308a\u307e\u305b\u3093\u3002",
    "loading": "\u4f01\u696d\u3092\u8aad\u307f\u8fbc\u3093\u3067\u3044\u307e\u3059\u3002",
    "add": "\u5fdc\u52df\u3092\u8ffd\u52a0",
    "search": "\u4f01\u696d\u3092\u691c\u7d22",
    "clear": "\u691c\u7d22\u3092\u30af\u30ea\u30a2",
    "about": "\u4f01\u696d\u306b\u3064\u3044\u3066",
    "edit": "\u4f01\u696d\u3092\u7de8\u96c6",
    "retry": "\u518d\u8aad\u307f\u8fbc\u307f"
  },
  "ko": {
    "filter": "\ud68c\uc0ac \ud544\ud130",
    "all": "\ubaa8\ub450",
    "linked": "\uc9c0\uc6d0 \ub0b4\uc5ed \uc788\uc74c",
    "unlinked": "\uc9c0\uc6d0 \ub0b4\uc5ed \uc5c6\uc74c",
    "sort": "\ud68c\uc0ac \uc815\ub82c",
    "az": "\ud68c\uc0ac\uba85 A-Z",
    "za": "\ud68c\uc0ac\uba85 Z-A",
    "most": "\uc9c0\uc6d0 \uac74\uc218\uc21c",
    "layout": "\ud68c\uc0ac \ubaa9\ub85d \ubcf4\uae30 \ubc29\uc2dd",
    "cards": "\uce74\ub4dc",
    "list": "\ubaa9\ub85d",
    "previous": "\uc774\uc804",
    "next": "\ub2e4\uc74c",
    "emptyHint": "\uc9c0\uc6d0\uc744 \ucd94\uac00\ud558\uba74 \ud68c\uc0ac \ud504\ub85c\ud544\uc774 \uc790\ub3d9\uc73c\ub85c \uc0dd\uc131\ub429\ub2c8\ub2e4.",
    "noMatches": "\uac80\uc0c9 \uc870\uac74\uc5d0 \ub9de\ub294 \ud68c\uc0ac\uac00 \uc5c6\uc2b5\ub2c8\ub2e4.",
    "reset": "\uac80\uc0c9 \ubc0f \ud544\ud130 \ucd08\uae30\ud654",
    "empty": "\uc544\uc9c1 \ud68c\uc0ac\uac00 \uc5c6\uc2b5\ub2c8\ub2e4.",
    "loading": "\ud68c\uc0ac \ubaa9\ub85d\uc744 \ubd88\ub7ec\uc624\ub294 \uc911\uc785\ub2c8\ub2e4.",
    "add": "\uc9c0\uc6d0 \ucd94\uac00",
    "search": "\ud68c\uc0ac \uac80\uc0c9",
    "clear": "\uac80\uc0c9 \uc9c0\uc6b0\uae30",
    "about": "\ud68c\uc0ac \uc18c\uac1c",
    "edit": "\ud68c\uc0ac \ud3b8\uc9d1",
    "retry": "\uc0c8\ub85c\uace0\uce68"
  }
} as const

function applicationCount(count: number, locale: Locale) {
  const n = count.toLocaleString(locale)
  if (locale === 'ja') return n + '\u4ef6\u306e\u5fdc\u52df'
  if (locale === 'ko') return n + '\uac74\uc758 \uc9c0\uc6d0'
  if (locale === 'en') return n + (count === 1 ? ' application' : ' applications')
  return n + ' lamaran'
}

function companyRange(from: number, to: number, total: number, locale: Locale) {
  const n = (value: number) => value.toLocaleString(locale)
  const range = n(from) + '\u2013' + n(to)
  if (locale === 'ja') return '\u5168' + n(total) + '\u793e\u4e2d ' + range + '\u793e'
  if (locale === 'ko') return '\uc804\uccb4 ' + n(total) + '\uac1c \ud68c\uc0ac \uc911 ' + range + '\uac1c'
  if (locale === 'en') return range + ' of ' + n(total) + (total === 1 ? ' company' : ' companies')
  return range + ' dari ' + n(total) + ' perusahaan'
}

export default function Companies({ owner, rows, index, token, onChange, onLogoSaved, onAddApplication }: {
  owner: string
  rows: Application[]
  index: DriveIndex
  token: string | null
  onChange: () => void
  onLogoSaved: () => void
  onAddApplication: () => void
}) {
  const { locale, label: l10n } = useLanguage()
  const labels = companyLabels[locale]
  const [profiles, setProfiles] = useState<Company[]>([])
  const [editing, setEditing] = useState<Company>()
  const dialog = useRef<HTMLDialogElement>(null)
  const picker = useRef<HTMLInputElement>(null)
  const [preview, setPreview] = useState('')
  const [linkOpen, setLinkOpen] = useState(false)
  useEffect(() => () => { if (preview) URL.revokeObjectURL(preview) }, [preview])

  function resetLogo() {
    if (picker.current) picker.current.value = ''
    setPreview('')
    setLinkOpen(false)
    setEditError('')
  }

  const [dirty, setDirty] = useState(false)
  const [editError, setEditError] = useState('')
  useEffect(() => {
    if (editError) dialog.current?.querySelector('[role="alert"]')?.scrollIntoView({ block: 'nearest' })
  }, [editError])
  const [loading, setLoading] = useState(true)
  const [busy, setBusy] = useState(false)
  const saveLock = useRef(false)
  const [reloadRequired, setReloadRequired] = useState(false)
  const [error, setError] = useState('')
  const [query, setQuery] = useState('')
  const [filter, setFilter] = useState<CompanyFilter>('all')
  const [order, setOrder] = useState<CompanyOrder>('name-asc')
  const [view, setView] = useState<'grid' | 'list'>('grid')
  const [page, setPage] = useState(1)
  const searchInput = useRef<HTMLInputElement>(null)
  const [revision, setRevision] = useState(0)
  // An application may auto-create a company profile while this screen is open.
  const linkedCompanyKey = JSON.stringify([...new Set(rows.map(row => key(row.company_name)))].sort())
  useEffect(() => {
    const node = dialog.current
    if (!node) return
    if (editing && !node.open) node.showModal()
    if (!editing && node.open) node.close()
  }, [editing])

  function closeEditor() {
    if (busy || (dirty && !window.confirm(l10n('Buang perubahan perusahaan yang belum disimpan?')))) return false
    resetLogo()
    setEditing(undefined)
    setEditError('')
    setReloadRequired(false)
    setDirty(false)
    return true
  }
  useEffect(() => {
    const abort = new AbortController()
    setLoading(true)
    setError('')
    async function load() {
      const list: Company[] = []
      const pageSize = 500
      for (;;) {
        const { data, error } = await supabase.from('company_profiles').select('id,name,about')
          .eq('user_id', owner).order('name').order('id').range(list.length, list.length + pageSize - 1)
          .abortSignal(abort.signal)
        if (error) throw error
        list.push(...data)
        if (data.length < pageSize) return list
      }
    }
    load().then(list => {
      if (!abort.signal.aborted) setProfiles(list)
    }).catch(() => {
      if (!abort.signal.aborted) setError('Profil perusahaan gagal dimuat.')
    }).finally(() => {
      if (!abort.signal.aborted) setLoading(false)
    })
    return () => abort.abort()
  }, [owner, revision, linkedCompanyKey])

  async function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!editing || busy || saveLock.current || reloadRequired) return
    const form = event.currentTarget
    const data = new FormData(form)
    const name = String(data.get('name') ?? '').trim()
    const about = String(data.get('about') ?? '').trim()
    const file = data.get('logo-file')
    const link = String(data.get('logo-link') ?? '').trim()
    const hasLogo = (file instanceof File && file.size > 0) || !!link
    if (!name) return setEditError('Masukkan nama perusahaan.')
    if (hasLogo && !token) return setEditError('Hubungkan Google Drive untuk menyimpan logo.')
    const rename = name !== normalizedText(editing.name)
    const editAbout = about !== normalizedText(editing.about)
    if (!rename && !editAbout && !hasLogo) {
      resetLogo(); setEditing(undefined); setDirty(false); return
    }
    saveLock.current = true
    setBusy(true)
    setEditError('')
    let canonical = editing
    let renamed = false
    let profileSaved = false
    let logoNotice = ''
    function showCanonical(row: Company, retainAbout = false) {
      setProfiles(list => list.map(item => item.id === row.id ? row : item)
        .sort((a, b) => a.name.localeCompare(b.name, 'id')))
      // A partial success must never retry the already committed rename.
      setEditing(retainAbout ? { ...row, about: editing!.about } : row)
      const nameInput = form.elements.namedItem('name') as HTMLInputElement | null
      const aboutInput = form.elements.namedItem('about') as HTMLTextAreaElement | null
      if (nameInput) nameInput.value = row.name
      if (aboutInput && !retainAbout) aboutInput.value = row.about ?? ''
    }
    try {
      if (rename) {
        canonical = await renameCompanyProfile(owner, editing, name)
        renamed = true
        profileSaved = true
        showCanonical(canonical, editAbout)
        onChange()
        if (key(canonical.name) !== key(editing.name)) {
          try {
            await renameCompanyLogo(owner, editing.name, canonical.name, token)
            if (!token) logoNotice = 'Profil tersimpan. Hubungkan Drive untuk memindahkan logo ke nama baru di perangkat lain.'
            onLogoSaved()
          } catch {
            logoNotice = 'Profil tersimpan, tetapi logo belum ikut berganti nama di Drive.'
          }
        }
      }
      if (editAbout) {
        canonical = await changeCompanyAbout(owner, { ...canonical, about: editing.about }, about)
        profileSaved = true
        showCanonical(canonical)
        onChange()
      }
      if (hasLogo && token) {
        // Logo-only changes never call a database write; use the current name
        // of the same company, not an obsolete name cached on this device.
        if (!profileSaved) {
          canonical = await readCompany(owner, editing.id)
          if (canonical.name !== editing.name) throw new EditConflict()
          showCanonical(canonical)
        }
        try {
          const source = file instanceof File && file.size ? file : await imageFromLink(link, token)
          await saveCompanyLogo(owner, canonical.name, source, token)
          onLogoSaved()
          logoNotice = ''
        } catch (cause) {
          logoNotice = cause instanceof Error ? cause.message : 'Logo gagal disimpan ke Drive.'
        }
      }
      setDirty(Boolean(logoNotice && hasLogo))
      if (logoNotice && hasLogo) {
        setEditError((profileSaved ? l10n('Profil tersimpan.') + ' ' : '') + l10n(logoNotice))
        return
      }
      resetLogo()
      setEditing(undefined)
      if (logoNotice) setError(logoNotice)
    } catch (cause) {
      if (renamed && editAbout) {
        // Rename was verified, but the independent description write was not.
        // Keep the user's description draft and the original about guard.
        setEditError('Nama perusahaan tersimpan. Penyimpanan deskripsi belum terkonfirmasi. Muat ulang sebelum mencoba lagi.')
        setReloadRequired(true)
      } else if (cause instanceof EditConflict || cause instanceof RenameUnverified) {
        setEditError(cause.message)
        setReloadRequired(true)
      } else {
        setEditError(profileSaved
          ? 'Profil tersimpan, tetapi logo belum tersimpan. Coba lagi dari panel ini.'
          : 'Gagal menyimpan. Periksa koneksi dan pastikan nama belum dipakai.')
      }
    } finally {
      saveLock.current = false
      setBusy(false)
    }
  }

  const counts = new Map<string, number>()
  for (const row of rows) {
    const name = key(row.company_name)
    counts.set(name, (counts.get(name) ?? 0) + 1)
  }
  const countFor = (company: Company) => counts.get(key(company.name)) ?? 0
  const term = key(query)
  const matches = profiles.filter(company => key(company.name).includes(term))
  const withApplications = matches.filter(company => countFor(company) > 0).length
  const filters = [
    { value: 'all', label: labels.all, count: matches.length },
    { value: 'linked', label: labels.linked, count: withApplications },
    { value: 'unlinked', label: labels.unlinked, count: matches.length - withApplications },
  ] as const
  const collator = new Intl.Collator(locale, { sensitivity: 'base', numeric: true })
  const results = matches.filter(company => filter === 'all' ||
    (filter === 'linked' ? countFor(company) > 0 : countFor(company) === 0))
    .sort((a, b) => {
      const byName = collator.compare(a.name, b.name)
      if (order === 'name-desc') return -byName
      if (order === 'applications') return countFor(b) - countFor(a) || byName
      return byName
    })
  const pages = Math.max(1, Math.ceil(results.length / companyPageSize))
  const currentPage = Math.min(page, pages)
  const offset = (currentPage - 1) * companyPageSize
  const visible = results.slice(offset, offset + companyPageSize)
  useEffect(() => setPage(value => Math.min(value, pages)), [pages])

  function openEditor(company: Company) {
    setEditing(company)
    setReloadRequired(false)
    setError('')
    setEditError('')
    setDirty(false)
  }

  function resetResults() {
    setQuery('')
    setFilter('all')
    setPage(1)
    searchInput.current?.focus()
  }

  return <section className="feature-panel company-browser" aria-label={l10n("Perusahaan")} aria-busy={loading}>
    <div className="filters" role="group" aria-label={labels.filter}>
      {filters.map(option => (
        <button key={option.value} type="button" aria-pressed={filter === option.value}
          onClick={() => { setFilter(option.value); setPage(1) }}>
          {option.label}<span>{option.count.toLocaleString(locale)}</span>
        </button>
      ))}
    </div>
    <div className="tools company-tools">
      <div className="search" role="search">
        <Search aria-hidden="true" />
        <input ref={searchInput} aria-label={labels.search} placeholder={labels.search} value={query}
          onChange={event => { setQuery(event.target.value); setPage(1) }} />
        {query && <button type="button" aria-label={labels.clear} onClick={() => {
          setQuery(''); setPage(1); searchInput.current?.focus()
        }}><X aria-hidden="true" /></button>}
      </div>
      <label className="choice company-order"><ArrowDownWideNarrow aria-hidden="true" />
        <select value={order} aria-label={labels.sort} onChange={event => {
          setOrder(event.target.value as CompanyOrder); setPage(1)
        }}>
          <option value="name-asc">{labels.az}</option>
          <option value="name-desc">{labels.za}</option>
          <option value="applications">{labels.most}</option>
        </select><ChevronDown aria-hidden="true" />
      </label>
      <div className="view-switch" data-view={view} role="group" aria-label={labels.layout}>
        <button type="button" aria-label={labels.cards} aria-pressed={view === 'grid'} onClick={() => setView('grid')}><LayoutGrid aria-hidden="true" /></button>
        <button type="button" aria-label={labels.list} aria-pressed={view === 'list'} onClick={() => setView('list')}><List aria-hidden="true" /></button>
      </div>
    </div>
    {error && <p className="notice" role="alert">{l10n(error)}
      {!editing && <button onClick={() => setRevision(value => value + 1)}>{l10n("Muat ulang")}</button>}
    </p>}
    <dialog ref={dialog} className="company-dialog" aria-labelledby="company-dialog-title"
      onCancel={event => { event.preventDefault(); closeEditor() }}
      onClick={event => { if (event.target === dialog.current) closeEditor() }}>
      {editing && <form key={editing.id} onSubmit={save} onChange={() => setDirty(true)}>
        <header>
          <button type="button" disabled={busy} onClick={closeEditor}>{l10n("Batal")}</button>
          <h2 id="company-dialog-title">{l10n("Edit perusahaan")}</h2>
          <button className="company-save" disabled={busy || !dirty || reloadRequired}>{l10n(busy ? 'Proses…' : 'Simpan')}</button>
        </header>
        <fieldset disabled={busy}>
          <div className="company-logo-preview">
            {preview ? <span className="monogram"><img src={preview} alt={l10n('Pratinjau logo baru')}
              onError={() => { resetLogo(); setEditError('Gambar tidak dapat dibaca. Pilih gambar lain.') }} /></span>
              : <CompanyAvatar owner={owner} name={editing.name} index={index} token={token} showStatus />}
            {token ? <div className="logo-tools">
              <input hidden ref={picker} name="logo-file" type="file" aria-label={l10n("Pilih logo")}
                accept=".png,.webp,.jpeg,.jpg,.gif,image/png,image/webp,image/jpeg,image/gif"
                onChange={event => {
                  const image = event.target.files?.[0]
                  if (!image) return
                  if (image.size > 5 * 1024 * 1024 || !image.size) {
                    resetLogo()
                    setEditError('Pilih gambar hingga 5 MB.')
                    return
                  }
                  setLinkOpen(false)
                  setEditError('')
                  setPreview(URL.createObjectURL(image))
                }} />
              <button type="button" onClick={() => picker.current?.click()}><Upload />{l10n(preview ? 'Ganti' : 'Unggah')}</button>
              {preview ? <button type="button" onClick={resetLogo}><X />{l10n("Urungkan")}</button>
                : <button type="button" aria-expanded={linkOpen} onClick={() => setLinkOpen(value => !value)}>
                  <Link2 />{l10n("Tautan")}
                </button>}
              {!preview && <button type="button" aria-label={l10n("Cek ulang logo di Drive")} title={l10n("Cek ulang Drive")}
                onClick={onLogoSaved}><RotateCcw /></button>}
            </div> : <a className="logo-tools" href="#drive" onClick={event => {
              if (!closeEditor()) event.preventDefault()
            }}>{l10n("Hubungkan Drive untuk mengubah logo")}</a>}
            {preview && <small>{l10n("Logo baru akan disimpan ke Drive.")}</small>}
          </div>
          <div className="fields">
            {token && linkOpen && <label>{l10n("Tautan gambar")}<input name="logo-link" autoFocus inputMode="url" placeholder="https://…" /></label>}
            <label>{l10n("Nama perusahaan")}<input name="name" defaultValue={editing.name} required /></label>
            <label>{l10n("Tentang perusahaan")}<textarea name="about" maxLength={2000} rows={5}
              defaultValue={editing.about ?? ''} placeholder={l10n("Deskripsi singkat perusahaan")} /></label>
          </div>
          {editError && <p className="notice" role="alert">{l10n(editError)}</p>}
          {reloadRequired && <button type="button" className="secondary" disabled={busy}
            onClick={() => { if (closeEditor()) setRevision(value => value + 1) }}>{labels.retry}</button>}
        </fieldset>
      </form>}
    </dialog>
    {loading ? <div className="empty company-state" role="status">{labels.loading}</div> :
      visible.length ? <>
        <ul className="company-results" data-view={view}>
          {visible.map(company => {
            const count = applicationCount(countFor(company), locale)
            return <li key={company.id} className="company-result">
              <button type="button" className="company-entry" disabled={busy} aria-haspopup="dialog"
                aria-label={labels.edit + ' ' + company.name + ', ' + count} onClick={() => openEditor(company)}>
                <CompanyAvatar owner={owner} name={company.name} index={index} token={token} />
                <strong className="company-name">{company.name}</strong>
                <span className="company-application-count"><BriefcaseBusiness aria-hidden="true" />{count}</span>
                <Pencil className="company-edit-icon" aria-hidden="true" />
              </button>
              {company.about?.trim() && <details className="company-about">
                <summary aria-label={labels.about + ' ' + company.name}>
                  <span className="company-about-preview">{company.about}</span>
                  <span className="company-about-title">{labels.about}</span>
                  <ChevronDown aria-hidden="true" />
                </summary>
                <p>{company.about}</p>
              </details>}
            </li>
          })}
        </ul>
        <footer className="bar page">
          <span aria-live="polite">{companyRange(offset + 1, offset + visible.length, results.length, locale)}</span>
          {pages > 1 && <div className="actions">
            <button type="button" className="icon" aria-label={labels.previous} disabled={currentPage === 1}
              onClick={() => setPage(currentPage - 1)}><ChevronLeft aria-hidden="true" /></button>
            <span>{currentPage} / {pages}</span>
            <button type="button" className="icon" aria-label={labels.next} disabled={currentPage === pages}
              onClick={() => setPage(currentPage + 1)}><ChevronRight aria-hidden="true" /></button>
          </div>}
        </footer>
      </> : term || filter !== 'all' ? <div className="empty company-state">
        <Search aria-hidden="true" /><h3>{labels.noMatches}</h3>
        <button type="button" className="secondary" onClick={resetResults}>{labels.reset}</button>
      </div> : !error ? <div className="empty company-state">
        <Building2 aria-hidden="true" /><h3>{labels.empty}</h3>
        {!rows.length ? <>
          <p>{labels.emptyHint}</p>
          <button type="button" className="primary" onClick={onAddApplication}><Plus aria-hidden="true" />{labels.add}</button>
        </> : <button type="button" className="secondary" onClick={() => setRevision(value => value + 1)}>{labels.retry}</button>}
      </div> : null}
  </section>
}
