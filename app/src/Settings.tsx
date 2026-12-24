import { useEffect, useRef, useState, type FormEvent } from 'react'
import { Bell, ChevronDown, ChevronRight, FileText, Globe2, ShieldCheck, Trash2 } from 'lucide-react'
import type { User } from '@supabase/supabase-js'
import { readBrowserLocale, translate, type Locale } from './Language'
import { driveApprovedKey, driveAutoAttemptKey, driveConsentKey, supabase } from './client'
import { AccountConfirmationDialog } from './AccountConfirmationDialog'
import { EditConflict, conflictMessage, unchangedMessage, normalizedText, versionedPatch, type ServerRow } from './editPatch'

export type Preferences = { theme: 'light' | 'dark' | 'mono'; language: Locale; notifications: boolean }
export const preferenceKey = (owner: string) => 'appliq-preferences:' + owner

export function readPreferences(owner: string): Preferences {
  try {
    const saved = JSON.parse(localStorage.getItem(preferenceKey(owner)) ?? '{}')
    return {
      theme: saved.theme === 'dark' || saved.theme === 'mono' ? saved.theme : 'light',
      language: saved.language === 'id' || saved.language === 'en' || saved.language === 'ja' || saved.language === 'ko'
        ? saved.language : readBrowserLocale(),
      notifications: saved.notifications === true,
    }
  } catch {
    return { theme: 'light', language: readBrowserLocale(), notifications: false }
  }
}

const fields = [
  ['full_name', 'Nama lengkap', 'Full name'], ['username', 'Nama pengguna', 'Username'],
  ['phone_number', 'Telepon', 'Phone'], ['target_role', 'Posisi yang dituju', 'Target role'],
] as const
type ProfileField = typeof fields[number][0]
const profileColumns = ['id', ...fields.map(([key]) => key), 'updated_at'].join(',')
type Profile = Partial<Record<ProfileField, string | null>>

function hasProfileField(profile: Profile, key: ProfileField) {
  return Object.hasOwn(profile, key)
}

// Match the Flutter profile model, while supporting older schemas where optional
// fields are absent. A returned null means a supported empty field, not an absent one.
function decodeProfile(value: unknown): Profile {
  if (!value || typeof value !== 'object' || Array.isArray(value)) throw new Error('Invalid profile response')
  const row = value as Record<string, unknown>
  const profile: Profile = {}
  for (const [key] of fields) {
    if (Object.hasOwn(row, key) && (typeof row[key] === 'string' || row[key] === null)) {
      profile[key] = row[key] as string | null
    }
  }
  return profile
}

function profileErrorCode(error: unknown) {
  return error && typeof error === 'object' && 'code' in error ? String(error.code) : ''
}
function isMissingColumn(error: unknown) {
  return ['42703', 'PGRST204'].includes(profileErrorCode(error))
}
const profileMessages = {
  loadFailed: ['Profil gagal dimuat.', 'Could not load profile.'],
  saveFailed: ['Profil gagal disimpan.', 'Could not save profile.'],
  saved: ['Profil tersimpan.', 'Profile saved.'],
  nameRequired: ['Nama lengkap wajib diisi.', 'Full name is required.'],
  unchanged: [unchangedMessage, 'No changes to save.'],
} as const
const profileProblems = {
  conflict: [conflictMessage, 'Data changed on another device or is no longer available. Reload the latest version before saving again.'],
  missing: ['Profil belum tersedia atau tidak dapat diakses oleh akun ini. Muat ulang atau masuk kembali.', 'The profile is missing or not visible to this account. Reload or sign in again.'],
  auth: ['Sesi akun tidak valid. Masuk kembali lalu coba lagi.', 'Your session is invalid or expired. Sign in again, then retry.'],
  denied: ['Akses ke profil ditolak oleh server. Periksa izin akun.', 'The server denied profile access. Check account permissions.'],
  connection: ['Koneksi ke server gagal. Periksa koneksi lalu coba lagi.', 'Could not connect to the server. Check your connection and retry.'],
  service: ['Layanan profil sedang tidak tersedia. Coba lagi nanti.', 'The profile service is unavailable. Try again later.'],
  schema: ['Skema profil pada server tidak kompatibel. Perbarui skema database lalu muat ulang.', 'The server profile schema is incompatible. Update the database schema, then reload.'],
} as const
type ProfileProblem = keyof typeof profileProblems
type ProfileMessage = { key: keyof typeof profileMessages; problem?: ProfileProblem }
function profileProblem(error: unknown, status?: number): ProfileProblem | undefined {
  const code = profileErrorCode(error)
  if (status === 401 || ['PGRST301', 'PGRST302', 'PGRST303'].includes(code)) return 'auth'
  if (status === 403 || code === '42501') return 'denied'
  if (isMissingColumn(error) || ['42P01', 'PGRST205'].includes(code)) return 'schema'
  if (status === 0 || error instanceof TypeError) return 'connection'
  if (status !== undefined && status >= 500) return 'service'
}

