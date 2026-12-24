import { useLanguage } from './Language'
import { useState } from 'react'
import { useCompanyLogo, type useDriveLogos } from './companyLogos'

export type DriveIndex = ReturnType<typeof useDriveLogos>['index']

export function initials(value: string) {
  return value.trim().split(/\s+/).slice(0, 2).map(part => part[0]).join('').toUpperCase()
}

export function Photo({ src, onFailure }: { src: string | undefined; onFailure?: () => void }) {
  const [failed, setFailed] = useState(false)
  return src && !failed ? <img src={src} alt="" referrerPolicy="no-referrer" onError={() => {
    setFailed(true)
    onFailure?.()
  }} /> : null
}

export function CompanyAvatar({ owner, name, index, token, showStatus = false }: {
  owner: string
  name: string
  index: DriveIndex
  token: string | null
  showStatus?: boolean
}) {
  const { label: l10n } = useLanguage()
  const { image, state } = useCompanyLogo(owner, name, index, token)
  const [brokenImage, setBrokenImage] = useState<string>()
  const status = image && brokenImage === image ? 'unavailable' : state
  const labels = {
    loading: 'Mencari logo…',
    ready: index ? 'Logo tersedia.' : 'Logo tersedia di cache.',
    missing: 'Drive tidak menemukan logo yang cocok untuk perusahaan ini.',
    unavailable: token ? 'Logo belum bisa dibaca dari Drive.' : 'Sambungkan Drive untuk mencari logo.',
  }
  return <>
    <span className="monogram" aria-hidden="true">
      {initials(name)}<Photo key={image} src={image} onFailure={showStatus ? () => setBrokenImage(image) : undefined} />
    </span>
    {showStatus && <small role="status">{l10n(labels[status])}</small>}
  </>
}
