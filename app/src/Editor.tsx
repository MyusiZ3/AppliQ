import { translateError, useLanguage } from './Language'
import { useEffect, useRef, useState, type ChangeEvent, type FormEvent } from 'react'
import { AlertCircle, Check, Link2, X } from 'lucide-react'
import {
  type Application, type Fields, EditConflict, employmentTypes, newFields, portals,
  saveApplication, statuses, workSystems,
} from './applications'
import { importLink, importText, linkFields, publicLink } from './jobImport'
import { imageFromLink, saveCompanyLogo } from './companyLogos'
import { discardUploadedCv, driveDocumentId, uploadCv } from './driveDocuments'
import { supabase } from './client'

interface Props {
  owner: string
  original: Application | null
  rows: Application[]
  driveToken: string | null
  onLogoSaved: () => void
  onClose: () => void
  onSaved: (row: Application, notice?: string) => void
  onDelete?: () => Promise<void>
  deleting: boolean
  deleteError: string
  onReload: () => void
}

export default function Editor({ owner, original, rows, driveToken, onLogoSaved, onClose, onSaved, onReload, onDelete, deleting, deleteError }: Props) {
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
  const [favorite, setFavorite] = useState(original?.is_favorite ?? false)

  useEffect(() => () => pendingImport.current?.abort(), [])

  useEffect(() => {
    if (aboutTouched) return
    const name = form.company_name.trim().replace(/\s+/g, ' ').toLowerCase()
    if (!name) { setCompanyAbout(''); return }
    const controller = new AbortController()
    const timer = window.setTimeout(() => {
      void supabase.from('company_profiles').select('about').eq('user_id', owner)
        .eq('name_key', name).abortSignal(controller.signal).maybeSingle()
        .then(({ data, error }) => {
          if (!controller.signal.aborted && !error) setCompanyAbout(data?.about ?? '')
        })
    }, 250)
    return () => { window.clearTimeout(timer); controller.abort() }
  }, [aboutTouched, form.company_name, owner])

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
    if (busy || deleting || importing) return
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
      if (aboutTouched) {
        try {
          const { error: aboutError } = await supabase.rpc('edit_company_profile', {
            old_name: form.company_name.trim(), new_name: form.company_name.trim(),
            new_about: companyAbout.trim() || null, update_about: true,
          })
          if (aboutError) throw aboutError
        } catch {
          notices.push('Tentang perusahaan belum tersimpan.')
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
      onSaved(row, notices.map(message => translateError(locale, message)).join(' '))
    } catch (reason) {
      if (!row && uploadedCv && driveToken) {
        await discardUploadedCv(uploadedCv.id, driveToken).catch(() => {})
      }
      setError(reason instanceof Error ? reason : new Error('Gagal menyimpan lamaran. Coba lagi.'))
      setBusy(false)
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
            <textarea value={companyAbout} maxLength={2000} rows={3}
              onChange={event => { setCompanyAbout(event.target.value); setAboutTouched(true); setDirty(true) }}
              placeholder={l10n("Opsional, untuk profil perusahaan")} />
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
          disabled={busy || deleting} onClick={() => void onDelete()}>{l10n("Hapus lamaran")}</button>}
        <button type="button" className="secondary" onClick={() => close()} disabled={busy || deleting}>{l10n("Batal")}</button>
        <button className="primary" disabled={busy || deleting || importing || error instanceof EditConflict}>
          {!busy && <Check />}{l10n(busy ? 'Menyimpan…' : original ? 'Simpan perubahan' : 'Simpan lamaran')}
        </button>
      </footer>
    </form>
  </dialog>
}
