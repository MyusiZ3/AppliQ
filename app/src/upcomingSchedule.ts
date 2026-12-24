import { useCallback, useEffect, useMemo, useRef, useState } from 'react'
import { isWaitingStageResult, loadStages, type Stage } from './Agenda'
import type { Application } from './applications'

export type UpcomingEvent = { stage: Stage; application: Application; start: Date }
export type UpcomingScheduleState = {
  items: UpcomingEvent[]
  count: number
  loading: boolean
  error: boolean
  refresh: () => void
  stages: Stage[]
  now: number
}

const activeStatuses = new Set(['Applied', 'Interview', 'Offering', 'No Response'])
const limit = 3
const refreshInterval = 120_000
const staleAfter = 3_000
const clockInterval = 30_000

function uniqueStages(stages: Stage[]) {
  const seen = new Set<string>()
  return stages.filter(stage => {
    if (!stage.id || seen.has(stage.id)) return false
    seen.add(stage.id)
    return true
  })
}

// The Agenda treats a waiting stage at exactly 'now' as current, not overdue.
// Match that boundary, but exclude terminal applications and records outside the owner's applications.
export function selectUpcomingEvents(stages: Stage[], rows: Application[], now: number): UpcomingEvent[] {
  const applications = new Map(rows.filter(row => activeStatuses.has(row.status)).map(row => [row.id, row]))
  const events: UpcomingEvent[] = []
  for (const stage of uniqueStages(stages)) {
    const application = applications.get(stage.application_id)
    const time = Date.parse(stage.scheduled_at ?? '')
    if (!application || !isWaitingStageResult(stage.result) || !Number.isFinite(time) || time < now) continue
    events.push({ stage, application, start: new Date(time) })
  }
  return events.sort((a, b) => +a.start - +b.start || a.stage.id.localeCompare(b.stage.id))
}

type Snapshot = { owner: string; stages: Stage[]; loading: boolean; error: boolean }
const initialSnapshot = (owner: string): Snapshot => ({ owner, stages: [], loading: true, error: false })

// One owner-scoped future-stage request serves both overview and the notification bell.
export function useUpcomingSchedule(owner: string, rows: Application[], overviewActive: boolean): UpcomingScheduleState {
  const [snapshot, setSnapshot] = useState(() => initialSnapshot(owner))
  const [now, setNow] = useState(Date.now)
  const request = useRef<AbortController | null>(null)
  const lastAttempt = useRef({ owner, at: 0 })
  const wasOverview = useRef(overviewActive)

  const refresh = useCallback(() => {
    request.current?.abort()
    const controller = new AbortController()
    request.current = controller
    const started = Date.now()
    lastAttempt.current = { owner, at: started }
    setNow(started)
    setSnapshot(previous => previous.owner === owner
      ? { ...previous, loading: true, error: false } : initialSnapshot(owner))
    void loadStages(owner, controller.signal, true).then(stages => {
      if (!controller.signal.aborted) {
        setSnapshot({ owner, stages: uniqueStages(stages), loading: false, error: false })
        setNow(Date.now())
      }
    }).catch(() => {
      if (!controller.signal.aborted) {
        setSnapshot(previous => previous.owner === owner
          ? { ...previous, loading: false, error: true }
          : { ...initialSnapshot(owner), loading: false, error: true })
        setNow(Date.now())
      }
    }).finally(() => {
      if (request.current === controller) request.current = null
    })
  }, [owner])

  const refreshIfStale = useCallback(() => {
    setNow(Date.now())
    if (!request.current && (lastAttempt.current.owner !== owner ||
      Date.now() - lastAttempt.current.at >= staleAfter)) refresh()
  }, [owner, refresh])

  useEffect(() => {
    refresh()
    const timer = window.setInterval(refresh, refreshInterval)
    function visible() {
      if (document.visibilityState === 'visible') refreshIfStale()
    }
    window.addEventListener('appliq-agenda-change', refresh)
    window.addEventListener('online', refresh)
    document.addEventListener('visibilitychange', visible)
    return () => {
      request.current?.abort()
      request.current = null
      window.clearInterval(timer)
      window.removeEventListener('appliq-agenda-change', refresh)
      window.removeEventListener('online', refresh)
      document.removeEventListener('visibilitychange', visible)
    }
  }, [refresh, refreshIfStale])

  useEffect(() => {
    if (overviewActive && !wasOverview.current) refreshIfStale()
    wasOverview.current = overviewActive
  }, [overviewActive, refreshIfStale])

  // Suppress a previous owner's state immediately, before the new request resolves.
  const current = snapshot.owner === owner ? snapshot : initialSnapshot(owner)
  const upcoming = useMemo(() => selectUpcomingEvents(current.stages, rows, now), [current.stages, rows, now])
  const nextStart = upcoming[0]?.start.getTime()
  useEffect(() => {
    // Retain the notification clock cadence, but wake just after the nearest event
    // starts, so a departed event doesn't linger until the next polling request.
    const wait = nextStart === undefined ? clockInterval
      : Math.min(clockInterval, Math.max(1, nextStart - Date.now() + 1))
    const timer = window.setTimeout(() => setNow(Date.now()), wait)
    return () => window.clearTimeout(timer)
  }, [now, nextStart])

  return { items: upcoming.slice(0, limit), count: upcoming.length, loading: current.loading,
    error: current.error, refresh, stages: current.stages, now }
}
