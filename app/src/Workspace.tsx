import { LanguageContext, saveBrowserLocale, translate, useLanguage, type Locale } from './Language'
import { useCallback, useEffect, useRef, useState } from 'react'
import {
  Star, ArrowUpRight, MailQuestion, ArrowDownWideNarrow, BriefcaseBusiness, Building2, CalendarDays, Check, ChevronDown, ChevronLeft, ChevronRight, Columns3, Settings2, Mail,
  CircleAlert, Clock3, FileCheck2, HardDrive, LayoutDashboard, LayoutGrid, Layers, List, LogOut, MessagesSquare, Plus,
  RefreshCw, Search, Send, X,
} from 'lucide-react'
import type { Session, User } from '@supabase/supabase-js'
import { listApplications, saveApplication, localDate, statuses, type Application, type Status } from './applications'
import { appUrl, driveApprovedKey, driveAutoAttemptKey, driveConsentKey, driveReturnKey, supabase } from './client'
import { useDriveLogos } from './companyLogos'
import { CompanyAvatar, initials, Photo, type DriveIndex } from './Avatars'
import Editor from './Editor'
import Agenda from './Agenda'
import Companies from './Companies'
import Resume from './Resume'
import Career from './Career'
import { Settings, preferenceKey, readPreferences, type Preferences } from './Settings'
import { AccountConfirmationDialog } from './AccountConfirmationDialog'
import { Templates } from './Templates'
import { Reports } from './Reports'
import { Notifications } from './Notifications'
import { useUpcomingSchedule } from './upcomingSchedule'
import { UpcomingSchedule } from './UpcomingSchedulePanel'
import { Activity, FollowUps, Progress, sourceLabel, Sources, WorkAnalytics } from './Insights'

const pageSize = 6
const mainFilters = [
  { value: '', icon: Layers },
  { value: 'Applied', icon: Send },
  { value: 'Interview', icon: MessagesSquare },
  { value: 'Offering', icon: FileCheck2 },
] as const
const otherFilters = statuses.filter(status => !mainFilters.some(filter => filter.value === status))
const navigationGroups = [
  { id: 'tracking', labels: { id: 'Manajemen lamaran', en: 'Application management', ja: '\u5fdc\u52df\u7ba1\u7406', ko: '\uc9c0\uc6d0 \uad00\ub9ac' } },
  { id: 'career', labels: { id: 'Alat karier', en: 'Career tools', ja: '\u30ad\u30e3\u30ea\u30a2\u30c4\u30fc\u30eb', ko: '\ucee4\ub9ac\uc5b4 \ub3c4\uad6c' } },
  { id: 'account', labels: { id: 'Akun & integrasi', en: 'Account & integrations', ja: '\u30a2\u30ab\u30a6\u30f3\u30c8\u30fb\u9023\u643a', ko: '\uacc4\uc815 \ubc0f \uc5f0\ub3d9' } },
] as const
const navigation = [
  { id: 'ringkasan', group: 'tracking', label: 'Ringkasan', english: 'Overview', icon: LayoutDashboard },
  { id: 'lamaran', group: 'tracking', label: 'Lamaran', english: 'Applications', icon: BriefcaseBusiness },
  { id: 'agenda', group: 'tracking', label: 'Agenda', english: 'Schedule', icon: CalendarDays },
  { id: 'tindak-lanjut', group: 'tracking', label: 'Tindak lanjut', english: 'Follow-ups', icon: Clock3 },
  { id: 'perusahaan', group: 'tracking', label: 'Perusahaan', english: 'Companies', icon: Building2 },
  { id: 'resume', group: 'career', label: 'Resume', english: 'Resume', icon: FileCheck2 },
  { id: 'karier', group: 'career', label: 'Karier', english: 'Career', icon: BriefcaseBusiness },
  { id: 'templat', group: 'career', label: 'Templat HR', english: 'HR templates', icon: Mail },
  { id: 'pengaturan', group: 'account', label: 'Pengaturan', english: 'Settings', icon: Settings2 },
  { id: 'drive', group: 'account', label: 'Google Drive', english: 'Google Drive', icon: HardDrive },
] as const

function exportApplications(rows: Application[], locale: Locale) {
  const cell = (value: string) => '"' + value.replace(/^([\s]*[=+@-]|[\t\r])/, "'$1").replaceAll('"', '""') + '"'
  const headers = ['Perusahaan', 'Posisi', 'Status', 'Tanggal', 'Lokasi', 'Sumber', 'Tautan', 'Catatan']
    .map(label => translate(locale, label))
  const lines = [headers,
    ...rows.map(row => [row.company_name, row.position_title, row.status, row.applied_date, row.location,
      sourceLabel(row, locale), row.job_url, row.notes])]
  const url = URL.createObjectURL(new Blob(['\ufeff' + lines.map(line => line.map(cell).join(',')).join('\r\n')], {
    type: 'text/csv;charset=utf-8',
  }))
  const link = document.createElement('a')
  link.href = url
  link.download = locale === 'en' ? 'appliq-applications.csv' : 'appliq-lamaran.csv'
  link.click()
  window.setTimeout(() => URL.revokeObjectURL(url), 1000)
}
const overviewStats = [
  { label: 'Total lamaran', status: '', icon: Layers },
  { label: 'Wawancara', status: 'Interview', icon: MessagesSquare },
  { label: 'Penawaran', status: 'Offering', icon: FileCheck2 },
  { label: 'Belum ada respons', status: 'No Response', icon: MailQuestion },
] as const

