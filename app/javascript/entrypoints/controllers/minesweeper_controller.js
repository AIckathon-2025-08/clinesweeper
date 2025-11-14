import { Controller } from '@hotwired/stimulus'

export default class extends Controller {
  static targets = ['field', 'status', 'message']

  connect() {
    console.log('Minesweeper controller connected')
    // Track current game state
    this.gameState = null
    // Listen for game state updates from ActionCable
    window.addEventListener('minesweeper:update', this.handleUpdate.bind(this))
    
    // Load initial game state
    this.loadGameState()
  }

  disconnect() {
    window.removeEventListener('minesweeper:update', this.handleUpdate.bind(this))
  }

  handleUpdate(event) {
    console.log('Minesweeper update received:', event.detail)
    const data = event.detail
    // Store game state for display logic
    if (data.state) {
      this.gameState = data.state
      this.updateStatus(data.state)
    }
    if (data.field) {
      this.updateField(data.field)
    }
  }

  async loadGameState() {
    try {
      const response = await fetch('/minesweeper/state')
      if (response.ok) {
        const data = await response.json()
        if (data.state) {
          this.gameState = data.state
          this.updateStatus(data.state)
        }
        if (data.field) {
          this.updateField(data.field)
        }
      }
    } catch (error) {
      console.error('Failed to load game state:', error)
    }
  }

  updateField(fieldText) {
    console.log('Updating field:', fieldText)
    if (this.hasFieldTarget && fieldText) {
      // Parse the field text and render it as HTML
      const lines = fieldText.split('\n').filter(line => line.trim())
      const headerLine = lines[0]
      const rows = lines.slice(1) // Skip header row
      
      // Parse header: "^ 0 1 2 3..." -> remove "^" and create properly aligned header
      const headerParts = headerLine.split(' ').filter(part => part.trim())
      const columnNumbers = headerParts.slice(1) // Skip "^"
      
      let html = '<div class="minesweeper-field">'
      html += '<div class="field-header">'
      html += '<span class="header-spacer"></span>' // Spacer for row labels
      html += '<div class="header-numbers">'
      columnNumbers.forEach(num => {
        html += `<span class="header-number">${this.escapeHtml(num)}</span>`
      })
      html += '</div></div>'
      
      rows.forEach((row, index) => {
        const parts = row.split(' ')
        const rowLabel = parts[0]
        const cells = parts.slice(1)
        
        html += '<div class="field-row">'
        html += `<span class="row-label">${this.escapeHtml(rowLabel)}</span>`
        html += '<div class="row-cells">'
        
        cells.forEach((cell, colIndex) => {
          const cellClass = this.getCellClass(cell)
          const dataValue = /[0-8]/.test(cell) ? `data-value="${cell}"` : ''
          const displayValue = this.formatCellDisplay(cell, this.gameState)
          html += `<span class="cell ${cellClass}" data-row="${index}" data-col="${colIndex}" ${dataValue}>${displayValue}</span>`
        })
        
        html += '</div></div>'
      })
      
      html += '</div>'
      this.fieldTarget.innerHTML = html
    }
  }

  updateStatus(state) {
    if (this.hasStatusTarget && state) {
      let statusHtml = `<div class="game-status">`
      statusHtml += `<p><strong>Status:</strong> ${this.escapeHtml(state.game_status)}</p>`
      statusHtml += `<p><strong>Markers:</strong> ${state.markers_placed}/${state.total_mines}</p>`
      
      if (state.message) {
        statusHtml += `<p class="game-message">${this.escapeHtml(state.message)}</p>`
      }
      
      statusHtml += `</div>`
      this.statusTarget.innerHTML = statusHtml
    }
  }

  getCellClass(cell) {
    if (cell === 'X') return 'cell-exploded'
    if (cell === '!') return 'cell-mine'
    if (cell === '?') return 'cell-question'
    if (cell === '.') return 'cell-unopened'
    if (/[0-8]/.test(cell)) return 'cell-number'
    return 'cell-default'
  }

  formatCellDisplay(cell, gameState) {
    // Format cell for frontend display (prettier than backend representation)
    if (cell === '0') {
      return '' // Empty cell - show nothing
    }
    if (cell === '!') {
      return '💣' // Marked mine - always show bomb (flag melts on red background too)
    }
    if (cell === 'X') {
      return '💀' // Exploded mine - use skull instead of explosion
    }
    if (cell === '?') {
      return '❓' // Question mark
    }
    // For numbers 1-8, show as-is
    return this.escapeHtml(cell)
  }

  escapeHtml(text) {
    const div = document.createElement('div')
    div.textContent = text
    return div.innerHTML
  }
}

