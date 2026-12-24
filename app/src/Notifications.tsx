import { useEffect, useMemo, useState } from 'react'
import { Bell } from 'lucide-react'
import { isWaitingStageResult, type Stage } from './Agenda'
import type { UpcomingScheduleState } from './upcomingSchedule'
import { localDate, type Application } from './applications'
import { applicationAge } from './Insights'

const hour = 3_600_000

export function Notifications({ owner, rows, enabled, english, onRead, onEdit, schedule }: {
  owner: string; rows: Application[]; enabled: boolean; english: boolean
  onRead: (items: Application[]) => Promise<void>; onEdit: (row: Application) => void
  schedule: Pick<UpcomingScheduleState, 'stages' | 'now' | 'error'>
}) {
  const { stages, now } = schedule
  const [readError, setReadError] = useState(false)
  const error = readError || schedule.error
  const [busy, setBusy] = useState(false)
  const readKey = 'appliq-notifications-read:' + owner
  const [read, setRead] = useState(() => {
    try { return new Set<string>(JSON.parse(localStorage.getItem(readKey) ?? '[]')) }
    catch { return new Set<string>() }
  })
  const today = localDate()
  const pending = useMemo(() => rows.filter(row => !row.follow_up_read &&
    ['Applied', 'No Response'].includes(row.status) && applicationAge(today, row) >= 7), [rows, today])
  const upcoming = stages.filter(stage => {
    const delta = Date.parse(stage.scheduled_at ?? '') - now
    return delta > 0 && delta <= 24 * hour && isWaitingStageResult(stage.result)
  })
  const stageKey = (stage: Stage) => stage.id + ':' + stage.scheduled_at
  const count = pending.length + upcoming.filter(stage => !read.has(stageKey(stage))).length

  useEffect(() => {
    if (!enabled || !('Notification' in window) || Notification.permission !== 'granted') return
    async function notify(id: string, body: string, href: string) {
      const key = 'appliq-notified:' + owner + ':' + id
      if (localStorage.getItem(key)) return
      try {
        localStorage.setItem(key, today)
        if ('serviceWorker' in navigator) {
          const registration = await navigator.serviceWorker.register('./reminder-worker.js')
          const worker = registration.active ? registration : await navigator.serviceWorker.ready
          if (Notification.permission === 'granted') {
            await worker.showNotification('AppliQ', { body, tag: id, icon: './appliq.png', data: { section: href } })
          }
        } else {
          const notification = new Notification('AppliQ', { body, tag: id, icon: './appliq.png' })
          notification.onclick = () => { window.focus(); window.location.hash = href; notification.close() }
        }
      } catch {
        localStorage.removeItem(key)
      }
    }
    for (const stage of upcoming) {
      if (!read.has(stageKey(stage)) && Date.parse(stage.scheduled_at ?? '') - now <= hour) {
        void notify(stageKey(stage), stage.stage_name, 'agenda')
      }
    }
    if (pending.length) void notify('follow-ups:' + today, english
      ? pending.length + ' applications to follow up' : pending.length + ' lamaran perlu ditindaklanjuti', 'tindak-lanjut')
  }, [enabled, english, now, owner, pending, read, today, upcoming])

  async function mark(items: Application[], agenda: Stage[]) {
    setBusy(true)
    setReadError(false)
    try {
      if (items.length) await onRead(items)
      const next = new Set([...read, ...agenda.map(stageKey)].slice(-500))
      localStorage.setItem(readKey, JSON.stringify([...next]))
      setRead(next)
    } catch { setReadError(true) }
    finally { setBusy(false) }
  }
  const label = english ? 'Notifications' : 'Notifikasi'
  return <details className="notifications">
    <summary className="icon" aria-label={label + ' (' + count + ')'} title={label}>
      <Bell />{count > 0 && <span>{count > 99 ? '99+' : count}</span>}
    </summary>
    <div className="popover notification-list">
      <header className="bar"><strong>{label}</strong>
        {count > 0 && <button className="text-action" disabled={busy} onClick={() => void mark(pending, upcoming)}>
          {english ? 'Mark all read' : 'Tandai semua dibaca'}
        </button>}
      </header>
      {error && <p role="alert">{english ? 'Notifications could not sync.' : 'Notifikasi gagal disinkronkan.'}</p>}
      {!pending.length && !upcoming.length && <p>{english ? 'No new reminders.' : 'Belum ada pengingat.'}</p>}
      {upcoming.map(stage => <div className="bar" key={stage.id}>
        <a href="#agenda" onClick={event => { event.currentTarget.closest('details')!.open = false }}>
          {stage.stage_name}<small>{new Date(stage.scheduled_at!).toLocaleString(english ? 'en' : 'id')}</small>
        </a>
        {!read.has(stageKey(stage)) && <button disabled={busy} onClick={() => void mark([], [stage])}>
          {english ? 'Read' : 'Dibaca'}
        </button>}
      </div>)}
      {pending.map(row => <div className="bar" key={row.id}>
        <button onClick={event => { event.currentTarget.closest('details')!.open = false; onEdit(row) }}>
          {row.company_name} · {row.position_title}
        </button>
        <button disabled={busy} onClick={() => void mark([row], [])}>{english ? 'Read' : 'Dibaca'}</button>
      </div>)}
    </div>
  </details>
}
