import { translateError, useLanguage } from './Language'
import { useEffect, useRef, useState, type ChangeEvent, type FormEvent } from 'react'
import { AlertCircle, Check, Link2, X } from 'lucide-react'
import {
  type Application, type Fields, EditConflict, ApplicationWriteRejected, employmentTypes, newFields, portals,
  saveApplication, statuses, workSystems,
} from './applications'
import { importLink, importText, linkFields, publicLink } from './jobImport'
import { imageFromLink, saveCompanyLogo } from './companyLogos'
import { discardUploadedCv, driveDocumentId, uploadCv } from './driveDocuments'
import { supabase } from './client'
import { WriteUnverified, cvUnverifiedMessage, unchangedMessage, normalizedText } from './editPatch'
import { changeCompanyAbout, companyNameKey, findCompany, readCompany, type Company } from './companyEdits'

// A failed save response is not by itself proof that the uploaded document
// is unreferenced. Even on a definite rejection, confirm the owner/id row
// before cleaning up the new file. An unverifiable read preserves the file.
async function uploadedCvUnlinked(owner: string, applicationId: string, upload: { id: string; url: string }) {
  try {
    const active = await supabase.auth.getSession()
    const session = active.data.session
    if (active.error || session?.user.id !== owner || !session.access_token) return false
    const { data, error, status } = await supabase.from('job_applications')
      .select('id,user_id,cv_file_url').eq('user_id', owner).eq('id', applicationId)
      .setHeader('Authorization', 'Bearer ' + session.access_token)
    if (error || status !== 200 || !Array.isArray(data) || data.length > 1) return false
    if (data.length === 0) return true
    const row = data[0]
    if (row.id !== applicationId || row.user_id !== owner) return false
    const link = row.cv_file_url
    return link === null || (typeof link === 'string' &&
      link !== upload.url && driveDocumentId(link) !== upload.id && !link.includes(upload.id))
  } catch { return false }
}

interface Props {
  owner: string
  original: Application | null
  rows: Application[]
  driveToken: string | null
  onLogoSaved: () => void
  onClose: () => void
  onSaved: (row: Application, notice?: string) => void
  onCommitted?: (row: Application) => void
  onDelete?: () => Promise<void>
  deleting: boolean
  deleteError: string
  onReload: () => void
}

