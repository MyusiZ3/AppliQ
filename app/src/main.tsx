import { useEffect, useRef, useState } from 'react'
import { createRoot } from 'react-dom/client'
import { ArrowLeft, Download, LoaderCircle } from 'lucide-react'
import type { Session } from '@supabase/supabase-js'
import { restoreSession, supabase } from './client'
import { GoogleLogin } from './GoogleLogin'
import Workspace from './Workspace'
import { readBrowserLocale, saveBrowserLocale, translate, type Locale } from './Language'
import '@fontsource-variable/plus-jakarta-sans'
import './style.css'
import './parity.css'

const landing = '../'
const mascotIntro = '../assets/logo_cat_anim.webp'
const mascotStill = '../assets/cat_anim_resting.png'
const mascotAnimationDuration = 4018

function LoginMascot() {
  const [playIntro, setPlayIntro] = useState(true)
  const stopTimer = useRef<number | undefined>(undefined)

  useEffect(() => () => window.clearTimeout(stopTimer.current), [])

  return (
    <picture>
      {playIntro && <source media="(prefers-reduced-motion: no-preference)" srcSet={mascotIntro} />}
      <img
        className="login-mascot"
        src={mascotStill}
        width="320"
        height="320"
        alt=""
        onLoad={({ currentTarget }) => {
          window.clearTimeout(stopTimer.current)
          if (playIntro && currentTarget.currentSrc === new URL(mascotIntro, document.baseURI).href) {
            stopTimer.current = window.setTimeout(() => setPlayIntro(false), mascotAnimationDuration)
          }
        }}
        onError={() => setPlayIntro(false)}
      />
    </picture>
  )
}

function Login({ initialError }: { initialError: string }) {
  const [locale, setLocale] = useState(readBrowserLocale)
  const l10n = (text: string) => translate(locale, text)
  useEffect(() => {
    document.documentElement.lang = locale
    document.title = translate(locale, 'Masuk ke AppliQ')
  }, [locale])
  return <div className="login">
    <header className="login-header">
      <a href={landing}><ArrowLeft aria-hidden="true" />{l10n('Beranda')}</a>
      <a href={landing + '#hero-download-btn'}><Download aria-hidden="true" />{l10n('Unduh Android')}</a>
    </header>
    <main className="login-content">
      <LoginMascot />
      <h1>{l10n('Masuk ke AppliQ')}</h1>
      <p>{l10n('Untuk melihat lamaran dari HP, gunakan akun Google yang sama.')}</p>
      <GoogleLogin locale={locale} initialError={initialError} />
    </main>
    <footer className="login-footer">
      <a href={landing + 'privacy.html'}>{l10n('Privasi')}</a>
      <a href={landing + 'terms.html'}>{l10n('Ketentuan penggunaan')}</a>
      <select className="login-language" aria-label={locale === 'id' ? 'Bahasa' : 'Language'} value={locale}
        onChange={event => {
          const next = event.target.value as Locale
          saveBrowserLocale(next)
          setLocale(next)
        }}>
        <option value="id">Indonesia</option><option value="en">English</option>
        <option value="ja">日本語</option><option value="ko">한국어</option>
      </select>
    </footer>
  </div>
}

function App() {
  const [session, setSession] = useState<Session | null>()
  const [error, setError] = useState('')

  useEffect(() => {
    let active = true
    let unsubscribe: (() => void) | undefined
    async function start() {
      try {
        const initial = await restoreSession()
        if (active) setSession(initial)
      } catch (reason) {
        if (!active) return
        setError(reason instanceof Error && ['Login dibatalkan. Silakan coba lagi.', 'Sesi login kedaluwarsa. Masuk lagi dari browser ini.'].includes(reason.message)
          ? reason.message : 'Sesi tidak dapat dipulihkan. Silakan masuk lagi.')
        setSession(null)
      }
      if (!active) return
      const { data } = supabase.auth.onAuthStateChange((event, next) => {
        if (event !== 'INITIAL_SESSION' || next) {
          setError('')
          setSession(next)
        }
      })
      unsubscribe = () => data.subscription.unsubscribe()
    }
    void start()
    return () => { active = false; unsubscribe?.() }
  }, [])

  if (session === undefined) return <div className="splash" role="status"><LoaderCircle className="spin" />{translate(readBrowserLocale(), 'Memuat AppliQ…')}</div>
  return session ? <Workspace key={session.user.id} session={session} /> : <Login initialError={error} />
}

createRoot(document.getElementById('root')!).render(<App />)
