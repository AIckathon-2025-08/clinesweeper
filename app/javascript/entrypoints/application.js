// Entrypoint for Vite
console.log('🚀 Application entrypoint loading...')

import { Application } from '@hotwired/stimulus'
import '@hotwired/turbo-rails'
import * as ActionCable from '@rails/actioncable'

// Start ActionCable
window.ActionCable = ActionCable
console.log('✅ ActionCable loaded:', ActionCable)

// Import ActionCable channels from the Rails-generated location
// Import early so channels can use ActionCable
import '../channels/index.js'
console.log('✅ Channels imported')

// Start Stimulus
const application = Application.start()

// Configure Stimulus
application.debug = false
window.Stimulus = application
console.log('✅ Stimulus started:', application)

// Import all Stimulus controllers
const controllers = import.meta.glob('./controllers/**/*_controller.js', { eager: true })
console.log('📦 Found controllers:', Object.keys(controllers))
Object.entries(controllers).forEach(([path, controller]) => {
  const name = path
    .replace('./controllers/', '')
    .replace('_controller.js', '')
    .replace(/\//g, '--')
  application.register(name, controller.default)
  console.log(`✅ Registered controller: ${name}`)
})

console.log('🎉 Application entrypoint loaded!')