const accountProfileHash = '#pengaturan/profil'

function currentSection(hash: string) {
  return navigation.find(item => '#' + item.id === (hash === accountProfileHash ? '#pengaturan' : hash)) ?? navigation[0]
}

function focusAccountProfile() {
  const heading = document.getElementById('settings-profile-title')
  heading?.focus({ preventScroll: true })
  heading?.scrollIntoView({ block: 'nearest' })
}

function Brand() {
  const { label: l10n } = useLanguage()
  return <a className="brand" href="#ringkasan" aria-label={l10n("Ringkasan AppliQ")}>
    <img src="./appliq.png" width="40" height="40" alt="" />AppliQ
  </a>
}

function googleAvatar(user: User) {
  const identity = user.identities?.find(item => item.provider === 'google')?.identity_data
  const candidates = [identity?.picture, identity?.avatar_url, user.user_metadata.picture, user.user_metadata.avatar_url]
  for (const candidate of candidates) {
    if (typeof candidate !== 'string') continue
    try {
      const url = new URL(candidate)
      if (url.protocol === 'https:' && /(^|\.)(googleusercontent\.com|ggpht\.com)$/.test(url.hostname)) return url.href
    } catch {
      // An account can have an empty or outdated image URL.
    }
  }
}

type DriveState = ReturnType<typeof useDriveLogos>['state']

function ApplicationCard({ row, onEdit, owner, index, token, recent, onDrag }: {
  row: Application
  onEdit: () => void
  recent: boolean
  onDrag?: (event: React.DragEvent) => void
  owner: string
  index: DriveIndex
  token: string | null
}) {
  const { locale, label: l10n } = useLanguage()
  const company = row.company_name.trim()
  const day = new Date(row.applied_date + 'T00:00:00')
  const date = Number.isFinite(+day) ? new Intl.DateTimeFormat(locale, { dateStyle: 'medium' }).format(day) : '—'
  const workplace = [row.location, l10n(row.work_system)].filter(Boolean).join(' · ')
  return (
    <button className="application" draggable={!!onDrag} onDragStart={onDrag} onClick={onEdit} title={'Edit ' + row.position_title + ' · ' + company}>
      <CompanyAvatar owner={owner} name={company} index={index} token={token} />
      <span className="job-copy">
        <strong className="clip">{recent ? company : row.position_title}</strong>
        <span className="clip">{recent ? row.position_title : company}</span>
      </span>
      {recent && <>
        <span className="job-source clip">{sourceLabel(row, locale) || '—'}</span>
        <time dateTime={row.applied_date}>{date}</time>
      </>}
      <span className="badge" data-status={row.status}>{row.status}</span>
      {!recent && <span className="job-meta">
        <span className="clip">{workplace}</span>
        <time dateTime={row.applied_date}>{date}</time>
      </span>}
    </button>
  )
}

function Account({ user, profileName, english }: { user: User; profileName: string; english: boolean }) {
  const { label: l10n } = useLanguage()
  const name = String(profileName || user.user_metadata.full_name || user.email || (english ? 'User' : 'Pengguna'))
  const photo = googleAvatar(user)
  const menu = useRef<HTMLDetailsElement>(null)
  useEffect(() => {
    function outside(event: PointerEvent) {
      if (menu.current && !menu.current.contains(event.target as Node)) menu.current.open = false
    }
    document.addEventListener('pointerdown', outside)
    return () => document.removeEventListener('pointerdown', outside)
  }, [])

  return <details ref={menu} className="account" onKeyDown={event => {
    if (event.key === 'Escape' && event.currentTarget.open) {
      event.preventDefault()
      event.currentTarget.open = false
      event.currentTarget.querySelector('summary')?.focus()
    }
  }}>
    <summary aria-label={l10n('Profil akun')}>
      <span className="avatar">{initials(name)}<Photo key={photo} src={photo} /></span>
    </summary>
    <div className="popover">
      <strong>{name}</strong>
      {user.email !== name && <span>{user.email}</span>}
      <a href={accountProfileHash} onClick={event => {
        if (menu.current) menu.current.open = false
        if (window.location.hash === accountProfileHash && !event.ctrlKey && !event.metaKey && !event.shiftKey && !event.altKey) {
          event.preventDefault()
          focusAccountProfile()
        }
      }}>
        {l10n('Profil akun')}
      </a>
    </div>
  </details>
}

