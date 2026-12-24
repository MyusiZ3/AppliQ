import { CalendarDays, ChevronRight, RefreshCw } from 'lucide-react'
import { useLanguage } from './Language'
import type { UpcomingScheduleState } from './upcomingSchedule'

const scheduleLabels = {
  id: {
    title: 'Agenda mendatang', all: 'Lihat agenda', empty: 'Belum ada jadwal mendatang.',
    loading: 'Memuat agenda.', refreshing: 'Memperbarui agenda.',
    error: 'Agenda tidak dapat dimuat.', stale: 'Agenda tidak dapat diperbarui.', retry: 'Muat ulang',
    count: (n: number) => n.toLocaleString('id') + ' jadwal mendatang',
  },
  en: {
    title: 'Upcoming schedule', all: 'View schedule', empty: 'No upcoming events.',
    loading: 'Loading schedule.', refreshing: 'Refreshing schedule.',
    error: 'Could not load schedule.', stale: 'Could not refresh schedule.', retry: 'Reload',
    count: (n: number) => n.toLocaleString('en') + (n === 1 ? ' upcoming event' : ' upcoming events'),
  },
  ja: {
    title: '\u4eca\u5f8c\u306e\u65e5\u7a0b', all: '\u65e5\u7a0b\u3092\u898b\u308b', empty: '\u4eca\u5f8c\u306e\u65e5\u7a0b\u306f\u3042\u308a\u307e\u305b\u3093\u3002',
    loading: '\u65e5\u7a0b\u3092\u8aad\u307f\u8fbc\u307f\u4e2d\u3002', refreshing: '\u65e5\u7a0b\u3092\u66f4\u65b0\u4e2d\u3002',
    error: '\u65e5\u7a0b\u3092\u8aad\u307f\u8fbc\u3081\u307e\u305b\u3093\u3002', stale: '\u65e5\u7a0b\u3092\u66f4\u65b0\u3067\u304d\u307e\u305b\u3093\u3002', retry: '\u518d\u8aad\u307f\u8fbc\u307f',
    count: (n: number) => n.toLocaleString('ja') + '\u4ef6\u306e\u4e88\u5b9a',
  },
  ko: {
    title: '\uc608\uc815\ub41c \uc77c\uc815', all: '\uc77c\uc815 \ubcf4\uae30', empty: '\uc608\uc815\ub41c \uc77c\uc815\uc774 \uc5c6\uc2b5\ub2c8\ub2e4.',
    loading: '\uc77c\uc815\uc744 \ubd88\ub7ec\uc624\ub294 \uc911\uc785\ub2c8\ub2e4.', refreshing: '\uc77c\uc815\uc744 \uac31\uc2e0\ud558\ub294 \uc911\uc785\ub2c8\ub2e4.',
    error: '\uc77c\uc815\uc744 \ubd88\ub7ec\uc624\uc9c0 \ubabb\ud588\uc2b5\ub2c8\ub2e4.', stale: '\uc77c\uc815\uc744 \uac31\uc2e0\ud558\uc9c0 \ubabb\ud588\uc2b5\ub2c8\ub2e4.', retry: '\ub2e4\uc2dc \ubd88\ub7ec\uc624\uae30',
    count: (n: number) => n.toLocaleString('ko') + '\uac74\uc758 \uc608\uc815',
  },
} as const

export function UpcomingSchedule({ schedule }: { schedule: UpcomingScheduleState }) {
  const { locale } = useLanguage()
  const text = scheduleLabels[locale]
  const { items, count, loading, error, refresh, now } = schedule
  const year = new Date(now).getFullYear()
  const shortDate = new Intl.DateTimeFormat(locale, { weekday: 'short', day: 'numeric', month: 'short' })
  const fullDate = new Intl.DateTimeFormat(locale, { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' })
  const time = new Intl.DateTimeFormat(locale, { hour: '2-digit', minute: '2-digit' })

  return <section className="panel upcoming-schedule" aria-labelledby="upcoming-title" aria-busy={loading}>
    <header className="bar upcoming-header">
      <h2 id="upcoming-title"><CalendarDays aria-hidden="true" />{text.title}
        {!loading && !error && count > 0 && <span className="upcoming-count" aria-label={text.count(count)}>{count.toLocaleString(locale)}</span>}
      </h2>
      <a className="text-action" href="#agenda">{text.all}<ChevronRight aria-hidden="true" /></a>
    </header>
    {error ? <div className="upcoming-state">
      <p role="status">{items.length ? text.stale : text.error}</p>
      <button type="button" className="secondary upcoming-retry" onClick={refresh} disabled={loading}>
        <RefreshCw aria-hidden="true" />{text.retry}
      </button>
    </div> : loading ? <p className="upcoming-state" role="status">{items.length ? text.refreshing : text.loading}</p>
      : !items.length && <p className="upcoming-state" role="status">{text.empty}</p>}
    {items.length > 0 && <ul className="upcoming-events">
      {items.map(({ stage, application, start }) => <li className="upcoming-event" key={stage.id}>
        <time dateTime={start.toISOString()} className="upcoming-date">
          <strong>{(start.getFullYear() === year ? shortDate : fullDate).format(start)}</strong>
          <span>{time.format(start)}</span>
        </time>
        <div className="upcoming-event-copy">
          <strong>{stage.stage_name}</strong>
          <span>{application.company_name}</span>
          <small>{application.position_title}</small>
        </div>
      </li>)}
    </ul>}
  </section>
}
