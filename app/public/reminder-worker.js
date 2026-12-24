self.addEventListener('notificationclick', event => {
  event.notification.close()
  const section = event.notification.data?.section === 'agenda' ? 'agenda' : 'tindak-lanjut'
  const destination = new URL('#' + section, self.registration.scope).href
  event.waitUntil((async () => {
    const tabs = await self.clients.matchAll({ type: 'window', includeUncontrolled: true })
    const app = tabs.find(tab => tab.url.split('#')[0] === self.registration.scope)
    if (app) {
      await app.navigate(destination)
      await app.focus()
    } else {
      await self.clients.openWindow(destination)
    }
  })())
})