// Settings-specific translations keep the existing four locale choices fully usable.
const settingsTranslations: Partial<Record<Locale, Record<string, string>>> = {
  "ja": {
    "Profil belum tersedia atau tidak dapat diakses oleh akun ini. Muat ulang atau masuk kembali.": "\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u304c\u306a\u3044\u304b\u3001\u3053\u306e\u30a2\u30ab\u30a6\u30f3\u30c8\u3067\u306f\u8868\u793a\u3067\u304d\u307e\u305b\u3093\u3002\u518d\u8aad\u307f\u8fbc\u307f\u307e\u305f\u306f\u518d\u30ed\u30b0\u30a4\u30f3\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Sesi akun tidak valid. Masuk kembali lalu coba lagi.": "\u30bb\u30c3\u30b7\u30e7\u30f3\u304c\u7121\u52b9\u307e\u305f\u306f\u671f\u9650\u5207\u308c\u3067\u3059\u3002\u518d\u30ed\u30b0\u30a4\u30f3\u3057\u3066\u304b\u3089\u3084\u308a\u76f4\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Akses ke profil ditolak oleh server. Periksa izin akun.": "\u30b5\u30fc\u30d0\u30fc\u304c\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u3078\u306e\u30a2\u30af\u30bb\u30b9\u3092\u62d2\u5426\u3057\u307e\u3057\u305f\u3002\u30a2\u30ab\u30a6\u30f3\u30c8\u306e\u6a29\u9650\u3092\u78ba\u8a8d\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Koneksi ke server gagal. Periksa koneksi lalu coba lagi.": "\u30b5\u30fc\u30d0\u30fc\u306b\u63a5\u7d9a\u3067\u304d\u307e\u305b\u3093\u3002\u63a5\u7d9a\u3092\u78ba\u8a8d\u3057\u3066\u3084\u308a\u76f4\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Layanan profil sedang tidak tersedia. Coba lagi nanti.": "\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u30b5\u30fc\u30d3\u30b9\u306f\u73fe\u5728\u5229\u7528\u3067\u304d\u307e\u305b\u3093\u3002\u3057\u3070\u3089\u304f\u3057\u3066\u304b\u3089\u3084\u308a\u76f4\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Skema profil pada server tidak kompatibel. Perbarui skema database lalu muat ulang.": "\u30b5\u30fc\u30d0\u30fc\u306e\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u30b9\u30ad\u30fc\u30de\u306b\u4e92\u63db\u6027\u304c\u3042\u308a\u307e\u305b\u3093\u3002\u30c7\u30fc\u30bf\u30d9\u30fc\u30b9\u30b9\u30ad\u30fc\u30de\u3092\u66f4\u65b0\u3057\u3066\u518d\u8aad\u307f\u8fbc\u307f\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Beberapa kolom profil belum tersedia di server. Hanya kolom yang tersedia dapat disimpan. Perbarui skema database untuk mengaktifkan semuanya.": "\u4e00\u90e8\u306e\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u9805\u76ee\u306f\u30b5\u30fc\u30d0\u30fc\u3067\u672a\u5bfe\u5fdc\u3067\u3059\u3002\u5229\u7528\u53ef\u80fd\u306a\u9805\u76ee\u306e\u307f\u4fdd\u5b58\u3067\u304d\u307e\u3059\u3002\u3059\u3079\u3066\u5229\u7528\u3059\u308b\u306b\u306f\u30c7\u30fc\u30bf\u30d9\u30fc\u30b9\u30b9\u30ad\u30fc\u30de\u3092\u66f4\u65b0\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Tidak tersedia di server": "\u30b5\u30fc\u30d0\u30fc\u3067\u672a\u5bfe\u5fdc",
    "Preferensi": "\u74b0\u5883\u8a2d\u5b9a",
    "Tampilan": "\u5916\u89b3",
    "Terang": "\u30e9\u30a4\u30c8",
    "Gelap": "\u30c0\u30fc\u30af",
    "Monokrom gelap": "\u30c0\u30fc\u30af\u30e2\u30ce\u30af\u30ed",
    "Bahasa": "\u8a00\u8a9e",
    "Pengingat browser": "\u30d6\u30e9\u30a6\u30b6\u30fc\u901a\u77e5",
    "Pengingat berjalan selama AppliQ terbuka.": "AppliQ \u3092\u958b\u3044\u3066\u3044\u308b\u9593\u306b\u901a\u77e5\u304c\u5c4a\u304d\u307e\u3059\u3002",
    "Browser belum memberi izin notifikasi.": "\u30d6\u30e9\u30a6\u30b6\u30fc\u306e\u901a\u77e5\u304c\u8a31\u53ef\u3055\u308c\u3066\u3044\u307e\u305b\u3093\u3002",
    "Profil akun": "\u30a2\u30ab\u30a6\u30f3\u30c8\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb",
    "Nama lengkap": "\u6c0f\u540d",
    "Nama lengkap wajib diisi.": "\u6c0f\u540d\u3092\u5165\u529b\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Nama pengguna": "\u30e6\u30fc\u30b6\u30fc\u540d",
    "Telepon": "\u96fb\u8a71\u756a\u53f7",
    "Posisi yang dituju": "\u5e0c\u671b\u8077\u7a2e",
    "Simpan profil": "\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u3092\u4fdd\u5b58",
    "Memuat profil.": "\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u3092\u8aad\u307f\u8fbc\u3093\u3067\u3044\u307e\u3059\u3002",
    "Muat ulang profil": "\u518d\u8aad\u307f\u8fbc\u307f",
    "Profil gagal dimuat.": "\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u3092\u8aad\u307f\u8fbc\u3081\u307e\u305b\u3093\u3067\u3057\u305f\u3002",
    "Profil tersimpan.": "\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u3092\u4fdd\u5b58\u3057\u307e\u3057\u305f\u3002",
    "Profil gagal disimpan.": "\u30d7\u30ed\u30d5\u30a3\u30fc\u30eb\u3092\u4fdd\u5b58\u3067\u304d\u307e\u305b\u3093\u3067\u3057\u305f\u3002",
    "Bantuan": "\u30d8\u30eb\u30d7",
    "Bagaimana cara melihat lamaran dari HP?": "\u30b9\u30de\u30fc\u30c8\u30d5\u30a9\u30f3\u306e\u5fdc\u52df\u60c5\u5831\u306f\u3069\u3046\u78ba\u8a8d\u3057\u307e\u3059\u304b\uff1f",
    "Masuk dengan akun Google yang sama, lalu tekan Sinkronkan.": "\u540c\u3058 Google \u30a2\u30ab\u30a6\u30f3\u30c8\u3067\u30ed\u30b0\u30a4\u30f3\u3057\u3066\u300c\u540c\u671f\u300d\u3092\u9078\u629e\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Bagaimana cara mengubah status di Kanban?": "\u30ab\u30f3\u30d0\u30f3\u3067\u30b9\u30c6\u30fc\u30bf\u30b9\u3092\u5909\u66f4\u3059\u308b\u306b\u306f\uff1f",
    "Di tab Lamaran, pilih Kanban. Seret kartu ke kolom tujuan atau pilih status baru di kartu.": "\u5fdc\u52df\u3067\u30ab\u30f3\u30d0\u30f3\u3092\u9078\u629e\u3057\u3001\u30ab\u30fc\u30c9\u3092\u76ee\u7684\u306e\u5217\u306b\u30c9\u30e9\u30c3\u30b0\u3059\u308b\u304b\u3001\u30ab\u30fc\u30c9\u3067\u65b0\u3057\u3044\u30b9\u30c6\u30fc\u30bf\u30b9\u3092\u9078\u629e\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Kapan pengingat muncul?": "\u30ea\u30de\u30a4\u30f3\u30c0\u30fc\u306f\u3044\u3064\u8868\u793a\u3055\u308c\u307e\u3059\u304b\uff1f",
    "Aktifkan pengingat browser untuk menerima notifikasi selama AppliQ terbuka. Unduh dan impor .ics dari Agenda untuk memakai pengingat kalender.": "AppliQ \u3092\u958b\u3044\u3066\u3044\u308b\u9593\u306b\u901a\u77e5\u3092\u53d7\u3051\u53d6\u308b\u306b\u306f\u30d6\u30e9\u30a6\u30b6\u30fc\u901a\u77e5\u3092\u6709\u52b9\u306b\u3057\u3066\u304f\u3060\u3055\u3044\u3002\u30ab\u30ec\u30f3\u30c0\u30fc\u901a\u77e5\u306b\u306f\u65e5\u7a0b\u304b\u3089 .ics \u3092\u30c0\u30a6\u30f3\u30ed\u30fc\u30c9\u3057\u3001\u30a4\u30f3\u30dd\u30fc\u30c8\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Bagaimana cara memakai templat HR?": "\u4eba\u4e8b\u5411\u3051\u30c6\u30f3\u30d7\u30ec\u30fc\u30c8\u306f\u3069\u3046\u4f7f\u3044\u307e\u3059\u304b\uff1f",
    "Pilih lamaran, jenis pesan, dan bahasa di Templat HR. Salin pesan, lalu sesuaikan sebelum dikirim.": "\u4eba\u4e8b\u5411\u3051\u30c6\u30f3\u30d7\u30ec\u30fc\u30c8\u3067\u5fdc\u52df\u3001\u30e1\u30c3\u30bb\u30fc\u30b8\u306e\u7a2e\u985e\u3001\u8a00\u8a9e\u3092\u9078\u629e\u3057\u3001\u30b3\u30d4\u30fc\u3057\u3066\u9001\u4fe1\u524d\u306b\u8abf\u6574\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Apa saja format ekspor?": "\u30a8\u30af\u30b9\u30dd\u30fc\u30c8\u5f62\u5f0f\u306f\u4f55\u3067\u3059\u304b\uff1f",
    "Ringkasan dan Lamaran bisa mengekspor CSV, Excel (.xlsx) dan PDF.": "\u6982\u8981\u3068\u5fdc\u52df\u3067\u306f CSV\u3001Excel (.xlsx)\u3001PDF \u306b\u30a8\u30af\u30b9\u30dd\u30fc\u30c8\u3067\u304d\u307e\u3059\u3002",
    "Kenapa lampiran Drive tidak terbuka?": "Drive \u306e\u6dfb\u4ed8\u30d5\u30a1\u30a4\u30eb\u3092\u958b\u3051\u306a\u3044\u306e\u306f\u306a\u305c\u3067\u3059\u304b\uff1f",
    "Hubungkan Google Drive dengan akun yang menyimpan lampiran.": "\u6dfb\u4ed8\u30d5\u30a1\u30a4\u30eb\u3092\u4fdd\u5b58\u3057\u305f Google \u30a2\u30ab\u30a6\u30f3\u30c8\u306e Drive \u306b\u63a5\u7d9a\u3057\u3066\u304f\u3060\u3055\u3044\u3002",
    "Ketentuan penggunaan": "\u5229\u7528\u898f\u7d04",
    "Kebijakan privasi": "\u30d7\u30e9\u30a4\u30d0\u30b7\u30fc\u30dd\u30ea\u30b7\u30fc",
    "Hapus akun": "\u30a2\u30ab\u30a6\u30f3\u30c8\u306e\u524a\u9664",
    "Hapus akun permanen": "\u30a2\u30ab\u30a6\u30f3\u30c8\u3092\u5b8c\u5168\u306b\u524a\u9664",
    "Hapus akun dan seluruh data AppliQ secara permanen?": "\u30a2\u30ab\u30a6\u30f3\u30c8\u3068\u3059\u3079\u3066\u306e AppliQ \u30c7\u30fc\u30bf\u3092\u5b8c\u5168\u306b\u524a\u9664\u3057\u307e\u3059\u304b\uff1f",
    "Akun dan seluruh data AppliQ akan dihapus secara permanen.": "\u30a2\u30ab\u30a6\u30f3\u30c8\u3068\u3059\u3079\u3066\u306e AppliQ \u30c7\u30fc\u30bf\u304c\u5b8c\u5168\u306b\u524a\u9664\u3055\u308c\u307e\u3059\u3002",
    "Akun gagal dihapus.": "\u30a2\u30ab\u30a6\u30f3\u30c8\u3092\u524a\u9664\u3067\u304d\u307e\u305b\u3093\u3067\u3057\u305f\u3002"
  },
  "ko": {
    "Profil belum tersedia atau tidak dapat diakses oleh akun ini. Muat ulang atau masuk kembali.": "\ud504\ub85c\ud544\uc774 \uc5c6\uac70\ub098 \uc774 \uacc4\uc815\uc5d0\uc11c \ubcf4\uc774\uc9c0 \uc54a\uc2b5\ub2c8\ub2e4. \uc0c8\ub85c\uace0\uce68\ud558\uac70\ub098 \ub2e4\uc2dc \ub85c\uadf8\uc778\ud558\uc138\uc694.",
    "Sesi akun tidak valid. Masuk kembali lalu coba lagi.": "\uc138\uc158\uc774 \uc720\ud6a8\ud558\uc9c0 \uc54a\uac70\ub098 \ub9cc\ub8cc\ub418\uc5c8\uc2b5\ub2c8\ub2e4. \ub2e4\uc2dc \ub85c\uadf8\uc778\ud55c \ub4a4 \uc2dc\ub3c4\ud558\uc138\uc694.",
    "Akses ke profil ditolak oleh server. Periksa izin akun.": "\uc11c\ubc84\uac00 \ud504\ub85c\ud544 \uc811\uadfc\uc744 \uac70\ubd80\ud588\uc2b5\ub2c8\ub2e4. \uacc4\uc815 \uad8c\ud55c\uc744 \ud655\uc778\ud558\uc138\uc694.",
    "Koneksi ke server gagal. Periksa koneksi lalu coba lagi.": "\uc11c\ubc84\uc5d0 \uc5f0\uacb0\ud560 \uc218 \uc5c6\uc2b5\ub2c8\ub2e4. \uc5f0\uacb0\uc744 \ud655\uc778\ud55c \ub4a4 \ub2e4\uc2dc \uc2dc\ub3c4\ud558\uc138\uc694.",
    "Layanan profil sedang tidak tersedia. Coba lagi nanti.": "\ud504\ub85c\ud544 \uc11c\ube44\uc2a4\ub97c \ud604\uc7ac \uc0ac\uc6a9\ud560 \uc218 \uc5c6\uc2b5\ub2c8\ub2e4. \uc7a0\uc2dc \ud6c4 \ub2e4\uc2dc \uc2dc\ub3c4\ud558\uc138\uc694.",
    "Skema profil pada server tidak kompatibel. Perbarui skema database lalu muat ulang.": "\uc11c\ubc84 \ud504\ub85c\ud544 \uc2a4\ud0a4\ub9c8\uac00 \ud638\ud658\ub418\uc9c0 \uc54a\uc2b5\ub2c8\ub2e4. \ub370\uc774\ud130\ubca0\uc774\uc2a4 \uc2a4\ud0a4\ub9c8\ub97c \uc5c5\ub370\uc774\ud2b8\ud55c \ub4a4 \uc0c8\ub85c\uace0\uce68\ud558\uc138\uc694.",
    "Beberapa kolom profil belum tersedia di server. Hanya kolom yang tersedia dapat disimpan. Perbarui skema database untuk mengaktifkan semuanya.": "\uc77c\ubd80 \ud504\ub85c\ud544 \ud56d\ubaa9\uc740 \uc11c\ubc84\uc5d0\uc11c \uc9c0\uc6d0\ud558\uc9c0 \uc54a\uc2b5\ub2c8\ub2e4. \uc0ac\uc6a9 \uac00\ub2a5\ud55c \ud56d\ubaa9\ub9cc \uc800\uc7a5\ub429\ub2c8\ub2e4. \ubaa8\ub450 \ud65c\uc131\ud654\ud558\ub824\uba74 \ub370\uc774\ud130\ubca0\uc774\uc2a4 \uc2a4\ud0a4\ub9c8\ub97c \uc5c5\ub370\uc774\ud2b8\ud558\uc138\uc694.",
    "Tidak tersedia di server": "\uc11c\ubc84 \ubbf8\uc9c0\uc6d0",
    "Preferensi": "\ud658\uacbd \uc124\uc815",
    "Tampilan": "\ud654\uba74 \ubaa8\ub4dc",
    "Terang": "\ub77c\uc774\ud2b8",
    "Gelap": "\ub2e4\ud06c",
    "Monokrom gelap": "\ub2e4\ud06c \ud751\ubc31",
    "Bahasa": "\uc5b8\uc5b4",
    "Pengingat browser": "\ube0c\ub77c\uc6b0\uc800 \uc54c\ub9bc",
    "Pengingat berjalan selama AppliQ terbuka.": "AppliQ\uac00 \uc5f4\ub824 \uc788\ub294 \ub3d9\uc548 \uc54c\ub9bc\uc744 \ubc1b\uc744 \uc218 \uc788\uc2b5\ub2c8\ub2e4.",
    "Browser belum memberi izin notifikasi.": "\ube0c\ub77c\uc6b0\uc800\uc5d0\uc11c \uc54c\ub9bc \uad8c\ud55c\uc774 \ud5c8\uc6a9\ub418\uc9c0 \uc54a\uc558\uc2b5\ub2c8\ub2e4.",
    "Profil akun": "\uacc4\uc815 \ud504\ub85c\ud544",
    "Nama lengkap": "\uc774\ub984",
    "Nama lengkap wajib diisi.": "\uc774\ub984\uc744 \uc785\ub825\ud574 \uc8fc\uc138\uc694.",
    "Nama pengguna": "\uc0ac\uc6a9\uc790 \uc774\ub984",
    "Telepon": "\uc804\ud654\ubc88\ud638",
    "Posisi yang dituju": "\ud76c\ub9dd \uc9c1\ubb34",
    "Simpan profil": "\ud504\ub85c\ud544 \uc800\uc7a5",
    "Memuat profil.": "\ud504\ub85c\ud544\uc744 \ubd88\ub7ec\uc624\ub294 \uc911\uc785\ub2c8\ub2e4.",
    "Muat ulang profil": "\ud504\ub85c\ud544 \uc0c8\ub85c\uace0\uce68",
    "Profil gagal dimuat.": "\ud504\ub85c\ud544\uc744 \ubd88\ub7ec\uc62c \uc218 \uc5c6\uc2b5\ub2c8\ub2e4.",
    "Profil tersimpan.": "\ud504\ub85c\ud544\uc774 \uc800\uc7a5\ub418\uc5c8\uc2b5\ub2c8\ub2e4.",
    "Profil gagal disimpan.": "\ud504\ub85c\ud544\uc744 \uc800\uc7a5\ud560 \uc218 \uc5c6\uc2b5\ub2c8\ub2e4.",
    "Bantuan": "\ub3c4\uc6c0\ub9d0",
    "Bagaimana cara melihat lamaran dari HP?": "\ud734\ub300\ud3f0\uc758 \uc9c0\uc6d0 \ub0b4\uc5ed\uc744 \uc5b4\ub5bb\uac8c \ud655\uc778\ud558\ub098\uc694?",
    "Masuk dengan akun Google yang sama, lalu tekan Sinkronkan.": "\ub3d9\uc77c\ud55c Google \uacc4\uc815\uc73c\ub85c \ub85c\uadf8\uc778\ud55c \ub2e4\uc74c \ub3d9\uae30\ud654\ub97c \uc120\ud0dd\ud558\uc138\uc694.",
    "Bagaimana cara mengubah status di Kanban?": "\uce78\ubc18\uc5d0\uc11c \uc0c1\ud0dc\ub97c \uc5b4\ub5bb\uac8c \ubcc0\uacbd\ud558\ub098\uc694?",
    "Di tab Lamaran, pilih Kanban. Seret kartu ke kolom tujuan atau pilih status baru di kartu.": "\uc9c0\uc6d0 \ub0b4\uc5ed\uc5d0\uc11c \uce78\ubc18\uc744 \uc120\ud0dd\ud55c \ub4a4 \uce74\ub4dc\ub97c \uc6d0\ud558\ub294 \uc5f4\ub85c \ub04c\uac70\ub098 \uce74\ub4dc\uc5d0\uc11c \uc0c8 \uc0c1\ud0dc\ub97c \uc120\ud0dd\ud558\uc138\uc694.",
    "Kapan pengingat muncul?": "\uc54c\ub9bc\uc740 \uc5b8\uc81c \ud45c\uc2dc\ub418\ub098\uc694?",
    "Aktifkan pengingat browser untuk menerima notifikasi selama AppliQ terbuka. Unduh dan impor .ics dari Agenda untuk memakai pengingat kalender.": "AppliQ\uac00 \uc5f4\ub824 \uc788\uc744 \ub54c \uc54c\ub9bc\uc744 \ubc1b\uc73c\ub824\uba74 \ube0c\ub77c\uc6b0\uc800 \uc54c\ub9bc\uc744 \ud65c\uc131\ud654\ud558\uc138\uc694. \uce98\ub9b0\ub354 \uc54c\ub9bc\uc744 \uc0ac\uc6a9\ud558\ub824\uba74 \uc77c\uc815\uc5d0\uc11c .ics \ud30c\uc77c\uc744 \ub2e4\uc6b4\ub85c\ub4dc\ud558\uc5ec \uac00\uc838\uc624\uc138\uc694.",
    "Bagaimana cara memakai templat HR?": "HR \ud15c\ud50c\ub9bf\uc740 \uc5b4\ub5bb\uac8c \uc0ac\uc6a9\ud558\ub098\uc694?",
    "Pilih lamaran, jenis pesan, dan bahasa di Templat HR. Salin pesan, lalu sesuaikan sebelum dikirim.": "HR \ud15c\ud50c\ub9bf\uc5d0\uc11c \uc9c0\uc6d0 \ub0b4\uc5ed, \uba54\uc2dc\uc9c0 \uc720\ud615\uacfc \uc5b8\uc5b4\ub97c \uc120\ud0dd\ud558\uace0 \ubcf5\uc0ac\ud55c \ub4a4 \ubcf4\ub0b4\uae30 \uc804\uc5d0 \ub0b4\uc6a9\uc744 \uc218\uc815\ud558\uc138\uc694.",
    "Apa saja format ekspor?": "\uc5b4\ub5a4 \ub0b4\ubcf4\ub0b4\uae30 \ud615\uc2dd\uc744 \uc9c0\uc6d0\ud558\ub098\uc694?",
    "Ringkasan dan Lamaran bisa mengekspor CSV, Excel (.xlsx) dan PDF.": "\uac1c\uc694\uc640 \uc9c0\uc6d0 \ub0b4\uc5ed\uc5d0\uc11c CSV, Excel (.xlsx), PDF\ub85c \ub0b4\ubcf4\ub0bc \uc218 \uc788\uc2b5\ub2c8\ub2e4.",
    "Kenapa lampiran Drive tidak terbuka?": "Drive \ucca8\ubd80\ud30c\uc77c\uc774 \uc5f4\ub9ac\uc9c0 \uc54a\ub294 \uc774\uc720\ub294 \ubb34\uc5c7\uc778\uac00\uc694?",
    "Hubungkan Google Drive dengan akun yang menyimpan lampiran.": "\ucca8\ubd80\ud30c\uc77c\uc744 \uc800\uc7a5\ud55c Google \uacc4\uc815\uc758 Drive\ub97c \uc5f0\uacb0\ud558\uc138\uc694.",
    "Ketentuan penggunaan": "\uc774\uc6a9 \uc57d\uad00",
    "Kebijakan privasi": "\uac1c\uc778\uc815\ubcf4 \ucc98\ub9ac\ubc29\uce68",
    "Hapus akun": "\uacc4\uc815 \uc0ad\uc81c",
    "Hapus akun permanen": "\uacc4\uc815 \uc601\uad6c \uc0ad\uc81c",
    "Hapus akun dan seluruh data AppliQ secara permanen?": "\uacc4\uc815\uacfc \ubaa8\ub4e0 AppliQ \ub370\uc774\ud130\ub97c \uc601\uad6c\uc801\uc73c\ub85c \uc0ad\uc81c\ud558\uc2dc\uaca0\uc2b5\ub2c8\uae4c?",
    "Akun dan seluruh data AppliQ akan dihapus secara permanen.": "\uacc4\uc815\uacfc \ubaa8\ub4e0 AppliQ \ub370\uc774\ud130\uac00 \uc601\uad6c\uc801\uc73c\ub85c \uc0ad\uc81c\ub429\ub2c8\ub2e4.",
    "Akun gagal dihapus.": "\uacc4\uc815\uc744 \uc0ad\uc81c\ud560 \uc218 \uc5c6\uc2b5\ub2c8\ub2e4."
  }
}
function settingsText(locale: Locale, id: string, english: string) {
  return settingsTranslations[locale]?.[id] ?? translate(locale, id, english)
}

