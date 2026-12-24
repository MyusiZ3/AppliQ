import { translate, useLanguage, type Locale } from './Language'
import { useMemo, useState } from 'react'
import { ChartColumn, ChartPie, Compass, Bell, ArrowDownRight, ArrowUpRight, CheckCircle2, ChevronDown, Clock3, MailQuestion } from 'lucide-react'
import { portals, statuses, type Application, type Status } from './applications'

const dayMs = 86_400_000


// Both dates represent calendar days, regardless of the browser's time zone.
export function applicationAge(today: string, row: Application) {
  return (Date.parse(today) - Date.parse(row.applied_date)) / dayMs
}

interface InsightProps {
  rows: Application[]
  today: string
}

export function Activity({ rows, today }: InsightProps) {
  const { locale, label: l10n } = useLanguage()
  const fullDate = new Intl.DateTimeFormat(locale, { dateStyle: 'medium', timeZone: 'UTC' })
  const weekday = new Intl.DateTimeFormat(locale, { weekday: 'short', timeZone: 'UTC' })
  const shortDate = new Intl.DateTimeFormat(locale, { day: 'numeric', month: 'short', timeZone: 'UTC' })
  const countLabel = (count: number) => count + ' ' + (locale === 'en' && count === 1 ? 'application' : l10n('lamaran'))
  const [period, setPeriod] = useState(() => [7, 14].find(length =>
    rows.some(row => applicationAge(today, row) >= 0 && applicationAge(today, row) < length)
  ) ?? 30)
  const { days, total, previous, companies } = useMemo(() => {
    const days = Array.from({ length: period }, (_, index) => ({
      date: new Date(Date.parse(today) - (period - index - 1) * dayMs),
      count: 0,
    }))
    const companies = new Set<string>()
    let total = 0
    let previous = 0
    for (const row of rows) {
      const age = applicationAge(today, row)
      if (age >= 0 && age < period) {
        days[period - 1 - age].count++
        companies.add(row.company_name.trim().toLowerCase())
        total++
      } else if (age >= period && age < period * 2) {
        previous++
      }
    }
    return { days, total, previous, companies: companies.size }
  }, [period, rows, today])

  const peak = Math.max(1, ...days.map(day => day.count))
  const step = Math.ceil(peak / 3)
  const ticks = Array.from({ length: Math.ceil(peak / step) + 1 }, (_, i) => i * step).reverse()
  const delta = total - previous
  return (
    <section className="panel activity" aria-labelledby="activity-title">
      <header className="bar">
        <h2 id="activity-title"><ChartColumn />{l10n("Aktivitas lamaran")}</h2>
        <label className="period">
          <select aria-label={l10n("Periode aktivitas")} value={period} onChange={e => setPeriod(Number(e.target.value))}>
            {[7, 14, 30].map(length => <option key={length} value={length}>{length}{" " + l10n("hari")}</option>)}
          </select>
          <ChevronDown />
        </label>
      </header>
      {total === 0 ? (
        <div className="overview-empty">
          <p>{l10n("Tidak ada lamaran dalam") + " "}{period}{" " + l10n("hari terakhir.")}</p>
          {previous > 0 && <p className="comparison">{locale === 'en'
            ? `${countLabel(previous)} in the previous ${period} days.`
            : `${previous} ${l10n('lamaran dalam')} ${period} ${l10n('hari sebelumnya.')}`}</p>}
        </div>
      ) : (
        <div className="activity-summary">
          <div className="metric"><strong>{total}</strong>{locale === 'en'
            ? `${total === 1 ? 'application' : 'applications'} across ${companies} ${companies === 1 ? 'company' : 'companies'}`
            : `${l10n('lamaran di')} ${companies} ${l10n('perusahaan')}`}</div>
          <p className="comparison">
            {delta !== 0 && (delta > 0 ? <ArrowUpRight /> : <ArrowDownRight />)}
            {locale === 'en'
              ? `${delta === 0 ? 'Same as' : `${Math.abs(delta)} ${delta > 0 ? 'more' : 'fewer'} than`} the previous ${period} days`
              : `${delta === 0 ? l10n('Sama dengan') : `${Math.abs(delta)} ${l10n(delta > 0 ? 'lebih banyak' : 'lebih sedikit')} ${l10n('dari')}`} ${period} ${l10n('hari sebelumnya')}`}
          </p>
        </div>
      )}
      {total > 0 && (
        <div className="plot">
          <div className="chart-ticks" aria-hidden="true">
            {ticks.map(tick => <span key={tick}>{tick}</span>)}
          </div>
          <ol className="daily-chart" aria-label={l10n("Jumlah lamaran per hari")} data-dense={period > 7}>
            {days.map(({ date, count }, index) => {
              const label = fullDate.format(date) + ' · ' + countLabel(count)
              const showDate = index === 0 || index === period - 1 || index === Math.floor(period / 2)
              const quarter = index === Math.floor(period / 4) || index === Math.floor(period * .75)
              return (
                <li key={date.getTime()} aria-label={label}>
                  <span className="day-bar" data-peak={count === peak} data-empty={count === 0} style={{ height: count / ticks[0] * 100 + '%' }}>
                    {count > 0 && period === 7 && <b>{count}</b>}
                  </span>
                  <span aria-hidden="true" className="day-detail">{shortDate.format(date)} · {countLabel(count)}</span>
                  <span className="day-label" data-extra={quarter && period > 7}>
                    {period === 7 ? weekday.format(date) : (showDate || quarter) && shortDate.format(date)}
                  </span>
                </li>
              )
            })}
          </ol>
        </div>
      )}
    </section>
  )
}

