import { useRef, useState } from 'react'
import { ChevronRight, Copy } from 'lucide-react'
import type { Application } from './applications'
import { hrTemplates } from './hrTemplates'

type TemplateLanguage = keyof typeof hrTemplates
const labels = {
  id: {
    application: 'Lamaran', general: 'Templat umum', category: 'Kategori', language: 'Bahasa templat',
    all: 'Semua', directory: 'Daftar templat', select: 'Pilih templat', subject: 'Subjek', message: 'Isi pesan',
    copy: 'Salin templat', copied: 'Disalin.', failed: 'Gagal menyalin.', empty: 'Templat tidak tersedia.',
    review: 'Sesuaikan bagian dalam tanda kurung siku sebelum mengirim.',
    categories: { 'Follow-up': 'Tindak lanjut', Interview: 'Wawancara', Offering: 'Penawaran' },
  },
  en: {
    application: 'Application', general: 'General template', category: 'Category', language: 'Template language',
    all: 'All', directory: 'Templates', select: 'Choose a template', subject: 'Subject', message: 'Message',
    copy: 'Copy template', copied: 'Copied.', failed: 'Copy failed.', empty: 'No templates available.',
    review: 'Customize the bracketed fields before sending.',
    categories: { 'Follow-up': 'Follow-up', Interview: 'Interview', Offering: 'Offering' },
  },
  ja: {
    application: '\u5fdc\u52df', general: '\u6c4e\u7528\u30c6\u30f3\u30d7\u30ec\u30fc\u30c8', category: '\u30ab\u30c6\u30b4\u30ea', language: '\u30c6\u30f3\u30d7\u30ec\u30fc\u30c8\u306e\u8a00\u8a9e',
    all: '\u3059\u3079\u3066', directory: '\u30c6\u30f3\u30d7\u30ec\u30fc\u30c8\u4e00\u89a7', select: '\u30c6\u30f3\u30d7\u30ec\u30fc\u30c8\u3092\u9078\u629e', subject: '\u4ef6\u540d', message: '\u672c\u6587',
    copy: '\u30b3\u30d4\u30fc', copied: '\u30b3\u30d4\u30fc\u3057\u307e\u3057\u305f\u3002', failed: '\u30b3\u30d4\u30fc\u306b\u5931\u6557\u3057\u307e\u3057\u305f\u3002', empty: '\u30c6\u30f3\u30d7\u30ec\u30fc\u30c8\u304c\u3042\u308a\u307e\u305b\u3093\u3002',
    review: '\u9001\u4fe1\u524d\u306b\u62ec\u5f27\u5185\u306e\u9805\u76ee\u3092\u4fee\u6b63\u3057\u3066\u304f\u3060\u3055\u3044\u3002',
    categories: { 'Follow-up': '\u30d5\u30a9\u30ed\u30fc\u30a2\u30c3\u30d7', Interview: '\u9762\u63a5', Offering: '\u5185\u5b9a' },
  },
  ko: {
    application: '\uc9c0\uc6d0 \ub0b4\uc5ed', general: '\uc77c\ubc18 \ud15c\ud50c\ub9bf', category: '\uce74\ud14c\uace0\ub9ac', language: '\ud15c\ud50c\ub9bf \uc5b8\uc5b4',
    all: '\uc804\uccb4', directory: '\ud15c\ud50c\ub9bf \ubaa9\ub85d', select: '\ud15c\ud50c\ub9bf \uc120\ud0dd', subject: '\uc81c\ubaa9', message: '\uba54\uc2dc\uc9c0',
    copy: '\ubcf5\uc0ac', copied: '\ubcf5\uc0ac\ud588\uc2b5\ub2c8\ub2e4.', failed: '\ubcf5\uc0ac\ud558\uc9c0 \ubabb\ud588\uc2b5\ub2c8\ub2e4.', empty: '\ud15c\ud50c\ub9bf\uc774 \uc5c6\uc2b5\ub2c8\ub2e4.',
    review: '\ubcf4\ub0b4\uae30 \uc804 \ub300\uad04\ud638 \uc548\uc758 \ud56d\ubaa9\uc744 \uc218\uc815\ud558\uc138\uc694.',
    categories: { 'Follow-up': '\ud6c4\uc18d \ubb38\uc758', Interview: '\uba74\uc811', Offering: '\ucc44\uc6a9 \uc81c\uc548' },
  },
}

