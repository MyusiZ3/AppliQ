import { useLanguage } from './Language'
import { useState } from 'react'
import type { Application } from './applications'
import { sourceLabel } from './Insights'

export function Reports({ rows, onCsv }: { rows: Application[]; onCsv: () => void }) {
  const { locale, label: l10n } = useLanguage()
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')
  async function exportReport(format: 'xlsx' | 'pdf') {
    setBusy(true)
    setError('')
    const headers = ['Perusahaan', 'Posisi', 'Status', 'Tanggal', 'Lokasi', 'Sistem kerja', 'Sumber'].map(l10n)
    const sheetName = locale === 'en' ? 'Applications' : 'Lamaran'
    const fileName = locale === 'en' ? 'appliq-applications' : 'appliq-lamaran'
    const records = rows.map(row => [row.company_name, row.position_title, row.status, row.applied_date,
      row.location, l10n(row.work_system), sourceLabel(row, locale)])
    try {
      if (format === 'xlsx') {
        const { default: writeXlsxFile } = await import('write-excel-file/browser')
        await writeXlsxFile([headers.map(value => ({ value, fontWeight: 'bold' })), ...records], {
          sheet: sheetName, columns: [28, 32, 16, 14, 22, 16, 24].map(width => ({ width })),
        }).toFile(fileName + '.xlsx')
      } else {
        const [{ jsPDF }, { autoTable }] = await Promise.all([import('jspdf'), import('jspdf-autotable')])
        const report = new jsPDF({ orientation: 'landscape' })
        report.text('AppliQ | ' + l10n('Laporan lamaran'), 14, 17)
        autoTable(report, { head: [headers], body: records, startY: 23 })
        report.save(fileName + '.pdf')
      }
    } catch {
      setError('Laporan gagal dibuat.')
    } finally {
      setBusy(false)
    }
  }
  return <details className="report-menu">
    <summary>{l10n("Ekspor")}</summary>
    <div className="popover">
      <button onClick={onCsv}>CSV</button>
      <button disabled={busy} onClick={() => void exportReport('xlsx')}>Excel (.xlsx)</button>
      <button disabled={busy} onClick={() => void exportReport('pdf')}>PDF</button>
      {error && <small role="alert">{l10n(error)}</small>}
    </div>
  </details>
}