const milestones = ['Interview', 'Offering', 'Accepted'] as const

export function Progress({ rows, onFilter }: {
  rows: Application[]
  onFilter: (status: Status | '') => void
}) {
  const { label: l10n } = useLanguage()
  const [history, setHistory] = useState(false)
  // Each application has one current status, but may have reached several stages.
  const { segments, stages } = useMemo(() => {
    const counts = new Map<Status, number>()
    for (const row of rows) counts.set(row.status, (counts.get(row.status) ?? 0) + 1)
    const segments = statuses.map(status => ({ status, count: counts.get(status) ?? 0 }))
    const stages = milestones.map(status => ({
      status,
      count: rows.filter(row => row.status === status ||
        row.reached_stages.includes(status.toLowerCase())).length,
    }))
    return { segments, stages }
  }, [rows])

  return (
    <section className="progress" aria-labelledby="progress-title">
      <header className="bar">
        <h2 id="progress-title"><ChartPie />{l10n("Progres lamaran")}</h2>
        <div className="progress-switch" role="group" aria-label={l10n("Tampilan progres")}>
          <button aria-pressed={!history} onClick={() => setHistory(false)}>Status</button>
          <button aria-pressed={history} onClick={() => setHistory(true)}>{l10n("Tahapan")}</button>
        </div>
      </header>
      {history ? (
        <div className="milestones">
          <p>{l10n("Tahap yang pernah dicapai dari") + " "}{rows.length}{" " + l10n("lamaran")}</p>
          <dl>
            {stages.map(({ status, count }) => (
              <div key={status} data-status={status}>
                <dt>{status}</dt><dd>{count}</dd>
                <dd className="source-track" aria-hidden="true">
                  <i style={{ width: count / rows.length * 100 + '%' }} />
                </dd>
              </div>
            ))}
          </dl>
        </div>
      ) : (
        <div className="current-status">
          <div className="status-strip" aria-hidden="true">
            {segments.map(({ status, count }) => count > 0 && (
              <span key={status} data-status={status} style={{ flexGrow: count }} />
            ))}
          </div>
          <div className="status-list">
            {segments.map(({ status, count }) => (
              <a key={status} href="#lamaran" data-status={status} onClick={() => onFilter(status)}>
                {status}<strong>{count}</strong>
              </a>
            ))}
          </div>
        </div>
      )}
    </section>
  )
}

export function sourceLabel(row: Application, locale: Locale) {
  const source = row.job_portal.trim()
  const key = Object.keys(portals).find(key => key === source || portals[key as keyof typeof portals] === source)
  if (key === 'lainnya' && row.job_portal_custom.trim()) return row.job_portal_custom.trim()
  return key ? translate(locale, portals[key as keyof typeof portals]) : source
}

export function Sources({ rows }: { rows: Application[] }) {
  const { locale, label: l10n } = useLanguage()
  const sources = useMemo(() => {
    const counts = new Map<string, number>()
    for (const row of rows) {
      const label = sourceLabel(row, locale)
      if (label) counts.set(label, (counts.get(label) ?? 0) + 1)
    }
    return Array.from(counts).sort((a, b) => b[1] - a[1]).slice(0, 5)
  }, [rows, locale])
  if (!sources.length) return null
  return (
    <section className="sources" aria-labelledby="sources-title">
      <h2 id="sources-title"><Compass />{l10n("Sumber lamaran")}</h2>
      <dl>
        {sources.map(([label, count]) => (
          <div key={label}>
            <dt className="clip" title={label}>{label}</dt>
            <dd className="source-track" aria-hidden="true">
              <i style={{ width: count / rows.length * 100 + '%' }} />
            </dd>
            <dd>{count}</dd>
          </div>
        ))}
      </dl>
    </section>
  )
}