export function Templates({ rows, selected, language }: { rows: Application[]; selected?: string; language: TemplateLanguage }) {
  const [application, setApplication] = useState(selected ?? '')
  const [category, setCategory] = useState('')
  const [templateLanguage, setTemplateLanguage] = useState<TemplateLanguage>(language)
  // The Flutter-parity dataset has the same template order in every language.
  const [templateIndex, setTemplateIndex] = useState(0)
  const [feedback, setFeedback] = useState<{ context: string; result: 'copied' | 'failed' } | null>(null)
  const copyRequest = useRef(0)
  const text = labels[language]
  const entries = hrTemplates[templateLanguage].map((item, index) => ({ ...item, index }))
  const row = rows.find(item => item.id === application)
  const placeholders = {
    id: ['[Nama Perusahaan]', '[Posisi yang Dilamar]'],
    en: ['[Company Name]', '[Applied Position]'],
    ja: ['[企業名]', '[応募職種]'],
    ko: ['[회사명]', '[지원 포지션]'],
  }[templateLanguage]
  const fill = (value: string) => value.replace(/\$(company|position)/g, (_, token) => token === 'company'
    ? row?.company_name || placeholders[0] : row?.position_title || placeholders[1])
  const categories = [...new Set(entries.map(item => item.category))]
  const visible = entries.filter(item => !category || item.category === category)
  const active = visible.find(item => item.index === templateIndex) ?? visible[0]
  const subject = active ? fill(active.subject) : ''
  const body = active ? fill(active.body) : ''
  const context = JSON.stringify([templateLanguage, active?.index, row?.id, subject, body])
  const categoryName = (value: string) => (text.categories as Record<string, string>)[value] ?? value

  function clearFeedback() {
    ++copyRequest.current
    setFeedback(null)
  }

  function chooseCategory(value: string) {
    setCategory(value)
    const matches = entries.filter(item => !value || item.category === value)
    if (!matches.some(item => item.index === templateIndex)) setTemplateIndex(matches[0]?.index ?? 0)
    clearFeedback()
  }

  function chooseTemplate(index: number) {
    setTemplateIndex(index)
    clearFeedback()
  }

  function chooseLanguage(next: TemplateLanguage) {
    setTemplateLanguage(next)
    const nextEntries = hrTemplates[next]
    const nextCategory = nextEntries.some(item => item.category === category) ? category : ''
    setCategory(nextCategory)
    if (!nextEntries[templateIndex] || (nextCategory && nextEntries[templateIndex].category !== nextCategory)) {
      setTemplateIndex(Math.max(0, nextEntries.findIndex(item => !nextCategory || item.category === nextCategory)))
    }
    clearFeedback()
  }

  async function copyTemplate() {
    if (!active) return
    const request = ++copyRequest.current
    setFeedback(null)
    let result: 'copied' | 'failed'
    try {
      await navigator.clipboard.writeText(subject + '\n\n' + body)
      result = 'copied'
    } catch { result = 'failed' }
    if (request === copyRequest.current) setFeedback({ context, result })
  }

  return <section className="template-library" aria-label={text.directory}>
    <div className="feature-panel template-toolbar">
      <div className="fields template-filters">
        <label>{text.application}
          <select value={row?.id ?? ''} onChange={event => { setApplication(event.target.value); clearFeedback() }}>
            <option value="">{text.general}</option>
            {rows.map(item => <option key={item.id} value={item.id}>{item.company_name} {'\u2022'} {item.position_title}</option>)}
          </select>
        </label>
        <label>{text.language}
          <select value={templateLanguage} onChange={event => chooseLanguage(event.target.value as TemplateLanguage)}>
            <option value="id">Indonesia</option><option value="en">English</option>
            <option value="ja">{'\u65e5\u672c\u8a9e'}</option><option value="ko">{'\ud55c\uad6d\uc5b4'}</option>
          </select>
        </label>
      </div>
      <div className="filters template-categories" role="group" aria-label={text.category}>
        <button type="button" aria-pressed={!category} onClick={() => chooseCategory('')}>
          {text.all}<span>{entries.length}</span>
        </button>
        {categories.map(value => <button type="button" key={value} aria-pressed={category === value} onClick={() => chooseCategory(value)}>
          {categoryName(value)}<span>{entries.filter(item => item.category === value).length}</span>
        </button>)}
      </div>
    </div>

    {active ? <div className="template-composition">
      <section className="feature-panel template-directory" aria-labelledby="template-directory-heading">
        <header className="template-directory-header">
          <h2 id="template-directory-heading">{text.directory}</h2><span>{visible.length}</span>
        </header>
        <div className="template-list">
          {categories.filter(value => visible.some(item => item.category === value)).map(value => <div key={value} className="template-group">
            <h3>{categoryName(value)}</h3>
            <ul>
              {visible.filter(item => item.category === value).map(item => <li key={item.index}>
                <button type="button" className="template-item" aria-pressed={active.index === item.index}
                  onClick={() => chooseTemplate(item.index)}>
                  <span lang={templateLanguage}>{item.title}</span><ChevronRight aria-hidden="true" />
                </button>
              </li>)}
            </ul>
          </div>)}
        </div>
        <label className="fields template-picker">
          <span>{text.select}</span>
          <select value={active.index} onChange={event => chooseTemplate(Number(event.target.value))}>
            {categories.filter(value => visible.some(item => item.category === value)).map(value => <optgroup key={value} label={categoryName(value)}>
              {visible.filter(item => item.category === value).map(item => <option key={item.index} value={item.index} lang={templateLanguage}>{item.title}</option>)}
            </optgroup>)}
          </select>
        </label>
      </section>
      <section className="feature-panel template-detail" aria-labelledby="template-detail-heading">
        <header className="template-detail-header">
          <div className="template-detail-heading">
            <span className="template-category">{categoryName(active.category)}</span>
            <h2 id="template-detail-heading" lang={templateLanguage}>{active.title}</h2>
          </div>
          <div className="template-copy-actions">
            <button type="button" className="primary template-copy" onClick={() => void copyTemplate()}>
              <Copy aria-hidden="true" />{text.copy}
            </button>
            <span role="status" className="copy-status">{feedback?.context === context ? text[feedback.result] : ''}</span>
          </div>
        </header>
        <div className="template-message">
          <div className="template-subject">
            <h3>{text.subject}</h3>
            <p lang={templateLanguage}>{subject}</p>
          </div>
          <div className="template-content">
            <h3>{text.message}</h3>
            <p className="template-body" lang={templateLanguage}>{body}</p>
          </div>
        </div>
        <footer className="template-detail-footer">
          <small>{text.review}</small>
        </footer>
      </section>
    </div> : <div className="feature-panel feature-empty" role="status">{text.empty}</div>}
  </section>
}