const modes = [
  { value: 'light', label: 'Terang', english: 'Light' },
  { value: 'dark', label: 'Gelap', english: 'Dark' },
  { value: 'mono', label: 'Monokrom gelap', english: 'Dark monochrome' },
] as const

// A decorative miniature of the actual AppliQ workspace, using the shared theme tokens.
function ThemePreview({ mode }: { mode: Preferences['theme'] }) {
  return <span className="theme-preview" data-preview-theme={mode} aria-hidden="true">
    <span className="theme-mini-sidebar">
      <span className="theme-mini-brand"><span /><b /></span>
      <span className="theme-mini-nav active"><i /><b /></span>
      <span className="theme-mini-nav"><i /><b /></span>
      <span className="theme-mini-nav"><i /><b /></span>
      <span className="theme-mini-nav"><i /><b /></span>
    </span>
    <span className="theme-mini-content">
      <span className="theme-mini-toolbar"><b /><i /></span>
      <span className="theme-mini-stats">
        <span className="theme-mini-stat"><i /><b /><em /></span>
        <span className="theme-mini-stat"><i /><b /><em /></span>
      </span>
      <span className="theme-mini-table">
        <span className="theme-mini-row"><i /><b /><em /></span>
        <span className="theme-mini-row"><i /><b /><em /></span>
      </span>
    </span>
  </span>
}