export function FollowUps({ rows, today, onEdit, onRead, compact = false, onTemplate }: InsightProps & {
  onEdit: (row: Application) => void
  onRead?: (row: Application) => Promise<void>
  compact?: boolean
  onTemplate?: (row: Application) => void
}) {
  const { locale, label: l10n } = useLanguage()
  const [expanded, setExpanded] = useState(false)
  const [updating, setUpdating] = useState<string | null>(null)
  const [error, setError] = useState('')
  const pending = useMemo(() => rows.filter(row =>
    !row.follow_up_read && (row.status === 'Applied' || row.status === 'No Response') &&
    applicationAge(today, row) >= 7
  ).reverse(), [rows, today])
  const limit = compact ? 3 : 8
  const visible = expanded ? pending : pending.slice(0, limit)
  return (
    <section className="panel follow-ups" aria-labelledby="follow-title">
      <header className="bar">
        <h2 id="follow-title">{compact && <Bell />}{l10n(compact ? 'Tindak lanjut' : 'Menunggu tindak lanjut')}</h2>
        {compact && pending.length > 0 && <a className="text-action" href="#tindak-lanjut">{l10n("Lihat semua")}</a>}
        {!compact && pending.length > limit && (
          <button className="text-action" aria-expanded={expanded} onClick={() => setExpanded(!expanded)}>
            {expanded ? l10n('Ringkas') : l10n('Lihat semua') + ' (' + pending.length + ')'}
          </button>
        )}
      </header>
      {compact && pending.length > 0 && <p className="follow-note">
        {locale === 'en' && pending.length === 1 ? '1 application has been waiting for at least 7 days.'
          : pending.length + ' ' + l10n('lamaran belum mendapat respons selama 7 hari atau lebih.')}
      </p>}
      {visible.length === 0 && (
        <div className="caught-up"><CheckCircle2 />{l10n("Belum ada lamaran yang perlu ditindaklanjuti.")}</div>
      )}
      {error && <p role="alert" className="notice">{l10n(error)}</p>}
      {visible.map(row => (
        <div className="follow-entry" key={row.id}>
          <button className="follow-row" onClick={() => onEdit(row)}>
            <span className="follow-icon">{row.status === 'Applied' ? <Clock3 /> : <MailQuestion />}</span>
            <span className="follow-copy">
              <strong className="clip">{row.company_name}{!compact && ' · ' + row.position_title}</strong>
              {compact && <small className="clip">{row.position_title}</small>}
              <small>{!compact && row.status + ' · '}{l10n("Dilamar") + " "}{applicationAge(today, row)}{" " + l10n("hari lalu")}</small>
            </span>
          </button>
          {onTemplate && <button className="secondary" onClick={() => onTemplate(row)}>{l10n("Templat HR")}</button>}
          {onRead && <button className="secondary" disabled={updating !== null}
            onClick={async () => {
              setUpdating(row.id)
              setError('')
              try { await onRead(row) }
              catch { setError('Tindak lanjut gagal ditandai. Coba lagi.') }
              finally { setUpdating(null) }
            }}>{l10n(updating === row.id ? 'Menyimpan…' : 'Tandai dibaca')}</button>}
        </div>
      ))}
    </section>
  )
}

export function WorkAnalytics({ rows }: { rows: Application[] }) {
  const { locale, label: l10n } = useLanguage()
  const systems = new Map<string, number>()
  for (const row of rows) {
    const label = row.work_system.trim()
    if (label) systems.set(label, (systems.get(label) ?? 0) + 1)
  }
  const accepted = rows.filter(row => row.status === 'Accepted').length
  const total = [...systems.values()].reduce((sum, count) => sum + count, 0)
  return <section className="work-analytics">
    <h2>{l10n("Hasil dan sistem kerja")}</h2>
    <p><strong>{new Intl.NumberFormat(locale, { style: 'percent', maximumFractionDigits: 1 }).format(accepted / rows.length)}</strong>
      {' · '}{accepted}{" " + l10n("dari") + " "}{rows.length}{" " + l10n("lamaran diterima")}</p>
    {total > 0 ? <dl>{[...systems].sort((a, b) => b[1] - a[1]).map(([label, count]) =>
      <div key={label}><dt>{l10n(label)}</dt><dd><meter min={0} max={total} value={count} /> {count}</dd></div>
    )}</dl> : <p>{l10n("Belum ada data sistem kerja.")}</p>}
  </section>
}