function Logout({ owner }: { owner: string }) {
  const { label: l10n } = useLanguage()
  const [message, setMessage] = useState('')
  const [busy, setBusy] = useState(false)
  const [confirmation, setConfirmation] = useState<{ owner: string } | null>(null)
  const intent = useRef<{ owner: string } | null>(null)
  const pending = useRef(false)

  useEffect(() => () => { intent.current = null }, [owner])

  function requestLogout() {
    if (pending.current || intent.current) return
    const request = { owner }
    intent.current = request
    setMessage('')
    setConfirmation(request)
  }

  function cancelLogout(expected: { owner: string } | null) {
    if (pending.current || intent.current !== expected) return
    intent.current = null
    setMessage('')
    setConfirmation(null)
  }

  async function logout(expected: { owner: string } | null) {
    if (pending.current || expected?.owner !== owner || intent.current !== expected) return
    pending.current = true
    setBusy(true)
    setMessage('')
    let attempted = false
    try {
      const active = await supabase.auth.getSession()
      if (active.error || active.data.session?.user.id !== owner || intent.current !== expected) {
        throw new Error('Account confirmation is no longer current')
      }
      attempted = true
      const { error } = await supabase.auth.signOut({ scope: 'local' })
      if (error) throw error
    } catch {
      // With local scope the SDK can remove this session before server revocation
      // returns. Clean up that local sign-out even if the revocation request failed.
      let ended = false
      if (attempted) {
        try {
          const current = await supabase.auth.getSession()
          ended = !current.error && current.data.session?.user.id !== owner
        } catch { /* Session state is still unconfirmed. */ }
      }
      if (!ended) {
        pending.current = false
        if (intent.current === expected) {
          setBusy(false)
          setMessage('Gagal keluar. Coba lagi.')
        }
        return
      }
    }
    // Only clear that owner's consent, not a different account signed in meanwhile.
    try {
      const approved = localStorage.getItem(driveApprovedKey)
      if (approved === owner || approved === null) {
        localStorage.removeItem(driveApprovedKey)
        localStorage.removeItem(driveAutoAttemptKey)
      }
      if (sessionStorage.getItem(driveConsentKey) === owner) sessionStorage.removeItem(driveConsentKey)
    } catch { /* Local logout succeeded. */ }
  }

  return <div className="sidebar-footer">
    <button className="logout" type="button" onClick={requestLogout} disabled={busy} aria-haspopup="dialog" aria-label={l10n("Keluar dari web")} title={l10n("Keluar dari web")}>
      <LogOut aria-hidden="true" /><span>{l10n(busy ? 'Keluar.' : 'Keluar')}</span>
    </button>
    <AccountConfirmationDialog key={owner} kind="logout" open={confirmation !== null} busy={busy}
      error={message ? l10n(message) : undefined}
      onCancel={() => cancelLogout(confirmation)} onConfirm={() => void logout(confirmation)} />
  </div>
}

function Drive({ user, state, logoCount }: { user: User; state: DriveState; logoCount: number }) {
  const { locale, label: l10n } = useLanguage()
  const [message, setMessage] = useState('')
  const [busy, setBusy] = useState(false)
  const labels: Record<DriveState, string> = {
    idle: 'Logo yang pernah dibuka tetap tampil dari cache browser. Drive dibutuhkan untuk logo baru dan unggah dokumen.',
    loading: 'Memuat logo perusahaan…',
    ready: 'Drive tersambung. Belum ada logo AppliQ di akun ini.',
    denied: 'Akses Drive tidak tersedia. Gunakan akun Google yang sama seperti di Android.',
    error: 'Logo dari Drive gagal dimuat.',
  }

  async function connectDrive() {
    setBusy(true)
    setMessage('')
    try {
      sessionStorage.setItem(driveConsentKey, user.id)
      sessionStorage.setItem(driveReturnKey, '1')
      const { error } = await supabase.auth.signInWithOAuth({
        provider: 'google',
        options: {
          redirectTo: appUrl,
          scopes: 'https://www.googleapis.com/auth/drive.file',
          queryParams: { prompt: 'consent', login_hint: user.email ?? '' },
        },
      })
      if (error) throw error
    } catch {
      sessionStorage.removeItem(driveConsentKey)
      sessionStorage.removeItem(driveReturnKey)
      setMessage('Gagal membuka izin Google Drive. Coba lagi.')
      setBusy(false)
    }
  }

  return <section className="feature-panel drive-panel" aria-label={l10n("Koneksi Google Drive")}>
    <HardDrive className="drive-icon" aria-hidden="true" />
    <div>
      <h2>{l10n("Logo perusahaan")}</h2>
      <p role="status">{state === 'ready' && logoCount > 0 ? (locale === 'en'
        ? `Found ${logoCount} company ${logoCount === 1 ? 'logo' : 'logos'}.`
        : `${logoCount} logo perusahaan ditemukan.`) : l10n(labels[state])}</p>
      {message && <p role="alert">{l10n(message)}</p>}
      {state !== 'ready' && <button className="primary" onClick={connectDrive} disabled={busy || state === 'loading'}>
        {l10n(busy ? 'Membuka Google…' : 'Izinkan akses Drive')}
      </button>}
    </div>
  </section>
}

