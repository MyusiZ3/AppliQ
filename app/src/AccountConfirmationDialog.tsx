import { useEffect, useId, useRef, useState, type FormEvent, type MouseEvent } from 'react'
import { LogOut, Trash2 } from 'lucide-react'
import { useLanguage } from './Language'

type Confirmation = { phrase: string; agreed: boolean }
export type AccountConfirmationDialogProps = {
  kind: 'delete' | 'logout'
  open: boolean
  busy: boolean
  error?: string
  onCancel: () => void
  onConfirm: (confirmation: Confirmation) => void
}

const messages = {
  id: {
    deleteTitle: 'Hapus akun permanen?',
    deleteDescription: 'Akun dan seluruh data AppliQ akan dihapus secara permanen. Tindakan ini tidak dapat dibatalkan.',
    phraseBefore: 'Ketik ', phraseAfter: ' untuk melanjutkan.',
    agree: 'Saya memahami dan menyetujui penghapusan permanen akun beserta datanya.',
    deleteAction: 'Hapus akun', deleting: 'Menghapus akun…',
    logoutTitle: 'Keluar dari AppliQ?', logoutDescription: 'Anda akan keluar dari AppliQ di browser ini. Anda dapat masuk kembali kapan saja.',
    logoutAction: 'Keluar', loggingOut: 'Keluar…', cancel: 'Batal',
  },
  en: {
    deleteTitle: 'Permanently delete your account?',
    deleteDescription: 'Your account and all AppliQ data will be permanently deleted. This action cannot be undone.',
    phraseBefore: 'Type ', phraseAfter: ' to continue.',
    agree: 'I understand and agree to permanently delete my account and its data.',
    deleteAction: 'Delete account', deleting: 'Deleting account…',
    logoutTitle: 'Sign out of AppliQ?', logoutDescription: 'You will sign out of AppliQ in this browser. You can sign in again anytime.',
    logoutAction: 'Sign out', loggingOut: 'Signing out…', cancel: 'Cancel',
  },
  ja: {
    deleteTitle: '\u30a2\u30ab\u30a6\u30f3\u30c8\u3092\u5b8c\u5168\u306b\u524a\u9664\u3057\u307e\u3059\u304b\uff1f',
    deleteDescription: '\u30a2\u30ab\u30a6\u30f3\u30c8\u3068 AppliQ \u306e\u3059\u3079\u3066\u306e\u30c7\u30fc\u30bf\u304c\u5b8c\u5168\u306b\u524a\u9664\u3055\u308c\u307e\u3059\u3002\u3053\u306e\u64cd\u4f5c\u306f\u53d6\u308a\u6d88\u305b\u307e\u305b\u3093\u3002',
    phraseBefore: '\u7d9a\u884c\u3059\u308b\u306b\u306f ', phraseAfter: ' \u3068\u5165\u529b\u3057\u3066\u304f\u3060\u3055\u3044\u3002',
    agree: '\u30a2\u30ab\u30a6\u30f3\u30c8\u3068\u30c7\u30fc\u30bf\u306e\u5b8c\u5168\u524a\u9664\u3092\u7406\u89e3\u3057\u3001\u540c\u610f\u3057\u307e\u3059\u3002',
    deleteAction: '\u30a2\u30ab\u30a6\u30f3\u30c8\u3092\u524a\u9664', deleting: '\u524a\u9664\u4e2d\u2026',
    logoutTitle: 'AppliQ \u304b\u3089\u30ed\u30b0\u30a2\u30a6\u30c8\u3057\u307e\u3059\u304b\uff1f', logoutDescription: '\u3053\u306e\u30d6\u30e9\u30a6\u30b6\u30fc\u3067 AppliQ \u304b\u3089\u30ed\u30b0\u30a2\u30a6\u30c8\u3057\u307e\u3059\u3002\u3044\u3064\u3067\u3082\u518d\u30ed\u30b0\u30a4\u30f3\u3067\u304d\u307e\u3059\u3002',
    logoutAction: '\u30ed\u30b0\u30a2\u30a6\u30c8', loggingOut: '\u30ed\u30b0\u30a2\u30a6\u30c8\u4e2d\u2026', cancel: '\u30ad\u30e3\u30f3\u30bb\u30eb',
  },
  ko: {
    deleteTitle: '\uacc4\uc815\uc744 \uc601\uad6c\uc801\uc73c\ub85c \uc0ad\uc81c\ud558\uc2dc\uaca0\uc2b5\ub2c8\uae4c?',
    deleteDescription: '\uacc4\uc815\uacfc AppliQ\uc758 \ubaa8\ub4e0 \ub370\uc774\ud130\uac00 \uc601\uad6c\uc801\uc73c\ub85c \uc0ad\uc81c\ub429\ub2c8\ub2e4. \uc774 \uc791\uc5c5\uc740 \ucde8\uc18c\ud560 \uc218 \uc5c6\uc2b5\ub2c8\ub2e4.',
    phraseBefore: '\uacc4\uc18d\ud558\ub824\uba74 ', phraseAfter: '\uc744 \uc785\ub825\ud558\uc138\uc694.',
    agree: '\uacc4\uc815\uacfc \ub370\uc774\ud130\uc758 \uc601\uad6c \uc0ad\uc81c\ub97c \uc774\ud574\ud588\uc73c\uba70 \ub3d9\uc758\ud569\ub2c8\ub2e4.',
    deleteAction: '\uacc4\uc815 \uc0ad\uc81c', deleting: '\uc0ad\uc81c \uc911\u2026',
    logoutTitle: 'AppliQ\uc5d0\uc11c \ub85c\uadf8\uc544\uc6c3\ud558\uc2dc\uaca0\uc2b5\ub2c8\uae4c?', logoutDescription: '\uc774 \ube0c\ub77c\uc6b0\uc800\uc5d0\uc11c AppliQ \ub85c\uadf8\uc544\uc6c3\ub429\ub2c8\ub2e4. \uc5b8\uc81c\ub4e0 \ub2e4\uc2dc \ub85c\uadf8\uc778\ud560 \uc218 \uc788\uc2b5\ub2c8\ub2e4.',
    logoutAction: '\ub85c\uadf8\uc544\uc6c3', loggingOut: '\ub85c\uadf8\uc544\uc6c3 \uc911\u2026', cancel: '\ucde8\uc18c',
  },
} as const

