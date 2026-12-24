import { useEffect, useRef, useState } from 'react'
import type { Locale } from './Language'
import { translate } from './Language'
import { appUrl, driveConsentKey, driveLoginPendingKey, driveReturnKey, supabase } from './client'
import { createGoogleNonce, googleWebClientId, loadGoogleIdentity, matchesGoogleCredential, type GoogleCredential, type GoogleIdentityApi } from './googleIdentity'

const messages = {
  "id": {
    "cancelled": "Percobaan pop-up dibatalkan. Coba lagi atau gunakan metode redirect.",
    "loading": "Menyiapkan login Google.",
    "waiting": "Pilih akun di jendela Google. Jika jendela tidak terbuka atau ditutup, batalkan dan coba lagi.",
    "checking": "Memverifikasi login Google.",
    "redirecting": "Membuka login melalui redirect.",
    "missing": "Login pop-up Google belum dikonfigurasi. Gunakan metode redirect.",
    "unavailable": "Login pop-up Google tidak tersedia. Coba lagi atau gunakan metode redirect.",
    "timeout": "Google tidak menyelesaikan login. Coba lagi atau gunakan metode redirect.",
    "invalid": "Login Google tidak dapat diverifikasi. Coba lagi.",
    "failed": "Login Google gagal. Coba lagi atau gunakan metode redirect.",
    "redirectFailed": "Gagal membuka login melalui redirect. Periksa koneksi dan coba lagi.",
    "retry": "Coba lagi pop-up",
    "cancel": "Batalkan percobaan pop-up",
    "fallback": "Masuk melalui redirect",
    "fallbackHint": "Alternatif jika pop-up tidak berfungsi."
  },
  "en": {
    "cancelled": "Popup attempt canceled. Retry or use redirect sign-in.",
    "loading": "Preparing Google sign-in.",
    "waiting": "Choose an account in the Google window. If it did not open or was closed, cancel and try again.",
    "checking": "Verifying Google sign-in.",
    "redirecting": "Opening redirect sign-in.",
    "missing": "Google popup sign-in is not configured. Use redirect sign-in.",
    "unavailable": "Google popup sign-in is unavailable. Retry or use redirect sign-in.",
    "timeout": "Google did not finish signing in. Retry or use redirect sign-in.",
    "invalid": "Google sign-in could not be verified. Try again.",
    "failed": "Google sign-in failed. Retry or use redirect sign-in.",
    "redirectFailed": "Could not open redirect sign-in. Check your connection and retry.",
    "retry": "Retry popup sign-in",
    "cancel": "Cancel popup attempt",
    "fallback": "Sign in via redirect",
    "fallbackHint": "Alternative if the popup does not work."
  },
  "ja": {
    "cancelled": "\u30dd\u30c3\u30d7\u30a2\u30c3\u30d7\u30ed\u30b0\u30a4\u30f3\u3092\u30ad\u30e3\u30f3\u30bb\u30eb\u3057\u307e\u3057\u305f\u3002\u518d\u8a66\u884c\u3059\u308b\u304b\u30ea\u30c0\u30a4\u30ec\u30af\u30c8\u65b9\u5f0f\u3092\u4f7f\u7528\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "loading": "Google ログインを準備しています。",
    "waiting": "Google のウィンドウでアカウントを選択してください。開かない場合や閉じた場合は、キャンセルしてやり直してください。",
    "checking": "Google ログインを確認しています。",
    "redirecting": "リダイレクト方式でログインを開始しています。",
    "missing": "Google ポップアップログインが設定されていません。リダイレクト方式を使用してください。",
    "unavailable": "Google ポップアップログインを利用できません。再試行するかリダイレクト方式を使用してください。",
    "timeout": "Google ログインが完了しませんでした。再試行するかリダイレクト方式を使用してください。",
    "invalid": "Google ログインを確認できませんでした。やり直してください。",
    "failed": "Google ログインに失敗しました。再試行するかリダイレクト方式を使用してください。",
    "redirectFailed": "リダイレクト方式を開けませんでした。接続を確認してやり直してください。",
    "retry": "ポップアップログインを再試行",
    "cancel": "ポップアップをキャンセル",
    "fallback": "リダイレクト方式でログイン",
    "fallbackHint": "ポップアップが利用できない場合の方法です。"
  },
  "ko": {
    "cancelled": "\ud31d\uc5c5 \ub85c\uadf8\uc778 \uc2dc\ub3c4\uac00 \ucde8\uc18c\ub418\uc5c8\uc2b5\ub2c8\ub2e4. \ub2e4\uc2dc \uc2dc\ub3c4\ud558\uac70\ub098 \ub9ac\ub514\ub809\uc158 \ub85c\uadf8\uc778\uc744 \uc0ac\uc6a9\ud558\uc138\uc694.",
    "loading": "Google 로그인을 준비하는 중입니다.",
    "waiting": "Google 창에서 계정을 선택하세요. 창이 열리지 않거나 닫힌 경우 취소한 뒤 다시 시도하세요.",
    "checking": "Google 로그인을 확인하는 중입니다.",
    "redirecting": "리디렉션 로그인을 여는 중입니다.",
    "missing": "Google 팝업 로그인이 설정되지 않았습니다. 리디렉션 로그인을 사용하세요.",
    "unavailable": "Google 팝업 로그인을 사용할 수 없습니다. 다시 시도하거나 리디렉션 로그인을 사용하세요.",
    "timeout": "Google 로그인이 완료되지 않았습니다. 다시 시도하거나 리디렉션 로그인을 사용하세요.",
    "invalid": "Google 로그인을 확인하지 못했습니다. 다시 시도하세요.",
    "failed": "Google 로그인에 실패했습니다. 다시 시도하거나 리디렉션 로그인을 사용하세요.",
    "redirectFailed": "리디렉션 로그인을 열 수 없습니다. 연결을 확인하고 다시 시도하세요.",
    "retry": "팝업 로그인 다시 시도",
    "cancel": "팝업 시도 취소",
    "fallback": "리디렉션으로 로그인",
    "fallbackHint": "팝업이 작동하지 않을 때 사용하는 방법입니다."
  }
} as const
const initialMessages: Partial<Record<Locale, Record<string, string>>> = {
  "ja": {
    "Login dibatalkan. Silakan coba lagi.": "ログインがキャンセルされました。もう一度お試しください。",
    "Sesi login kedaluwarsa. Masuk lagi dari browser ini.": "ログインセッションが期限切れです。このブラウザーから再ログインしてください。",
    "Sesi tidak dapat dipulihkan. Silakan masuk lagi.": "セッションを復元できませんでした。再ログインしてください。"
  },
  "ko": {
    "Login dibatalkan. Silakan coba lagi.": "로그인이 취소되었습니다. 다시 시도하세요.",
    "Sesi login kedaluwarsa. Masuk lagi dari browser ini.": "로그인 세션이 만료되었습니다. 이 브라우저에서 다시 로그인하세요.",
    "Sesi tidak dapat dipulihkan. Silakan masuk lagi.": "세션을 복원할 수 없습니다. 다시 로그인하세요."
  }
}