export default function Editor({ owner, original, rows, driveToken, onLogoSaved, onClose, onSaved, onCommitted, onReload, onDelete, deleting, deleteError }: Props) {
  const { locale, label: l10n } = useLanguage()
  const dialog = useRef<HTMLDialogElement>(null)
  const [id] = useState(() => original?.id ?? crypto.randomUUID())
  const [form, setForm] = useState<Fields>(() => original ?? newFields())
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState<Error | null>(null)
  const [dirty, setDirty] = useState(false)
  const [importMode, setImportMode] = useState<'link' | 'text'>('link')
  const [input, setInput] = useState('')
  const [importing, setImporting] = useState(false)
  const [importMessage, setImportMessage] = useState('')
  const pendingImport = useRef<AbortController | null>(null)
  const [lastImported, setLastImported] = useState<Partial<Fields>>({})
  const [clipboardMessage, setClipboardMessage] = useState('')
  const [cvFile, setCvFile] = useState<File | null>(null)
  const [removeCv, setRemoveCv] = useState(false)
  const [deleteCvFromDrive, setDeleteCvFromDrive] = useState(false)
  const [logoFile, setLogoFile] = useState<File | null>(null)
  const [logoLink, setLogoLink] = useState('')
  const [companyAbout, setCompanyAbout] = useState('')
  const [aboutTouched, setAboutTouched] = useState(false)
  const [aboutSnapshot, setAboutSnapshot] = useState<{ key: string; company: Company | null }>()
  const [aboutFailed, setAboutFailed] = useState(false)
  const [aboutRetry, setAboutRetry] = useState(0)
  const selectedCompanyKey = companyNameKey(form.company_name)
  const saveLock = useRef(false)
  const [favorite, setFavorite] = useState(original?.is_favorite ?? false)

  useEffect(() => () => pendingImport.current?.abort(), [])

  useEffect(() => {
    setAboutSnapshot(undefined)
    setAboutFailed(false)
    setAboutTouched(false)
    setCompanyAbout('')
    if (!selectedCompanyKey) return
    const controller = new AbortController()
    const timer = window.setTimeout(() => {
      void findCompany(owner, selectedCompanyKey, controller.signal).then(company => {
        if (!controller.signal.aborted) {
          setCompanyAbout(company?.about ?? '')
          setAboutSnapshot({ key: selectedCompanyKey, company })
        }
      }).catch(() => { if (!controller.signal.aborted) setAboutFailed(true) })
    }, 250)
    return () => { window.clearTimeout(timer); controller.abort() }
  }, [selectedCompanyKey, owner, aboutRetry])

  useEffect(() => {
    const node = dialog.current!
    node.showModal()
    return () => node.close()
  }, [])

  useEffect(() => {
    if (!dirty) return
    function warn(event: BeforeUnloadEvent) {
      event.preventDefault()
      event.returnValue = true
    }
    window.addEventListener('beforeunload', warn)
    return () => window.removeEventListener('beforeunload', warn)
  }, [dirty])

  function close(reload = false) {
    if (busy || deleting || (dirty && !window.confirm(l10n('Buang perubahan yang belum disimpan?')))) return
    if (reload) onReload()
    else onClose()
  }

  function bind(key: keyof Fields) {
    return {
      name: key,
      value: form[key],
      onChange: (event: ChangeEvent<HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement>) => {
        const value = event.target.value
        setForm(previous => ({ ...previous, [key]: value }))
        setDirty(true)
      },
    }
  }

  function select(key: keyof Fields, label: string, options: readonly string[]) {
    return <label>{l10n(label)}
      <select {...bind(key)}>
        {!options.includes(form[key]) && <option value={form[key]}>{l10n(portals[form[key] as keyof typeof portals] ?? form[key])}</option>}
        {options.map(value => <option key={value} value={value}>{value === 'Linked In' ? 'LinkedIn' : l10n(value)}</option>)}
      </select>
    </label>
  }

  async function autofill(value: string, mode: 'link' | 'text') {
    if (!value.trim() || pendingImport.current) return
    const controller = new AbortController()
    pendingImport.current = controller
    setImporting(true)
    setImportMessage('')
    function apply(draft: Partial<Fields>, replaceLink = false) {
      const defaults = newFields()
      const accepted: Partial<Fields> = {}
      for (const key of Object.keys(draft) as (keyof Fields)[]) {
        const parsed = draft[key]
        const linkField = key === 'job_url' || key === 'job_portal'
        if (parsed && (!form[key].trim() || form[key] === defaults[key] ||
          form[key] === lastImported[key] || (replaceLink && linkField))) {
          Object.assign(accepted, { [key]: parsed })
        }
      }
      setForm(previous => {
        const unchanged: Partial<Fields> = {}
        for (const key of Object.keys(accepted) as (keyof Fields)[]) {
          if (previous[key] === form[key] || key === 'job_url' || key === 'job_portal') {
            Object.assign(unchanged, { [key]: accepted[key] })
          }
        }
        return { ...previous, ...unchanged }
      })
      setLastImported(previous => ({ ...previous, ...accepted }))
      setDirty(true)
    }
    try {
      if (mode === 'link') {
        apply(linkFields(value.trim()), true)
        const draft = await importLink(value.trim(), controller.signal)
        if (controller.signal.aborted) return
        apply(draft, true)
      } else {
        apply(importText(value))
      }
      setImportMessage('Isi form sudah dilengkapi. Periksa dan lengkapi sebelum menyimpan.')
    } catch (cause) {
      if (!controller.signal.aborted) setImportMessage(cause instanceof Error ? cause.message : 'Impor gagal. Coba tempel deskripsi.')
    } finally {
      if (!controller.signal.aborted) {
        pendingImport.current = null
        setImporting(false)
      }
    }
  }

  async function submit(event: FormEvent) {
    event.preventDefault()
    if (busy || deleting || importing || saveLock.current || error instanceof EditConflict) return
    if (!form.company_name.trim() || !form.position_title.trim()) {
      setError(new Error('Isi nama perusahaan dan posisi.'))
      return
    }
    if (form.job_url.trim() && form.job_url !== original?.job_url && !/^https?:\/\/\S+$/i.test(form.job_url.trim())) {
      setError(new Error('Gunakan tautan lowongan yang diawali https:// atau http://.'))
      return
    }
    if ((cvFile || logoFile || logoLink.trim()) && !driveToken) {
      setError(new Error('Sambungkan Google Drive untuk mengunggah berkas. Buka menu Google Drive lalu kembali ke form.'))
      return
    }
    const editAbout = aboutTouched && aboutSnapshot?.key === selectedCompanyKey &&
      normalizedText(companyAbout) !== normalizedText(aboutSnapshot.company?.about)
    saveLock.current = true
    setBusy(true)
    setError(null)
    let uploadedCv: Awaited<ReturnType<typeof uploadCv>> | undefined
    let row: Application | undefined
    try {
      if (cvFile) uploadedCv = await uploadCv(cvFile, form.company_name, form.position_title, driveToken!)
      const cv = uploadedCv ? { name: uploadedCv.name, url: uploadedCv.url }
        : removeCv ? { name: null, url: null } : undefined
      row = await saveApplication(owner, id, form, original, cv, favorite)
      const notices: string[] = []
      let aboutFailure = false
      if (editAbout && aboutSnapshot) {
        try {
          // Resolve the actual linked company after successful application
          // persistence. A no-op application save may have an old company_id.
          const { data: linked, error: linkError } = await supabase.from('job_applications')
            .select('company_id').eq('user_id', owner).eq('id', row.id).maybeSingle()
          if (linkError || typeof linked?.company_id !== 'string') throw new EditConflict()
          const current = await readCompany(owner, linked.company_id)
          if (companyNameKey(current.name) !== selectedCompanyKey) throw new EditConflict()
          const baseline = aboutSnapshot.company
          if (baseline ? baseline.id !== current.id : current.about !== null) throw new EditConflict()
          await changeCompanyAbout(owner, baseline ?? { ...current, about: null }, companyAbout)
        } catch {
          aboutFailure = true
        }
      }
      if (logoFile || logoLink.trim()) {
        try {
          const source = logoFile ?? await imageFromLink(logoLink, driveToken!)
          await saveCompanyLogo(owner, form.company_name, source, driveToken!)
          onLogoSaved()
        } catch (cause) {
          notices.push(cause instanceof Error ? cause.message : 'Logo gagal diunggah ke Drive.')
        }
      }
      if ((removeCv || uploadedCv) && deleteCvFromDrive && driveToken) {
        const oldId = driveDocumentId(original?.cv_file_url)
        if (oldId) {
          try { await discardUploadedCv(oldId, driveToken) }
          catch { notices.push('CV lama belum terhapus dari Google Drive.') }
        }
      }
      if (aboutFailure) {
        // The application and independent Drive work may already have committed.
        // Keep the description draft visible, publish the real saved application
        // to the list, and prevent duplicate app writes/uploads on retry.
        if (row !== original) onCommitted?.(row)
        const message = row === original
          ? 'Penyimpanan deskripsi perusahaan belum terkonfirmasi. Muat ulang sebelum mencoba lagi.'
          : 'Lamaran tersimpan. Penyimpanan deskripsi perusahaan belum terkonfirmasi. Muat ulang sebelum mencoba lagi.'
        setError(new EditConflict([translateError(locale, message), ...notices.map(note => translateError(locale, note))].join(' ')))
        setBusy(false)
        return
      }
      const unchanged = row === original && !editAbout && !logoFile && !logoLink.trim() && !deleteCvFromDrive
      onSaved(row, unchanged ? unchangedMessage : notices.map(message => translateError(locale, message)).join(' '))
    } catch (reason) {
      let failure = reason
      if (!row && uploadedCv && driveToken) {
        const confirmedNoWrite = reason instanceof ApplicationWriteRejected ||
          (reason instanceof EditConflict && !(reason instanceof WriteUnverified))
        if (confirmedNoWrite && await uploadedCvUnlinked(owner, id, uploadedCv)) {
          await discardUploadedCv(uploadedCv.id, driveToken).catch(() => {})
        } else failure = new WriteUnverified(cvUnverifiedMessage)
      }
      setError(failure instanceof Error ? failure : new Error('Gagal menyimpan lamaran. Coba lagi.'))
      setBusy(false)
    } finally {
      saveLock.current = false
    }
  }

  const jobLink = publicLink(form.job_url)
  const cvLink = publicLink(original?.cv_file_url)
  const mapLink = form.location.trim()
    ? 'https://www.google.com/maps/search/?api=1&query=' + encodeURIComponent(form.location.trim())
    : undefined
  const followUpTemplate = locale === 'en' ? `Hello ${form.company_name} recruiting team,

I'm following up on my application for the ${form.position_title} role. Do you have any updates on the hiring process?

Thank you for your time.` : `Halo tim rekrutmen ${form.company_name},

Saya ingin menindaklanjuti lamaran untuk posisi ${form.position_title}. Apakah ada informasi terbaru mengenai proses seleksi?

Terima kasih atas waktunya.`

  return <dialog ref={dialog} aria-labelledby="editor-title"
    onCancel={event => { event.preventDefault(); close() }}
    onClick={event => { if (event.target === dialog.current) close() }}>
    <form onSubmit={submit} autoComplete="off">
      <header className="bar">
        <h2 id="editor-title">{l10n(original ? 'Edit lamaran' : 'Tambah lamaran')}</h2>
        <button type="button" className="icon" aria-label={l10n("Tutup")} onClick={() => close()}><X /></button>
      </header>
      <fieldset disabled={busy}>
        {original && <div className="detail-actions">
          {jobLink && <a href={jobLink} target="_blank" rel="noreferrer">{l10n("Buka lowongan")}</a>}
          {mapLink && <a href={mapLink} target="_blank" rel="noreferrer">Google Maps</a>}
          {cvLink && <a href={cvLink} target="_blank" rel="noreferrer">{original.cv_file_name || l10n('Buka CV')}</a>}
          <details className="wide">
            <summary>{l10n("Template follow-up HR")}</summary>
            <p>{followUpTemplate}</p>
            <button className="secondary" type="button" onClick={async () => {
              try {
                await navigator.clipboard.writeText(followUpTemplate)
                setClipboardMessage('Pesan disalin.')
              } catch { setClipboardMessage('Gagal menyalin. Kamu bisa menyalin teksnya secara manual.') }
            }}>{l10n("Salin pesan")}</button>
            {clipboardMessage && <span role="status">{l10n(clipboardMessage)}</span>}
          </details>
        </div>}
        {!original && <section className="import-panel" aria-labelledby="import-title">
          <div className="bar">
            <h3 id="import-title"><Link2 aria-hidden="true" />{" " + l10n("Isi dari lowongan")}</h3>
            <div className="progress-switch" role="group" aria-label={l10n("Cara mengisi")}>
              <button type="button" aria-pressed={importMode === 'link'} disabled={importing}
                onClick={() => { setImportMode('link'); setInput(''); setImportMessage('') }}>{l10n("Tautan")}</button>
              <button type="button" aria-pressed={importMode === 'text'} disabled={importing}
                onClick={() => { setImportMode('text'); setInput(''); setImportMessage('') }}>{l10n("Teks")}</button>
            </div>
          </div>
          <div className="import-controls">
            {importMode === 'link' ? (
              <input autoFocus aria-label={l10n("Tautan lowongan")} inputMode="url" placeholder={l10n("Tempel tautan lowongan")}
                value={input} disabled={importing} maxLength={2048} onChange={event => setInput(event.target.value)}
                onKeyDown={event => {
                  if (event.key === 'Enter') { event.preventDefault(); void autofill(input, 'link') }
                }}
                onPaste={event => {
                  const pasted = event.clipboardData.getData('text').trim()
                  if (!/^https?:\/\/\S+$/i.test(pasted) || pasted.length > 2048) return
                  event.preventDefault()
                  setInput(pasted)
                  void autofill(pasted, 'link')
                }} />
            ) : (
              <textarea aria-label={l10n("Deskripsi lowongan")} rows={4} maxLength={16000} value={input}
                onChange={event => setInput(event.target.value)}
                placeholder={['Posisi', 'Perusahaan', 'Lokasi'].map(label => l10n(label) + ': …')
                  .concat(l10n('Deskripsi lowongan')).join('\n')} />
            )}
            <button type="button" className="secondary" disabled={importing || !input.trim()}
              onClick={() => void autofill(input, importMode)}>
              {l10n(importing ? 'Mengambil…' : importMode === 'link' ? 'Ambil detail' : 'Isi form')}
            </button>
          </div>
          {(importing || importMessage) && <p role="status">{translateError(locale, importing ? 'Membaca halaman lowongan…' : importMessage)}</p>}
        </section>}
        <div className="fields">
          <label className="wide">{l10n("Perusahaan")}
            <input autoFocus={!!original} required {...bind('company_name')} list="companies" placeholder={l10n("Nama perusahaan")} />
            <datalist id="companies">{[...new Set(rows.map(r => r.company_name))].map(v => <option key={v} value={v}/>)}</datalist>
          </label>
          <label className="wide">{l10n("Tentang perusahaan")}
            <textarea value={aboutSnapshot?.key === selectedCompanyKey ? companyAbout : ''} maxLength={2000} rows={3}
              disabled={!aboutSnapshot || aboutSnapshot.key !== selectedCompanyKey}
              onChange={event => { setCompanyAbout(event.target.value); setAboutTouched(true); setDirty(true) }}
              placeholder={l10n(aboutSnapshot?.key === selectedCompanyKey ? "Opsional, untuk profil perusahaan" : "Muat profil perusahaan sebelum mengubah deskripsi.")} />
            {aboutFailed && <button type="button" className="secondary" disabled={busy}
              onClick={() => setAboutRetry(value => value + 1)}>{l10n("Muat ulang")}</button>}
          </label>
          <label className="wide">{l10n("Logo perusahaan dari file")}
            <input type="file" accept=".png,.webp,.jpeg,.jpg,.gif,image/png,image/webp,image/jpeg,image/gif"
              onChange={event => { setLogoFile(event.target.files?.[0] ?? null); setDirty(true) }} />
          </label>
          <label className="wide">{l10n("Atau tautan logo")}
            <input type="url" value={logoLink} placeholder="https://"
              onChange={event => { setLogoLink(event.target.value); setDirty(true) }} />
          </label>
          <label className="wide">{l10n("Posisi")}
            <input required {...bind('position_title')} list="positions" placeholder={l10n("Contoh, Product Designer")} />
            <datalist id="positions">{[...new Set(rows.map(r => r.position_title))].map(v => <option key={v} value={v}/>)}</datalist>
          </label>
          {select('status', 'Status', statuses)}
          <label className="wide favorite-field"><input type="checkbox" checked={favorite}
            onChange={event => { setFavorite(event.target.checked); setDirty(true) }} />{" " + l10n("Simpan sebagai favorit")}</label>
          <label>{l10n("Tanggal melamar")}<input required type="date" {...bind('applied_date')} /></label>
          <label className="wide">{l10n("Lokasi")}<input {...bind('location')} placeholder={l10n("Kota atau alamat")} /></label>
          {select('employment_type', 'Jenis pekerjaan', employmentTypes)}
          {select('work_system', 'Sistem kerja', workSystems)}
          {select('job_portal', 'Sumber lowongan', Object.values(portals))}
          <label>{l10n("Keterangan sumber")}<input {...bind('job_portal_custom')} placeholder={l10n("Opsional")} /></label>
          <label className="wide">{l10n("Link lowongan")}<input {...bind('job_url')} inputMode="url" placeholder="https://" /></label>
          <label>{l10n("Ekspektasi gaji (Rp)")}<input {...bind('salary_expectation')} type="number" min="0" max="9999999999999.99" step="0.01" placeholder={l10n("Opsional")} /></label>
          <label>{l10n("Penawaran gaji (Rp)")}<input {...bind('salary_offered')} type="number" min="0" max="9999999999999.99" step="0.01" placeholder={l10n("Opsional")} /></label>
          <label className="wide">{l10n("Catatan")}<textarea {...bind('notes')} rows={4} placeholder={l10n("Detail pekerjaan atau langkah berikutnya")} /></label>
          <label className="wide">{l10n("CV atau dokumen pendukung")}
            <input type="file" accept=".pdf,.doc,.docx,.png,.jpg,.jpeg,application/pdf,application/msword,application/vnd.openxmlformats-officedocument.wordprocessingml.document,image/png,image/jpeg"
              onChange={event => {
                setCvFile(event.target.files?.[0] ?? null)
                setRemoveCv(false)
                setDeleteCvFromDrive(false)
                setDirty(true)
              }} />
          </label>
          {cvLink && !cvFile && !removeCv && <div className="wide detail-actions">
            <a href={cvLink} target="_blank" rel="noreferrer">{original?.cv_file_name || l10n('Buka dokumen saat ini')}</a>
            <button className="secondary" type="button" onClick={() => { setRemoveCv(true); setDirty(true) }}>{l10n("Lepas dari lamaran")}</button>
            {driveToken && driveDocumentId(original?.cv_file_url) && <button className="secondary" type="button"
              onClick={() => {
                if (window.confirm(l10n('Hapus CV ini dari Google Drive saat menyimpan perubahan?'))) {
                  setRemoveCv(true); setDeleteCvFromDrive(true); setDirty(true)
                }
              }}>{l10n("Hapus dari Drive")}</button>}
          </div>}
          {removeCv && <button className="secondary wide" type="button" onClick={() => {
            setRemoveCv(false); setDeleteCvFromDrive(false)
          }}>{l10n(deleteCvFromDrive ? 'Batal hapus dari Drive' : 'Batal lepas dokumen')}</button>}
        </div>
      </fieldset>
      {error && <div className="notice" role="alert"><AlertCircle />{translateError(locale, error.message)}
        {error instanceof EditConflict && <button type="button" onClick={() => close(true)}>{l10n("Muat ulang")}</button>}
      </div>}
      {deleteError && <p className="notice" role="alert">{deleteError}</p>}
      <footer>
        {onDelete && <button className="secondary danger delete-application" type="button"
          disabled={busy || deleting || error instanceof EditConflict} onClick={() => void onDelete()}>{l10n("Hapus lamaran")}</button>}
        <button type="button" className="secondary" onClick={() => close()} disabled={busy || deleting}>{l10n("Batal")}</button>
        <button className="primary" disabled={busy || deleting || importing || error instanceof EditConflict}>
          {!busy && <Check />}{l10n(busy ? 'Menyimpan…' : original ? 'Simpan perubahan' : 'Simpan lamaran')}
        </button>
      </footer>
    </form>
  </dialog>
}