export default function Workspace({ session }: { session: Session }) {
  const { user } = session
  const [preferences, setPreferences] = useState(() => readPreferences(user.id))
  const [profileName, setProfileName] = useState('')
  const profileRead = useRef<AbortController | null>(null)
  const [templateApplication, setTemplateApplication] = useState<string>()
  const english = preferences.language !== 'id'
  const l10n = (text: string) => translate(preferences.language, text)
  const tr = (id: string, en: string) => translate(preferences.language, id, en)
  useEffect(() => {
    const controller = new AbortController()
    profileRead.current = controller
    void supabase.from('profiles').select('full_name').eq('id', user.id).abortSignal(controller.signal).maybeSingle()
      .then(({ data }) => { if (!controller.signal.aborted && data) setProfileName(data.full_name ?? '') })
    return () => controller.abort()
  }, [user.id])
  const updateProfileName = useCallback((name: string) => {
    // Do not let a slower initial header read overwrite the verified Settings read or save.
    profileRead.current?.abort()
    setProfileName(name)
  }, [])
  useEffect(() => {
    document.documentElement.lang = preferences.language
    saveBrowserLocale(preferences.language)
  }, [preferences.language])

  function updatePreferences(value: Preferences) {
    localStorage.setItem(preferenceKey(user.id), JSON.stringify(value))
    setPreferences(value)
  }

  function openTemplate(row: Application) {
    setTemplateApplication(row.id)
    window.location.hash = 'templat'
  }
  const [driveToken] = useState(() =>
    (sessionStorage.getItem(driveConsentKey) === user.id || localStorage.getItem(driveApprovedKey) === user.id)
      ? session.provider_token ?? null : null)
  const [driveVersion, setDriveVersion] = useState(0)
  const { index: logoIndex, state: driveState } = useDriveLogos(user.id, driveToken, driveVersion)
  useEffect(() => {
    if (driveToken || localStorage.getItem(driveApprovedKey) !== user.id) return
    const last = Number(localStorage.getItem(driveAutoAttemptKey) ?? 0)
    if (Date.now() - last < 15 * 60 * 1000) return
    localStorage.setItem(driveAutoAttemptKey, String(Date.now()))
    sessionStorage.setItem(driveConsentKey, user.id)
    void supabase.auth.signInWithOAuth({
      provider: 'google',
      options: {
        redirectTo: appUrl,
        scopes: 'https://www.googleapis.com/auth/drive.file',
        queryParams: { prompt: 'none', login_hint: user.email ?? '' },
      },
    })
  }, [driveToken, user.id, user.email])
  const [rows, setRows] = useState<Application[]>([])
  const [locationHash, setLocationHash] = useState(() => window.location.hash)
  const section = currentSection(locationHash)
  const schedule = useUpcomingSchedule(user.id, rows, section.id === 'ringkasan')
  const main = useRef<HTMLElement>(null)
  const sideNavigation = useRef<HTMLElement>(null)
  const [loading, setLoading] = useState(true)
  const [loaded, setLoaded] = useState(false)
  const [error, setError] = useState(false)
  const [search, setSearch] = useState('')
  const [status, setStatus] = useState<Status | ''>('')
  const [view, setView] = useState<'grid' | 'list' | 'board'>('list')
  const [favorites, setFavorites] = useState(false)
  const [mutation, setMutation] = useState<string>()
  const [writeError, setWriteError] = useState('')
  const dragged = useRef<Application | null>(null)
  const [order, setOrder] = useState('recent')
  const [page, setPage] = useState(1)
  const [editing, setEditing] = useState<Application | null | undefined>()
  const [toast, setToast] = useState('')
  const request = useRef<AbortController | null>(null)
  const lastFetch = useRef(0)

  useEffect(() => {
    function navigate() {
      const hash = window.location.hash
      setLocationHash(hash)
      if (hash === accountProfileHash) return
      window.scrollTo(0, 0)
      main.current?.focus({ preventScroll: true })
    }
    window.addEventListener('hashchange', navigate)
    return () => window.removeEventListener('hashchange', navigate)
  }, [])
  useEffect(() => {
    // Focus after the Settings section has mounted, including reload and Back/Forward.
    if (locationHash === accountProfileHash) focusAccountProfile()
  }, [locationHash])

  // Keep the selected link visible in the compact horizontal navigation, including deep links.
  useEffect(() => {
    const nav = sideNavigation.current
    if (!nav) return
    const revealActive = () => {
      const active = nav.querySelector<HTMLAnchorElement>('a[aria-current="page"]')
      if (!active || nav.scrollWidth <= nav.clientWidth) return
      const viewport = nav.getBoundingClientRect()
      const item = active.getBoundingClientRect()
      if (item.right > viewport.right) nav.scrollLeft += item.right - viewport.right
      else if (item.left < viewport.left) nav.scrollLeft += item.left - viewport.left
    }
    revealActive()
    const observer = new ResizeObserver(revealActive)
    observer.observe(nav)
    return () => observer.disconnect()
  }, [section.id, preferences.language])

  const refresh = useCallback(async () => {
    request.current?.abort()
    const controller = new AbortController()
    request.current = controller
    setLoading(true)
    try {
      const result = await listApplications(user.id, controller.signal)
      if (controller.signal.aborted) return
      setRows(result)
      lastFetch.current = Date.now()
      setLoaded(true)
      setError(false)
    } catch {
      if (!controller.signal.aborted) setError(true)
    } finally {
      if (!controller.signal.aborted) setLoading(false)
    }
  }, [user.id])

  useEffect(() => {
    void refresh()
    function onReturn() {
      if (document.visibilityState === 'visible' && Date.now() - lastFetch.current > 3000) void refresh()
    }
    window.addEventListener('online', onReturn)
    document.addEventListener('visibilitychange', onReturn)
    return () => {
      request.current?.abort()
      window.removeEventListener('online', onReturn)
      document.removeEventListener('visibilitychange', onReturn)
    }
  }, [refresh])

  useEffect(() => {
    if (!toast) return
    const id = setTimeout(() => setToast(''), 3200)
    return () => clearTimeout(id)
  }, [toast])

  function resetFilters() {
    setSearch('')
    setFavorites(false)
    setOrder('recent')
    setStatus('')
    setPage(1)
  }

  function saved(row: Application, notice?: string) {
    setToast(notice || (editing ? 'Perubahan tersimpan' : 'Lamaran ditambahkan'))
    if (!editing || (status && status !== row.status)) resetFilters()
    if (row !== editing) {
      setRows(previous => [row, ...previous.filter(item => item.id !== row.id)]
        .sort((a, b) => b.applied_date.localeCompare(a.applied_date) ||
          b.created_at.localeCompare(a.created_at) || a.id.localeCompare(b.id)))
    }
    setEditing(undefined)
    if (loading || !loaded || error) void refresh()
  }

  function changeFilter(value: Status | '') {
    setStatus(value)
    setPage(1)
  }

  function openApplications(value: Status | '') {
    resetFilters()
    changeFilter(value)
  }

  function openEditor(row: Application) {
    setWriteError('')
    setEditing(row)
  }

  async function changeApplication(row: Application, changes: { status?: Status; favorite?: boolean; remove?: boolean }) {
    if (mutation) return
    if (changes.remove) {
      const prompt = english
        ? `Delete the application for ${row.position_title} at ${row.company_name}, including its stage history?`
        : `Hapus lamaran untuk ${row.position_title} di ${row.company_name}? Riwayat tahapan juga akan dihapus.`
      if (!window.confirm(prompt)) return
    }
    setMutation(row.id)
    setWriteError('')
    try {
      if (changes.remove) {
        let query = supabase.from('job_applications').delete().eq('id', row.id).eq('user_id', user.id)
        if (row.updated_at) query = query.eq('updated_at', row.updated_at)
        const { data, error } = await query.select('id').maybeSingle()
        if (error || !data) throw error ?? new Error()
        setRows(previous => previous.filter(item => item.id !== row.id))
        setEditing(undefined)
        setToast('Lamaran dihapus')
      } else {
        const updated = await saveApplication(user.id, row.id, { ...row, status: changes.status ?? row.status },
          row, undefined, changes.favorite)
        setRows(previous => previous.map(item => item.id === row.id ? updated : item))
        setToast('Perubahan tersimpan')
      }
      void refresh()
    } catch {
      setWriteError('Perubahan gagal disimpan. Muat ulang lamaran lalu coba lagi.')
    } finally {
      setMutation(undefined)
    }
  }

  async function markFollowUps(items: Application[]) {
    const ids = items.map(row => row.id)
    const updated = new Date().toISOString()
    for (let i = 0; i < ids.length; i += 100) {
      const { data, error } = await supabase.from('job_applications')
        .update({ follow_up_read: true, updated_at: updated })
        .eq('user_id', user.id).in('id', ids.slice(i, i + 100)).select('id')
      if (error) throw error
      const saved = new Set(data.map(row => row.id))
      setRows(previous => previous.map(row => saved.has(row.id)
        ? { ...row, follow_up_read: true, updated_at: updated } : row))
    }
    void refresh()
  }

  const sectionLabel = tr(section.label, section.english)
  useEffect(() => { document.title = sectionLabel + ' · AppliQ' }, [sectionLabel])
  const today = localDate()
  const firstApplication = loaded && rows.length === 0 && (section.id === 'ringkasan' || section.id === 'lamaran')
  const term = search.trim().toLocaleLowerCase()
  const matches = term ? rows.filter(row =>
    [row.company_name, row.position_title, row.location].some(text => text.toLocaleLowerCase().includes(term))
  ) : rows
  const favoritesCount = matches.filter(row => row.is_favorite).length
  const filtered = favorites ? matches.filter(row => row.is_favorite) : matches
  const counts = new Map<Status, number>()
  for (const row of filtered) counts.set(row.status, (counts.get(row.status) ?? 0) + 1)
  const otherStatus = status && otherFilters.includes(status) ? status : ''
  const results = filtered.filter(row => !status || row.status === status)
  if (order === 'favorite') results.sort((a, b) => Number(b.is_favorite) - Number(a.is_favorite))
  if (order === 'oldest') results.reverse()
  if (order === 'company') results.sort((a,b) => a.company_name.localeCompare(b.company_name, 'id'))
  const pages = Math.max(1, Math.ceil(results.length / pageSize))
  const currentPage = Math.min(page, pages)
  const offset = (currentPage - 1) * pageSize
  const visible = results.slice(offset, offset + pageSize)
  const card = (row: Application) => {
    const inApplications = section.id === 'lamaran'
    const board = inApplications && view === 'board'
    const application = <ApplicationCard row={row} recent={!inApplications} onEdit={() => openEditor(row)}
      owner={user.id} index={logoIndex} token={driveToken} onDrag={board ? event => {
        dragged.current = row
        event.dataTransfer.setData('text/plain', row.id)
        event.dataTransfer.effectAllowed = 'move'
      } : undefined} />
    return inApplications ? <div className="application-with-controls" key={row.id} onDragEnd={() => { dragged.current = null }}>
      {application}
      <div className="application-controls">
        <button className="icon" disabled={!!mutation} aria-pressed={row.is_favorite}
          aria-label={l10n('Favorit') + ' · ' + row.position_title}
          onClick={() => void changeApplication(row, { favorite: !row.is_favorite })}><Star /></button>
        {board && <select aria-label={l10n('Pindahkan') + ' · ' + row.position_title} value={row.status} disabled={!!mutation}
          onChange={event => void changeApplication(row, { status: event.target.value as Status })}>
          {statuses.map(value => <option key={value}>{value}</option>)}
        </select>}
      </div>
    </div> : <ApplicationCard key={row.id} row={row} recent onEdit={() => setEditing(row)}
      owner={user.id} index={logoIndex} token={driveToken} />
  }

  return <LanguageContext.Provider value={preferences.language}><div className="workspace" data-theme={preferences.theme}>
    <aside className="sidebar">
      <Brand />
      <nav ref={sideNavigation} className="workspace-nav" aria-label={l10n("Menu dashboard")}>
        {navigationGroups.map(({ id: groupId, labels }) => (
          <div key={groupId} className="nav-group" role="group" aria-labelledby={'nav-group-' + groupId}>
            <p className="nav-group-label" id={'nav-group-' + groupId}>{labels[preferences.language]}</p>
            <div className="nav-group-links">
              {navigation.filter(item => item.group === groupId).map(({ id, label, english: englishLabel, icon: Icon }) => (
                <a key={id} href={'#' + id} aria-current={section.id === id ? 'page' : undefined}>
                  <Icon aria-hidden="true" /><span>{tr(label, englishLabel)}</span>
                </a>
              ))}
            </div>
          </div>
        ))}
      </nav>
      <Logout owner={user.id} />
    </aside>
    <main ref={main} tabIndex={-1} className="desk" aria-label={sectionLabel}>
      <header className="top bar">
        <h1>{sectionLabel}</h1>
        {section.id === 'ringkasan' && rows.length > 0 && (
          <form className="search quick-search" role="search" onSubmit={event => {
            event.preventDefault()
            openApplications('')
            setSearch(String(new FormData(event.currentTarget).get('query') || '').trim())
            window.location.hash = 'lamaran'
          }}>
            <Search />
            <input name="query" type="search" placeholder={tr("Cari perusahaan, posisi, atau lokasi", "Search company, role or location")} aria-label={l10n("Cari lamaran")} />
            <button aria-label={l10n("Lihat hasil pencarian")}><ChevronRight /></button>
          </form>
        )}
        <div className="actions">
          {(section.id === 'lamaran' || section.id === 'ringkasan') && (section.id === 'ringkasan' ? rows.length : results.length) > 0 &&
            <Reports rows={section.id === 'ringkasan' ? rows : results}
              onCsv={() => exportApplications(section.id === 'ringkasan' ? rows : results, preferences.language)} />}
          <button className="icon" title={l10n("Sinkronkan lamaran")} aria-label={l10n("Sinkronkan lamaran")}
            disabled={loading} onClick={() => { void refresh(); schedule.refresh(); setDriveVersion(value => value + 1) }}>
            <RefreshCw className={loading ? 'spin' : ''} />
          </button>
          {!firstApplication && <button className="primary" aria-label={tr("Tambah lamaran", "Add application")} onClick={() => setEditing(null)}>
            <Plus /><span>{tr("Tambah", "Add")}<span className="extra">{tr(" lamaran", " application")}</span></span>
          </button>}
          <Notifications owner={user.id} rows={rows} enabled={preferences.notifications} english={english} schedule={schedule}
            onRead={markFollowUps} onEdit={openEditor} />
          <Account user={user} profileName={profileName} english={english} />
        </div>
      </header>
      {writeError && <p className="notice" role="alert">{l10n(writeError)}</p>}
      {error && <div role="alert" className="notice"><CircleAlert />{l10n("Gagal memuat lamaran terbaru.")}
        <button disabled={loading} onClick={refresh}>{l10n("Coba lagi")}</button></div>}

      {firstApplication && section.id === 'ringkasan' && <div className="overview overview-onboarding">
        <UpcomingSchedule schedule={schedule} />
      </div>}
      {firstApplication && (
        <div className="empty first-application">
          <img src="./appliq.png" alt="" width="108" height="108" />
          <h2>{l10n("Belum ada lamaran")}</h2>
          <button className="primary" onClick={() => setEditing(null)}><Plus />{l10n("Tambah lamaran pertama")}</button>
        </div>
      )}
      {section.id === 'ringkasan' && loaded && rows.length > 0 && <div className="dashboard overview">
        <div className="overview-stats" aria-label={l10n("Ringkasan jumlah lamaran")}>
          {overviewStats.map(({ label, status: value, icon: Icon }) => {
            const count = value ? rows.filter(row => row.status === value).length : rows.length
            return <a key={value} className="stat-card" href="#lamaran" onClick={() => openApplications(value)}>
              <span className="stat-label"><Icon />{l10n(label)}<ArrowUpRight /></span>
              <span className="stat-value"><strong>{count}</strong>
                {value ? Math.round(count / rows.length * 100) + l10n('% dari total') : l10n('Semua status')}
              </span>
            </a>
          })}
        </div>
        <UpcomingSchedule schedule={schedule} />
        <div className="overview-main">
          <Activity rows={rows} today={today} />
          <FollowUps rows={rows} today={today} onEdit={setEditing} compact />
        </div>
        <div className="overview-rail">
          <div className="overview-side">
            <Progress rows={rows} onFilter={openApplications} />
            <Sources rows={rows} />
            <WorkAnalytics rows={rows} />
          </div>
          <section className="panel recent-applications" aria-labelledby="recent-title">
            <header className="bar">
              <h2 id="recent-title"><BriefcaseBusiness />{l10n("Lamaran terbaru")}</h2>
              <a className="text-action" href="#lamaran" onClick={resetFilters}>
               {l10n("Lihat semua") + " "}<ChevronRight aria-hidden="true" />
              </a>
            </header>
            <div className="job-head" aria-hidden="true">
              <span>{l10n("Perusahaan & posisi")}</span><span className="job-source">{l10n("Sumber")}</span>
              <span>{l10n("Dilamar")}</span><span>Status</span>
            </div>
            <div className="jobs">{rows.slice(0, 5).map(card)}</div>
          </section>
        </div>
      </div>}
      {section.id === 'tindak-lanjut' && loaded && <div className="dashboard follow-page">
        <FollowUps rows={rows} today={today} onEdit={setEditing} onTemplate={openTemplate}
          onRead={row => markFollowUps([row])} />
      </div>}
      {section.id === 'agenda' && loaded && <Agenda owner={user.id} rows={rows} onAddApplication={() => setEditing(null)} />}
      {section.id === 'perusahaan' && loaded && <Companies owner={user.id} rows={rows} index={logoIndex}
        token={driveToken} onChange={() => void refresh()} onLogoSaved={() => setDriveVersion(value => value + 1)}
        onAddApplication={() => setEditing(null)} />}
      {section.id === 'resume' && <Resume user={user} />}
      {section.id === 'karier' && <Career user={user} />}
      {section.id === 'templat' && <Templates key={preferences.language + (templateApplication ?? '')} rows={rows}
        selected={templateApplication} language={preferences.language} />}
      {section.id === 'pengaturan' && <Settings user={user} preferences={preferences}
        onPreferences={updatePreferences} onName={updateProfileName} />}
      {section.id === 'drive' && <Drive user={user} state={driveState} logoCount={logoIndex?.size ?? 0} />}
      {(['ringkasan', 'tindak-lanjut', 'agenda', 'perusahaan'] as string[]).includes(section.id) && !loaded && !error && (
        <p className="panel empty" role="status">{l10n("Memuat lamaran…")}</p>
      )}
      {section.id === 'lamaran' && !firstApplication && <div className="dashboard application-page">
        <section className="panel applications" aria-label={l10n("Lamaran saya")} aria-busy={loading}>
          {loaded && rows.length > 0 && <>
            <div className="filters" role="group" aria-label={l10n("Filter status")}>
              {mainFilters.map(({ value, icon: Icon }) => (
                <button key={value} aria-pressed={status === value} onClick={() => changeFilter(value)}>
                  <Icon />{value || l10n('Semua')}
                  <span>{value ? counts.get(value) ?? 0 : filtered.length}</span>
                </button>
              ))}
              <button aria-pressed={favorites} onClick={() => { setFavorites(!favorites); setPage(1) }}>
                <Star />{tr("Favorit", "Favorites")}<span>{favoritesCount}</span>
              </button>
              <label className="other-filter" data-active={!!otherStatus}>
                {otherStatus || l10n('Lainnya')} <ChevronDown />
                <select aria-label={l10n("Status lainnya")} value={otherStatus}
                  onChange={event => changeFilter(event.target.value as Status | '')}>
                  <option value="">{l10n("Semua status")}</option>
                  {otherFilters.map(value => <option key={value} value={value}>{value} ({counts.get(value) ?? 0})</option>)}
                </select>
              </label>
            </div>
            <div className="tools">
              <div className="search">
                <Search />
                <input aria-label={l10n("Cari lamaran")} placeholder={tr('Cari perusahaan, posisi, atau lokasi', 'Search company, role or location')}
                  value={search} onChange={e => { setSearch(e.target.value); setPage(1) }} />
                {search && <button aria-label={l10n("Hapus pencarian")} onClick={() => { setSearch(''); setPage(1) }}><X /></button>}
              </div>
              <label className="choice"><ArrowDownWideNarrow />
                <select value={order} aria-label={l10n("Urutkan")} onChange={e => { setOrder(e.target.value); setPage(1) }}>
                  <option value="recent">{l10n("Terbaru")}</option><option value="oldest">{l10n("Terlama")}</option>
                  <option value="favorite">{tr("Favorit dulu", "Favorites first")}</option><option value="company">{l10n("Perusahaan A–Z")}</option>
                </select><ChevronDown />
              </label>
              <div className="view-switch" data-view={view} role="group" aria-label={l10n("Tampilan lamaran")}>
                <button aria-label={l10n("Kartu")} aria-pressed={view === 'grid'} onClick={() => setView('grid')}><LayoutGrid /></button>
                <button aria-label={l10n("Daftar")} aria-pressed={view === 'list'} onClick={() => setView('list')}><List /></button>
                <button aria-label="Kanban" aria-pressed={view === 'board'} onClick={() => setView('board')}><Columns3 /></button>
              </div>
            </div>
          </>}
          {results.length > 0 && view === 'board' ? (
            <div className="kanban" aria-label={l10n("Papan status lamaran")} tabIndex={0}>
              {statuses.filter(value => !status || value === status).map(value => {
                const group = results.filter(row => row.status === value)
                return <section key={value} className="kanban-column" data-status={value} onDragOver={event => {
                  if (dragged.current && !mutation) event.preventDefault()
                }} onDrop={event => {
                  event.preventDefault()
                  const row = dragged.current
                  dragged.current = null
                  if (row && row.status !== value) void changeApplication(row, { status: value })
                }}>
                  <h3><span className="badge" data-status={value}>{value}</span><span className="kanban-count">{group.length}</span></h3>
                  {group.length ? group.map(card) : <p>{l10n("Belum ada lamaran")}</p>}
                </section>
              })}
            </div>
          ) : visible.length > 0 ? <>
            <div className="jobs" data-view={view}>
              {visible.map(card)}
            </div>
            <footer className="bar page">
              <span aria-live="polite">{offset + 1}–{offset + visible.length}{" " + l10n("dari") + " "}{results.length}{" " + l10n("lamaran")}</span>
              {pages > 1 && <div className="actions">
                <button className="icon" aria-label={l10n("Sebelumnya")} disabled={currentPage === 1}
                  onClick={() => setPage(currentPage - 1)}><ChevronLeft /></button>
                <span>{currentPage} / {pages}</span>
                <button className="icon" aria-label={tr('Berikutnya', 'Next')} disabled={currentPage === pages}
                  onClick={() => setPage(currentPage + 1)}><ChevronRight /></button>
              </div>}
            </footer>
          </> : !loaded ? (
            <div className="empty" role="status">{l10n(loading ? 'Memuat lamaran…' : 'Daftar belum tersedia')}</div>
          ) : (
            <div className="empty">
              <Search /><h3>{l10n("Lamaran tidak ditemukan")}</h3>
              <button className="secondary" onClick={resetFilters}>{l10n("Reset pencarian dan filter")}</button>
            </div>
          )}
        </section>
      </div>}
    </main>
    {editing !== undefined && <Editor owner={user.id} original={editing} rows={rows} driveToken={driveToken}
      onLogoSaved={() => setDriveVersion(value => value + 1)}
      onDelete={editing ? () => changeApplication(editing, { remove: true }) : undefined}
      deleting={!!mutation} deleteError={l10n(writeError)}
      onSaved={saved} onClose={() => setEditing(undefined)}
      onReload={() => { setEditing(undefined); void refresh() }} />}
    {toast && <div className="toast" role="status"><Check />{l10n(toast)}</div>}
  </div></LanguageContext.Provider>
}