const faqs = [
  ['Bagaimana cara melihat lamaran dari HP?', 'How do I see applications from my phone?',
    'Masuk dengan akun Google yang sama, lalu tekan Sinkronkan.', 'Sign in with the same Google account, then select Sync.'],
  ['Bagaimana cara mengubah status di Kanban?', 'How do I move applications on the board?',
    'Di tab Lamaran, pilih Kanban. Seret kartu ke kolom tujuan atau pilih status baru di kartu.',
    'Open Applications and select Kanban. Drag a card to a column or select a new status on the card.'],
  ['Kapan pengingat muncul?', 'When do reminders appear?',
    'Aktifkan pengingat browser untuk menerima notifikasi selama AppliQ terbuka. Unduh dan impor .ics dari Agenda untuk memakai pengingat kalender.',
    'Enable browser reminders while AppliQ is open. Download and import an .ics file from Schedule to use a calendar reminder.'],
  ['Bagaimana cara memakai templat HR?', 'How do I use HR templates?',
    'Pilih lamaran, jenis pesan, dan bahasa di Templat HR. Salin pesan, lalu sesuaikan sebelum dikirim.',
    'Select an application, message category and language in HR templates. Copy and personalize the message before sending it.'],
  ['Apa saja format ekspor?', 'Which export formats are available?',
    'Ringkasan dan Lamaran bisa mengekspor CSV, Excel (.xlsx) dan PDF.',
    'Overview and Applications can export CSV, Excel (.xlsx) and PDF.'],
  ['Kenapa lampiran Drive tidak terbuka?', 'Why will my Drive attachment not open?',
    'Hubungkan Google Drive dengan akun yang menyimpan lampiran.', 'Connect the Google account that owns the attachment.'],
] as const

