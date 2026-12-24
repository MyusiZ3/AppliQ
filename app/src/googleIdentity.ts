// Google Identity Services returns an ID token for authentication only.
// Drive permissions are handled by the existing explicit OAuth consent flow.
export const googleWebClientId = typeof import.meta.env.VITE_GOOGLE_WEB_CLIENT_ID === 'string' &&
  /^[0-9]+-[A-Za-z0-9_-]+\.apps\.googleusercontent\.com$/.test(import.meta.env.VITE_GOOGLE_WEB_CLIENT_ID)
  ? import.meta.env.VITE_GOOGLE_WEB_CLIENT_ID : ''

export type GoogleCredential = { credential?: string; state?: string }
export type GoogleIdentityApi = {
  initialize(config: {
    client_id: string
    callback: (response: GoogleCredential) => void
    nonce: string
    ux_mode: 'popup'
    auto_select: false
    button_auto_select: false
    use_fedcm_for_button: boolean
  }): void
  renderButton(element: HTMLElement, config: {
    type: 'standard'
    theme: 'filled_black'
    size: 'large'
    text: 'continue_with'
    shape: 'rectangular'
    logo_alignment: 'left'
    width: string
    locale: string
    state: string
    click_listener: () => void
  }): void
}

function currentIdentity(): GoogleIdentityApi | undefined {
  const id = (window as Window & { google?: { accounts?: { id?: GoogleIdentityApi } } }).google?.accounts?.id
  return typeof id?.initialize === 'function' && typeof id.renderButton === 'function' ? id : undefined
}

let loading: Promise<GoogleIdentityApi> | undefined

export function loadGoogleIdentity(): Promise<GoogleIdentityApi> {
  const existing = currentIdentity()
  if (existing) return Promise.resolve(existing)
  if (loading) return loading
  const task = new Promise<GoogleIdentityApi>((resolve, reject) => {
    const script = document.createElement('script')
    script.src = 'https://accounts.google.com/gsi/client'
    script.async = true
    const loopback = ['localhost', '127.0.0.1', '[::1]'].includes(location.hostname)
    script.referrerPolicy = loopback && location.protocol === 'http:'
      ? 'no-referrer-when-downgrade' : 'strict-origin-when-cross-origin'
    let settled = false
    const timer = window.setTimeout(() => finish(), 10_000)
    function finish(api?: GoogleIdentityApi) {
      if (settled) return
      settled = true
      window.clearTimeout(timer)
      script.onload = null
      script.onerror = null
      if (api) resolve(api)
      else { script.remove(); reject(new Error('Google Identity Services unavailable')) }
    }
    script.onload = () => finish(currentIdentity())
    script.onerror = () => finish()
    try { document.head.append(script) } catch { finish() }
  })
  loading = task
  void task.catch(() => { if (loading === task) loading = undefined })
  return task
}

function hex(bytes: Uint8Array) {
  return Array.from(bytes, value => value.toString(16).padStart(2, '0')).join('')
}

export async function createGoogleNonce() {
  const raw = hex(crypto.getRandomValues(new Uint8Array(32)))
  const hashed = hex(new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(raw))))
  return { raw, hashed, state: hex(crypto.getRandomValues(new Uint8Array(16))) }
}

// Reject callbacks from a stale or incorrect Google button locally. These decoded
// claims are NOT trusted for identity: Supabase verifies the JWT signature, audience,
// expiry, and raw nonce on its server. No token or decoded account data is stored.
export function matchesGoogleCredential(credential: unknown, nonceHash: string, clientId: string): credential is string {
  if (typeof credential !== 'string' || credential.length > 32_768) return false
  try {
    const segments = credential.split('.')
    if (segments.length !== 3 || !segments.every(Boolean)) return false
    const payload = segments[1].replace(/-/g, '+').replace(/_/g, '/')
    const bytes = Uint8Array.from(atob(payload.padEnd(Math.ceil(payload.length / 4) * 4, '=')), char => char.charCodeAt(0))
    const claims: unknown = JSON.parse(new TextDecoder().decode(bytes))
    if (!claims || typeof claims !== 'object') return false
    const { nonce, aud, iss } = claims as Record<string, unknown>
    return nonce === nonceHash && (aud === clientId || (Array.isArray(aud) && aud.includes(clientId))) &&
      (iss === 'https://accounts.google.com' || iss === 'accounts.google.com')
  } catch { return false }
}
