import { createClient } from '@supabase/supabase-js'

export const supabase = createClient(
  import.meta.env.VITE_SUPABASE_URL,
  import.meta.env.VITE_SUPABASE_ANON_KEY,
  {
    auth: {
      flowType: 'pkce',
      detectSessionInUrl: false,
      storageKey: 'appliq-web-session',
    },
  },
)

// GitHub Pages serves the app below the repository path.
export const appUrl = new URL(location.pathname.endsWith('/app') ? './app/' : './', location.href).href
export const driveConsentKey = 'appliq-drive-account'
export const driveLoginPendingKey = 'appliq-drive-login-pending'
export const driveApprovedKey = 'appliq-drive-approved-account'
export const driveAutoAttemptKey = 'appliq-drive-auto-attempt'
export const driveReturnKey = 'appliq-drive-return'

export async function restoreSession() {
  const url = new URL(location.href)
  const code = url.searchParams.get('code')
  const denied = url.searchParams.has('error') || new URLSearchParams(url.hash.slice(1)).has('error')
  if (code || denied) history.replaceState(null, '', appUrl)
  if (denied) {
    sessionStorage.removeItem(driveLoginPendingKey)
    sessionStorage.removeItem(driveReturnKey)
    const { data } = await supabase.auth.getSession()
    if (data.session) {
      sessionStorage.removeItem(driveConsentKey)
      return data.session
    }
    throw new Error('Login dibatalkan. Silakan coba lagi.')
  }
  if (code) {
    const { data, error } = await supabase.auth.exchangeCodeForSession(code)
    if (error) throw new Error('Sesi login kedaluwarsa. Masuk lagi dari browser ini.')
    const returnToDrive = sessionStorage.getItem(driveReturnKey) === '1'
    if (data.session?.provider_token && sessionStorage.getItem(driveLoginPendingKey) === '1') {
      sessionStorage.setItem(driveConsentKey, data.session.user.id)
    }
    if (data.session?.provider_token && data.session.user.id === sessionStorage.getItem(driveConsentKey)) {
      localStorage.setItem(driveApprovedKey, data.session.user.id)
      localStorage.removeItem(driveAutoAttemptKey)
    }
    sessionStorage.removeItem(driveLoginPendingKey)
    sessionStorage.removeItem(driveReturnKey)
    if (returnToDrive && data.session?.provider_token &&
        data.session.user.id === sessionStorage.getItem(driveConsentKey)) {
      history.replaceState(null, '', appUrl + '#drive')
    }
    return data.session
  }
  const { data, error } = await supabase.auth.getSession()
  if (error) throw error
  return data.session
}