type Stage = 'loading' | 'ready' | 'waiting' | 'exchanging' | 'unavailable' | 'redirecting'
type Problem = 'missing' | 'unavailable' | 'timeout' | 'invalid' | 'failed' | 'redirectFailed' | 'cancelled'
type Attempt = {
  raw: string
  hashed: string
  state: string
  phase: 'ready' | 'waiting' | 'exchanging' | 'consumed'
  timer?: number
  renderTimer?: number
}

export function GoogleLogin({ locale, initialError }: { locale: Locale; initialError: string }) {
  const text = messages[locale]
  const localeRef = useRef(locale)
  localeRef.current = locale
  const host = useRef<HTMLDivElement>(null)
  const api = useRef<GoogleIdentityApi | null>(null)
  const attemptRef = useRef<Attempt | null>(null)
  const generation = useRef(0)
  const operation = useRef<'popup' | 'exchange' | 'redirect' | null>(null)
  const mounted = useRef(false)
  const [stage, setStage] = useState<Stage>(googleWebClientId ? 'loading' : 'unavailable')
  const stageRef = useRef(stage)
  stageRef.current = stage
  const [problem, setProblem] = useState<Problem | undefined>(googleWebClientId ? undefined : 'missing')
  const [showInitialError, setShowInitialError] = useState(!!initialError)

  function changeStage(next: Stage) {
    stageRef.current = next
    setStage(next)
  }

  function disposeAttempt() {
    const previous = attemptRef.current
    if (previous) {
      previous.phase = 'consumed'
      previous.raw = ''
      window.clearTimeout(previous.timer)
      window.clearTimeout(previous.renderTimer)
      attemptRef.current = null
    }
    host.current?.replaceChildren()
  }

  function failAttempt(attempt: Attempt, reason: Problem) {
    if (!mounted.current || attemptRef.current !== attempt) return
    disposeAttempt()
    operation.current = null
    changeStage('unavailable')
    setProblem(reason)
  }

  function begin(attempt: Attempt) {
    if (!mounted.current || attemptRef.current !== attempt || attempt.phase !== 'ready' || operation.current) return
    window.clearTimeout(attempt.renderTimer)
    attempt.phase = 'waiting'
    operation.current = 'popup'
    setShowInitialError(false)
    setProblem(undefined)
    changeStage('waiting')
    // Closing/canceling Google's popup may emit no credential callback. The user
    // can cancel immediately; otherwise expire this attempt, never reuse its nonce.
    attempt.timer = window.setTimeout(() => failAttempt(attempt, 'timeout'), 120_000)
  }

  async function acceptCredential(attempt: Attempt, response: GoogleCredential) {
    if (!mounted.current || attemptRef.current !== attempt || attempt.phase !== 'waiting' ||
      operation.current !== 'popup' || response?.state !== attempt.state) return
    const credential = response.credential
    if (!matchesGoogleCredential(credential, attempt.hashed, googleWebClientId)) {
      failAttempt(attempt, 'invalid')
      return
    }
    const raw = attempt.raw
    attempt.raw = ''
    attempt.phase = 'exchanging'
    operation.current = 'exchange'
    window.clearTimeout(attempt.timer)
    changeStage('exchanging')
    // Consume the nonce before the network call so repeated SDK callbacks cannot
    // create concurrent sessions. Only the Supabase SDK's verified session is used.
    try {
      const current = await supabase.auth.getSession()
      if (!mounted.current || attemptRef.current !== attempt || operation.current !== 'exchange') return
      if (current.error || current.data.session) throw new Error('Login is no longer current')
      // An ID-token sign-in grants no Google Drive scope. Never carry an earlier
      // OAuth attempt's pending approval into this login.
      sessionStorage.removeItem(driveLoginPendingKey)
      sessionStorage.removeItem(driveReturnKey)
      sessionStorage.removeItem(driveConsentKey)
      const { data, error } = await supabase.auth.signInWithIdToken({
        provider: 'google', token: credential, nonce: raw,
      })
      if (error || !data.session) throw new Error('Google login failed')
      // The existing onAuthStateChange listener replaces this login screen.
      // Do not store the Google credential, call another OAuth flow, or mint a session.
    } catch { failAttempt(attempt, 'failed') }
  }

  function renderButton(attempt: Attempt, identity: GoogleIdentityApi) {
    const node = host.current
    if (!node || attemptRef.current !== attempt || attempt.phase !== 'ready') return
    node.replaceChildren()
    identity.renderButton(node, {
      type: 'standard', theme: 'filled_black', size: 'large', text: 'continue_with',
      shape: 'rectangular', logo_alignment: 'left', width: String(Math.min(360, Math.floor(node.clientWidth || 320))),
      locale: localeRef.current, state: attempt.state, click_listener: () => begin(attempt),
    })
    window.clearTimeout(attempt.renderTimer)
    attempt.renderTimer = window.setTimeout(() => {
      if (attemptRef.current === attempt && attempt.phase === 'ready' && !node.childElementCount) {
        failAttempt(attempt, 'unavailable')
      }
    }, 4_000)
  }

  function prepare() {
    if (!mounted.current || operation.current) return
    const currentGeneration = ++generation.current
    disposeAttempt()
    if (!googleWebClientId) {
      changeStage('unavailable')
      setProblem('missing')
      return
    }
    setProblem(undefined)
    changeStage('loading')
    void Promise.all([loadGoogleIdentity(), createGoogleNonce()]).then(([identity, nonce]) => {
      if (!mounted.current || generation.current !== currentGeneration || operation.current || !host.current) return
      const attempt: Attempt = { ...nonce, phase: 'ready' }
      attemptRef.current = attempt
      api.current = identity
      // GIS recommends one initialization per sign-in button configuration.
      // Only initialize a fresh configuration for a new, previously unused nonce.
      identity.initialize({
        client_id: googleWebClientId,
        callback: response => void acceptCredential(attempt, response),
        nonce: attempt.hashed, ux_mode: 'popup', auto_select: false,
        use_fedcm_for_button: true, button_auto_select: false,
      })
      renderButton(attempt, identity)
      changeStage('ready')
    }).catch(() => {
      if (!mounted.current || generation.current !== currentGeneration || operation.current) return
      disposeAttempt()
      setProblem('unavailable')
      changeStage('unavailable')
    })
  }

  useEffect(() => {
    mounted.current = true
    prepare()
    return () => {
      mounted.current = false
      generation.current++
      disposeAttempt()
    }
  }, [])

  useEffect(() => {
    // Localize the official rendered button without reinitializing a nonce or
    // interrupting a Google popup/credential exchange already in progress.
    const attempt = attemptRef.current
    if (attempt?.phase === 'ready' && api.current) {
      try { renderButton(attempt, api.current) } catch { failAttempt(attempt, 'unavailable') }
    }
  }, [locale])

  function cancelPopup() {
    const attempt = attemptRef.current
    if (operation.current !== 'popup' || !attempt) return
    // Google may not notify us if its own window is closed. Invalidating this
    // explicit attempt enables the optional fallback and a fresh-nonce retry.
    failAttempt(attempt, 'cancelled')
  }

  function retryPopup() {
    if (operation.current) return
    setShowInitialError(false)
    prepare()
  }

  async function redirectLogin() {
    if (!mounted.current || operation.current || stageRef.current !== 'unavailable') return
    operation.current = 'redirect'
    generation.current++
    disposeAttempt()
    setProblem(undefined)
    setShowInitialError(false)
    changeStage('redirecting')
    try {
      sessionStorage.setItem(driveLoginPendingKey, '1')
      const { error } = await supabase.auth.signInWithOAuth({
        provider: 'google',
        options: {
          redirectTo: appUrl,
          scopes: 'https://www.googleapis.com/auth/drive.file',
          queryParams: { prompt: 'select_account' },
        },
      })
      if (error) throw error
    } catch {
      sessionStorage.removeItem(driveLoginPendingKey)
      if (!mounted.current) return
      operation.current = null
      setProblem('redirectFailed')
      changeStage('unavailable')
    }
  }

  const busy = stage === 'waiting' || stage === 'exchanging' || stage === 'redirecting'
  const storedError = initialMessages[locale]?.[initialError] ?? translate(locale, initialError)
  return <div className="login-auth-actions" data-gis-stage={stage}>
    <div className="login-gis-button" data-google-button ref={host} inert={busy} aria-busy={stage === 'loading' || busy} />
    {stage === 'loading' && <p className="login-auth-status" role="status">{text.loading}</p>}
    {stage === 'waiting' && <>
      <p className="login-auth-status" role="status">{text.waiting}</p>
      <button type="button" className="login-popup-cancel" onClick={cancelPopup}>{text.cancel}</button>
    </>}
    {stage === 'exchanging' && <p className="login-auth-status" role="status">{text.checking}</p>}
    {stage === 'redirecting' && <p className="login-auth-status" role="status">{text.redirecting}</p>}
    {problem && <p className="login-auth-error" role="alert">{text[problem]}</p>}
    {!problem && showInitialError && initialError && <p className="login-auth-error" role="alert">{storedError}</p>}
    {stage === 'unavailable' && googleWebClientId &&
      <button type="button" className="login-popup-retry" onClick={retryPopup}>{text.retry}</button>}
    {stage === 'unavailable' && <>
      <button className="login-redirect" type="button" onClick={() => void redirectLogin()}>
        {text.fallback}
      </button>
      <p className="login-auth-hint">{text.fallbackHint}</p>
    </>}
  </div>
}