export function AccountConfirmationDialog({ kind, open, busy, error, onCancel, onConfirm }: AccountConfirmationDialogProps) {
  const { locale } = useLanguage()
  const text = messages[locale]
  const uid = useId()
  const dialog = useRef<HTMLDialogElement>(null)
  const cancel = useRef<HTMLButtonElement>(null)
  const confirm = useRef<HTMLButtonElement>(null)
  const heading = useRef<HTMLHeadingElement>(null)
  const trigger = useRef<HTMLElement | null>(null)
  const outsidePointer = useRef(false)
  const [phrase, setPhrase] = useState('')
  const [agreed, setAgreed] = useState(false)
  const deleting = kind === 'delete'
  const valid = !deleting || (phrase === 'Confirm' && agreed)

  // Native modal establishes the browser focus trap and inert background. Always
  // focus the safe action, never the destructive confirmation button.
  useEffect(() => {
    const node = dialog.current
    if (!node) return
    setPhrase('')
    setAgreed(false)
    outsidePointer.current = false
    if (open) {
      if (!node.open) {
        trigger.current = document.activeElement instanceof HTMLElement ? document.activeElement : null
        node.showModal()
      }
      cancel.current?.focus({ preventScroll: true })
    } else if (node.open) {
      node.close()
      if (trigger.current?.isConnected) trigger.current.focus({ preventScroll: true })
      trigger.current = null
    }
  }, [open, kind])

  // Close a native top-layer modal if a successful action unmounts its owner.
  useEffect(() => {
    const node = dialog.current
    return () => { if (node?.open) node.close() }
  }, [])

  useEffect(() => {
    if (open && busy) heading.current?.focus({ preventScroll: true })
  }, [open, busy])

  // A failed destructive attempt must be consciously confirmed again.
  useEffect(() => {
    if (!open || !error || busy) return
    setPhrase('')
    setAgreed(false)
    cancel.current?.focus({ preventScroll: true })
  }, [open, error, busy])

  function cancelDialog() {
    if (busy) return
    setPhrase('')
    setAgreed(false)
    onCancel()
  }

  function outside(event: { target: EventTarget; clientX: number; clientY: number }) {
    const node = dialog.current
    if (!node || event.target !== node) return false
    const rect = node.getBoundingClientRect()
    return event.clientX < rect.left || event.clientX > rect.right || event.clientY < rect.top || event.clientY > rect.bottom
  }

  function backdropClick(event: MouseEvent<HTMLDialogElement>) {
    if (outsidePointer.current && outside(event)) cancelDialog()
    outsidePointer.current = false
  }

  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (!open || busy || !valid || (event.nativeEvent as SubmitEvent).submitter !== confirm.current) return
    onConfirm({ phrase, agreed })
  }

  const title = deleting ? text.deleteTitle : text.logoutTitle
  const description = deleting ? text.deleteDescription : text.logoutDescription
  const action = deleting ? (busy ? text.deleting : text.deleteAction) : (busy ? text.loggingOut : text.logoutAction)
  const Icon = deleting ? Trash2 : LogOut

  return <dialog className="account-confirmation" data-kind={kind} ref={dialog}
    aria-labelledby={uid + '-title'} aria-describedby={uid + '-description'} aria-modal="true"
    onCancel={event => { event.preventDefault(); cancelDialog() }}
    onPointerDown={event => { outsidePointer.current = outside(event) }}
    onClick={backdropClick}>
    <form onSubmit={submit} autoComplete="off" aria-busy={busy} onKeyDown={event => {
      // Typing or checking must not implicitly submit a destructive action. The
      // confirm button itself remains natively keyboard-activatable.
      if (event.key === 'Enter' && event.target instanceof HTMLInputElement) event.preventDefault()
    }}>
      <header className="account-confirm-header">
        <div className="account-confirm-icon"><Icon aria-hidden="true" /></div>
        <div className="account-confirm-intro">
          <h2 id={uid + '-title'} ref={heading} tabIndex={-1}>{title}</h2>
          <p id={uid + '-description'}>{description}</p>
        </div>
      </header>
      {deleting && <div className="account-confirm-fields">
        <label className="account-confirm-phrase">
          <span>{text.phraseBefore}<strong lang="en">Confirm</strong>{text.phraseAfter}</span>
          <input name="confirmation" type="text" required pattern="Confirm" value={phrase}
            onChange={event => setPhrase(event.target.value)} autoComplete="off" autoCorrect="off"
            autoCapitalize="none" spellCheck={false} disabled={busy} />
        </label>
        <label className="account-confirm-agreement">
          <input name="agree" type="checkbox" checked={agreed} required disabled={busy}
            onChange={event => setAgreed(event.target.checked)} />
          <span>{text.agree}</span>
        </label>
      </div>}
      {error && <p className="account-confirm-error" role="alert">{error}</p>}
      <footer className="account-confirm-actions">
        <button type="button" className="secondary account-confirm-cancel" ref={cancel} disabled={busy} onClick={cancelDialog}>{text.cancel}</button>
        <button type="submit" className="account-confirm-action" ref={confirm} disabled={busy || !valid}>{action}</button>
      </footer>
    </form>
    <span className="account-confirm-live" role="status">{busy ? action : ''}</span>
  </dialog>
}