export function Settings({ user, preferences, onPreferences, onName }: {
  user: User; preferences: Preferences; onPreferences: (value: Preferences) => void; onName: (value: string) => void
}) {
  const tr = (id: string, english: string) => settingsText(preferences.language, id, english)
  const latestPreferences = useRef(preferences)
  latestPreferences.current = preferences
  const [profile, setProfile] = useState<Profile>()
  const profileSnapshot = useRef<ServerRow | undefined>(undefined)
  const [busy, setBusy] = useState(false)
  const mutationLock = useRef(false)
  const deleteIntent = useRef<{ owner: string } | null>(null)
  const [deleteConfirmation, setDeleteConfirmation] = useState<{ owner: string } | null>(null)
  const [profileLoading, setProfileLoading] = useState(true)
  const [notificationBusy, setNotificationBusy] = useState(false)
  const [accountNotice, setAccountNotice] = useState('')
  const [message, setMessage] = useState<ProfileMessage>()
  const [notice, setNotice] = useState('')
  const [retry, setRetry] = useState(0)

  // Workspace is keyed by owner; invalidate a confirmation if Settings is unmounted.
  useEffect(() => () => { deleteIntent.current = null }, [user.id])

  useEffect(() => {
    const controller = new AbortController()
    setProfileLoading(true)
    profileSnapshot.current = undefined
    async function loadProfile() {
      try {
        let result = await supabase.from('profiles').select(profileColumns).eq('id', user.id)
          .abortSignal(controller.signal).maybeSingle()
        if (controller.signal.aborted) return
        // Flutter reads the owner's profile without an explicit column projection.
        // Retry only a confirmed missing-column rejection, not auth/permission/network errors.
        if (isMissingColumn(result.error)) {
          result = await supabase.from('profiles').select('*').eq('id', user.id)
            .abortSignal(controller.signal).maybeSingle()
        }
        if (controller.signal.aborted) return
        if (result.error || !result.data) {
          setProfile(undefined)
          setMessage({ key: 'loadFailed', problem: result.error ? profileProblem(result.error, result.status) : 'missing' })
          return
        }
        // The fallback includes id; do not display a row identified as another account.
        if ('id' in result.data && result.data.id !== user.id) {
          setProfile(undefined)
          setMessage({ key: 'loadFailed', problem: 'denied' })
          return
        }
        const loaded = decodeProfile(result.data)
        if (!hasProfileField(loaded, 'full_name')) {
          setProfile(undefined)
          setMessage({ key: 'loadFailed', problem: 'schema' })
          return
        }
        profileSnapshot.current = result.data as unknown as ServerRow
        setProfile(loaded)
        onName(loaded.full_name ?? '')
      } catch (error) {
        if (!controller.signal.aborted) {
          setProfile(undefined)
          setMessage({ key: 'loadFailed', problem: profileProblem(error) })
        }
      } finally {
        if (!controller.signal.aborted) setProfileLoading(false)
      }
    }
    void loadProfile()
    return () => controller.abort()
  }, [user.id, retry, onName])

  async function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault()
    if (mutationLock.current || deleteIntent.current !== null || busy || !profile || !profileSnapshot.current) return
    const original = profileSnapshot.current
    const form = new FormData(event.currentTarget)
    const supported = fields.map(([key]) => key).filter(key => hasProfileField(profile, key))
    if (!supported.length) return
    const values = Object.fromEntries(supported.map(key => [key, String(form.get(key) ?? '').trim()]))
    if (supported.includes('full_name') && !values.full_name) {
      setMessage({ key: 'nameRequired' })
      return
    }
    const changes = Object.fromEntries(Object.entries(values).filter(([key, value]) => normalizedText(original[key]) !== value))
    if (!Object.keys(changes).length) { setMessage({ key: 'unchanged' }); return }
    mutationLock.current = true
    setMessage(undefined)
    setBusy(true)
    try {
      // Auth provisions the profile. Existing profiles allow owner UPDATE, not client INSERT/upsert.
      const { data, error, status } = await versionedPatch({
        table: 'profiles', owner: user.id, id: user.id, columns: ['id', ...supported, 'updated_at'].join(','),
      }, original, Object.keys(changes), () => changes)
      if (error || !data) {
        setMessage({ key: 'saveFailed', problem: error ? profileProblem(error, status) : 'missing' })
        return
      }
      const saved = decodeProfile(data)
      if (!supported.every(key => hasProfileField(saved, key))) {
        setMessage({ key: 'saveFailed', problem: 'schema' })
        return
      }
      profileSnapshot.current = data
      setProfile(saved)
      if (hasProfileField(saved, 'full_name')) onName(saved.full_name ?? '')
      setMessage({ key: 'saved' })
    } catch (error) {
      setMessage({ key: 'saveFailed', problem: error instanceof EditConflict ? 'conflict' : profileProblem(error) })
    } finally {
      mutationLock.current = false
      setBusy(false)
    }
  }

  function requestDeleteAccount() {
    if (mutationLock.current || busy || deleteIntent.current) return
    const intent = { owner: user.id }
    deleteIntent.current = intent
    setAccountNotice('')
    setDeleteConfirmation(intent)
  }

  function cancelDeleteAccount(expected: { owner: string } | null) {
    if (mutationLock.current || deleteIntent.current !== expected) return
    deleteIntent.current = null
    setDeleteConfirmation(null)
    setAccountNotice('')
  }

  async function deleteAccount({ phrase, agreed }: { phrase: string; agreed: boolean }, expected: { owner: string } | null) {
    const owner = user.id
    // Guard the destructive action independently of the disabled dialog button.
    // Exact case, no trimming or coercion, explicit agreement, current intent, and synchronous lock.
    if (mutationLock.current || expected?.owner !== owner || deleteIntent.current !== expected ||
      phrase !== 'Confirm' || agreed !== true) return
    mutationLock.current = true
    setAccountNotice('')
    setBusy(true)
    let deleted = false
    try {
      const active = await supabase.auth.getSession()
      const session = active.data.session
      if (active.error || session?.user.id !== owner || !session.access_token || deleteIntent.current !== expected) {
        throw new Error('Account confirmation is no longer current')
      }
      // Pin this destructive request to the confirmed owner's authenticated session.
      // The RPC derives auth.uid() from that token even if another tab switches sessions.
      const { error } = await supabase.rpc('delete_current_user')
        .setHeader('Authorization', 'Bearer ' + session.access_token)
      if (error) throw error
      deleted = true
    } catch {
      if (deleteIntent.current === expected) setAccountNotice(tr('Akun gagal dihapus.', 'Could not delete account.'))
    } finally {
      if (!deleted) {
        mutationLock.current = false
        setBusy(false)
      }
    }
    if (!deleted) return

    // The RPC has committed. Never unlock deletion or offer a second RPC just because
    // local cleanup/sign-out fails. Do not disturb a different account signed in meanwhile.
    try { localStorage.removeItem(preferenceKey(owner)) } catch { /* Account already deleted. */ }
    let reload = true
    try {
      const active = await supabase.auth.getSession()
      if (active.data.session && active.data.session.user.id !== owner) {
        reload = false
        return
      }
      try {
        localStorage.removeItem(driveApprovedKey)
        localStorage.removeItem(driveAutoAttemptKey)
        sessionStorage.removeItem(driveConsentKey)
      } catch { /* Continue signing out even if local cleanup fails. */ }
      if (active.data.session?.user.id === owner) await supabase.auth.signOut({ scope: 'local' })
    } catch { /* Account already deleted; reload to refresh the auth state. */ }
    finally {
      if (reload) location.reload()
    }
  }

  async function notifications(enabled: boolean) {
    if (notificationBusy) return
    setNotice('')
    if (enabled) {
      setNotificationBusy(true)
      try {
        const permission = 'Notification' in window ? await Notification.requestPermission().catch(() => 'denied') : 'denied'
        if (permission !== 'granted') {
          setNotice(settingsText(latestPreferences.current.language, 'Browser belum memberi izin notifikasi.', 'Browser notification permission was not granted.'))
          return
        }
      } finally { setNotificationBusy(false) }
    }
    // A permission prompt may remain open while the user changes language or appearance.
    onPreferences({ ...latestPreferences.current, notifications: enabled })
  }

  return <div className="settings-grid">
    <div className="settings-layout">
      <section className="feature-panel settings-preferences" aria-labelledby="settings-preferences-title">
        <h2 id="settings-preferences-title">{tr('Preferensi', 'Preferences')}</h2>
        <fieldset className="theme-fieldset">
          <legend>{tr('Tampilan', 'Appearance')}</legend>
          <div className="theme-choices">
            {modes.map(mode => <label className="theme-card" key={mode.value}>
              <ThemePreview mode={mode.value} />
              <span className="theme-caption">
                <span>{tr(mode.label, mode.english)}</span>
                <input type="radio" name="settings-theme" value={mode.value}
                  checked={preferences.theme === mode.value}
                  onChange={() => onPreferences({ ...preferences, theme: mode.value })} />
              </span>
            </label>)}
          </div>
        </fieldset>
        <div className="settings-rows">
          <label className="settings-row">
            <Globe2 className="settings-row-icon" aria-hidden="true" />
            <span className="settings-row-copy"><strong>{tr('Bahasa', 'Language')}</strong></span>
            <select className="settings-select" value={preferences.language}
              onChange={event => onPreferences({ ...preferences, language: event.target.value as Locale })}>
              <option value="id">Indonesia</option><option value="en">English</option>
              <option value="ja">{'日本語'}</option><option value="ko">{'한국어'}</option>
            </select>
          </label>
          <label className="settings-row">
            <Bell className="settings-row-icon" aria-hidden="true" />
            <span className="settings-row-copy"><strong>{tr('Pengingat browser', 'Browser reminders')}</strong>
              <small>{tr('Pengingat berjalan selama AppliQ terbuka.', 'Reminders run while AppliQ is open.')}</small>
            </span>
            <input className="settings-switch" type="checkbox" role="switch"
              aria-label={tr('Pengingat browser', 'Browser reminders')} checked={preferences.notifications}
              disabled={notificationBusy} onChange={event => void notifications(event.target.checked)} />
          </label>
          {notice && <p className="settings-status" role="status">{notice}</p>}
        </div>
      </section>
      <section className="feature-panel settings-profile" aria-labelledby="settings-profile-title">
        <h2 id="settings-profile-title" tabIndex={-1}>{tr('Profil akun', 'Account profile')}</h2>
        {profile ? <form className="fields settings-profile-fields" onSubmit={save}>
          <label className="wide">Email<input value={user.email ?? ''} readOnly /></label>
          {fields.map(([key, label, english]) => {
            const supported = hasProfileField(profile, key)
            return <label key={key}>{tr(label, english)}
              <input name={key} value={profile[key] ?? ''} required={supported && key === 'full_name'}
                disabled={busy || !supported}
                placeholder={supported ? undefined : tr('Tidak tersedia di server', 'Unavailable on server')}
                aria-describedby={supported ? undefined : 'profile-schema-note'}
                onChange={event => {
                  if (!supported) return
                  const value = event.target.value
                  setProfile(previous => previous && { ...previous, [key]: value })
                  setMessage(undefined)
                }} />
            </label>
          })}
          {fields.some(([key]) => !hasProfileField(profile, key)) && <p className="wide settings-status" id="profile-schema-note" role="status">
            {tr('Beberapa kolom profil belum tersedia di server. Hanya kolom yang tersedia dapat disimpan. Perbarui skema database untuk mengaktifkan semuanya.',
              'Some profile fields are unavailable on this server. Only available fields can be saved. Update the database schema to enable all fields.')}
          </p>}
          <div className="actions wide settings-profile-actions">
            <button className="primary" disabled={busy || !fields.some(([key]) => hasProfileField(profile, key))}>{tr('Simpan profil', 'Save profile')}</button>
          </div>
        </form> : profileLoading ?
          <p className="settings-status" role="status">{tr('Memuat profil.', 'Loading profile.')}</p>
          : <button type="button" className="secondary" onClick={() => { setMessage(undefined); setRetry(value => value + 1) }}>{tr('Muat ulang profil', 'Reload profile')}</button>}
        {message && <p className="settings-status" role="status" data-profile-status={message.problem ?? message.key}>
          {tr(profileMessages[message.key][0], profileMessages[message.key][1])}
          {message.problem && ' ' + tr(profileProblems[message.problem][0], profileProblems[message.problem][1])}
        </p>}
        {profile && message?.key === 'saveFailed' && ['missing', 'schema', 'conflict'].includes(message.problem ?? '') &&
          <button type="button" className="secondary" disabled={busy} onClick={() => {
            if (!window.confirm(translate(preferences.language, 'Buang perubahan yang belum disimpan?'))) return
            setProfile(undefined); setMessage(undefined); setRetry(value => value + 1)
          }}>{tr('Muat ulang profil', 'Reload profile')}</button>}
        <section className="settings-danger" aria-labelledby="settings-danger-title">
          <div className="settings-danger-copy">
            <h3 id="settings-danger-title">{tr('Hapus akun', 'Delete account')}</h3>
            <p id="settings-danger-warning">{tr('Akun dan seluruh data AppliQ akan dihapus secara permanen.', 'Your account and all AppliQ data will be permanently deleted.')}</p>
          </div>
          <button type="button" className="secondary danger" disabled={busy} aria-haspopup="dialog" onClick={requestDeleteAccount}
            aria-label={tr('Hapus akun permanen', 'Permanently delete account')} aria-describedby="settings-danger-warning">
            <Trash2 aria-hidden="true" />{tr('Hapus akun', 'Delete account')}
          </button>
          <AccountConfirmationDialog key={user.id} kind="delete" open={deleteConfirmation !== null} busy={busy} error={accountNotice}
            onCancel={() => cancelDeleteAccount(deleteConfirmation)}
            onConfirm={confirmation => void deleteAccount(confirmation, deleteConfirmation)} />
        </section>
      </section>
      <section className="feature-panel settings-help" aria-labelledby="settings-help-title">
        <h2 id="settings-help-title">{tr('Bantuan', 'Help')}</h2>
        <div className="settings-faq">
          {faqs.map(([question, englishQuestion, answer, englishAnswer]) => <details key={question} className="settings-faq-item">
            <summary><span>{tr(question, englishQuestion)}</span><ChevronDown aria-hidden="true" /></summary>
            <p>{tr(answer, englishAnswer)}</p>
          </details>)}
        </div>
        <div className="settings-legal">
          <a href="../terms.html"><FileText aria-hidden="true" /><span>{tr('Ketentuan penggunaan', 'Terms of use')}</span><ChevronRight aria-hidden="true" /></a>
          <a href="../privacy.html"><ShieldCheck aria-hidden="true" /><span>{tr('Kebijakan privasi', 'Privacy policy')}</span><ChevronRight aria-hidden="true" /></a>
        </div>
      </section>
    </div>
  </div>
}
